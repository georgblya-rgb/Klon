extends SceneTree
## Тест потока гонки (вертикальный срез): сборка сцены, гейт энергии,
## отсчёт → RACING, резерв подтверждён, движение игрока по тормозам/газу,
## продвижение соперников по сплайну, HUD, финиш с наградой,
## экран нехватки энергии с disabled-кнопкой рекламы (AB.4).
## Запуск: godot --headless --path . --script res://tests/test_race_flow.gd

const RACE_SCENE := "res://scenes/race/race.tscn"

var passed: int = 0
var failed: int = 0
var prof: Node = null


func _initialize() -> void:
	prof = await _ensure_profile()
	for t: String in [
		"test_race_builds_and_counts_down",
		"test_player_drives_and_rivals_progress",
		"test_finish_grants_reward",
		"test_event_race_mode",
		"test_shortage_shows_disabled_ads_button",
	]:
		var result: Variant = await call(t)
		if result == true:
			passed += 1
			print("PASS ", t)
		else:
			failed += 1
			push_error("FAIL " + t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _ensure_profile() -> Node:
	var p := root.get_node_or_null("Profile")
	if p == null:
		var script := load("res://scripts/profile.gd") as Script
		p = script.new()
		p.name = "Profile"
		p.save_path = "user://t_race_profile.json"
		p.delete_save_files()
		root.add_child(p)
	# _ready (load/catch-up) отложен до первого кадра в SceneTree-скрипте.
	await process_frame
	return p


func _spawn_race() -> Node:
	var packed := load(RACE_SCENE) as PackedScene
	if packed == null:
		return null
	var race := packed.instantiate()
	root.add_child(race)
	# Гонка строится в _ready — ждём кадр, иначе фаза/энергия ещё не выставлены.
	await physics_frame
	return race


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func test_race_builds_and_counts_down() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		print("  race scene failed to load")
		return false
	var ok := true
	# Энергия зарезервирована (12-2=10), фаза отсчёта.
	ok = ok and int(prof.energy) == 10
	ok = ok and int(race.phase) == 1  # Phase.COUNTDOWN
	ok = ok and race.track != null and race.player != null and race.hud != null
	ok = ok and race.rivals.size() == 3 and race.traffic.size() == 5
	# Отсчёт завершается → RACING, резерв подтверждён.
	# Игровое время (real delta), не кадры: голова раннера быстрая.
	var waited := 0
	while int(race.phase) == 1 and waited < 20000:
		await physics_frame
		waited += 1
	ok = ok and int(race.phase) == 2  # Phase.RACING
	ok = ok and str(prof.get("_pending_start_id")) == ""
	# Игрок стоит на дороге (не провалился).
	ok = ok and race.player.global_position.y > -0.1 and race.player.global_position.y < 0.6
	if not ok:
		print("  build/countdown failed: phase=", race.phase, " energy=", prof.energy, " waited=", waited)
	race.free()
	await _frames(5)
	return ok


func test_player_drives_and_rivals_progress() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	var ok := true
	var waited := 0
	while int(race.phase) == 1 and waited < 20000:
		await physics_frame
		waited += 1
	ok = ok and int(race.phase) == 2

	var rival0: AiCar = race.rivals[0]
	var rival_start: int = rival0.sample_idx
	var player_start: int = race.player.sample_idx

	# Полный газ 4 секунды: машина едет, скорость растёт, стоит на колёса.
	race.player.input_override = {"throttle": 1.0}
	# 4 с игрового времени гонки: разгон детерминирован независимо от скорости раннера.
	var until_drive: float = race.race_time_s + 2.0
	while race.race_time_s < until_drive and waited < 60000:
		await physics_frame
		waited += 1
	var speed: float = race.player.speed_ms()
	ok = ok and speed > 8.0
	ok = ok and race.player.global_position.y > -0.1 and race.player.global_position.y < 0.6
	ok = ok and race.hud.speed_label.text != "0"
	ok = ok and race.hud.thrust.value > 0.5

	# Соперник едет по сплайну: ещё 3 с игрового времени (окно не залипло).
	var until_rival: float = race.race_time_s + 5.0
	while race.race_time_s < until_rival and waited < 60000:
		await physics_frame
		waited += 1
	var advanced: int = (rival0.sample_idx - rival_start + 480) % 480
	ok = ok and advanced > 15
	# HUD обновляется: сектор/круг/позиция непустые.
	ok = ok and race.hud.sector_label.text.begins_with("СЕКТОР")
	ok = ok and race.hud.lap_label.text.begins_with("КРУГ")
	ok = ok and race.hud.pos_label.text.begins_with("ПОЗ")
	if not ok:
		print("  drive failed: speed=", speed, " advanced=", advanced, " hudSpeed=", race.hud.speed_label.text,
			" physF=", Engine.get_physics_frames(), " procF=", Engine.get_process_frames(),
			" raceT=", race.race_time_s, " lastThrottle=", race.player.last_throttle,
			" playerPos=", race.player.global_position, " rivalVel=", rival0.linear_velocity,
			" offroad=", race.player._offroad_s, " anchor=", race.player.last_anchor_idx,
			" input=", race.player.input_override,
			" rivalProc=", rival0.is_physics_processing(), " rivalTrack=", rival0.track != null,
			" rivalSpeed=", rival0.speed_ms(), " rivalTarget=", rival0.target_speed,
			" rivalIdx=", rival0.sample_idx, " rivalPos=", rival0.global_position,
			" rivalSleeping=", rival0.sleeping,
			" pFwd=", race.player.forward_vec(), " rFwd=", rival0.forward_vec(),
			" rYaw=", rival0.rotation_degrees.y, " pYaw=", race.player.rotation_degrees.y)
		# С кем контактирует? Кто рядом?
		rival0.contact_monitor = true
		rival0.max_contacts_reported = 4
		await physics_frame
		print("  contacts=", rival0.get_colliding_bodies(),
			" roadLen=", race.track.road_length(), " halfW=", race.track.half_w())
		print("   sample479=", race.track.point_at(479), " sample474=", race.track.point_at(474),
			" sample473=", race.track.point_at(473), " sample0=", race.track.point_at(0))
		# Реплицируем цикл стен track.gd — какой сегмент оказался у старта?
		var tr: Track = race.track
		var n_s: int = tr.sample_count()
		var wi := 0
		while wi < n_s:
			var wi2: int = (wi + 10) % n_s
			for side: float in [-1.0, 1.0]:
				var aa: Vector3 = tr.point_at(wi) + tr.right_at(wi) * (tr.half_w() + 0.45) * side
				var bb: Vector3 = tr.point_at(wi2) + tr.right_at(wi2) * (tr.half_w() + 0.45) * side
				var mm: Vector3 = (aa + bb) * 0.5
				if absf(mm.x) < 25.0 and absf(mm.z) < 25.0:
					print("   seg i=", wi, " side=", side, " a=", aa, " b=", bb, " mid=", mm,
						" len=", aa.distance_to(bb))
			wi += 10
		var walls: Node = race.track.get_node("Walls")
		for ch in walls.get_children():
			if ch is CollisionShape3D:
				var wp: Vector3 = ch.global_position
				if absf(wp.x) < 25.0 and absf(wp.z) < 25.0:
					var b := ch.shape as BoxShape3D
					print("   wall@start pos=", wp, " size=", b.size, " yaw=", ch.rotation_degrees.y)
		for c in race.rivals:
			print("   rival ", c.name, " pos=", c.global_position, " yaw=", c.rotation_degrees.y,
				" idx=", c.sample_idx)
		for c in race.traffic:
			print("   traffic ", c.name, " pos=", c.global_position, " idx=", c.sample_idx)
		# Прямой тест свободы тела: импульс 4 м/с должен сразу разогнать.
		rival0.apply_central_impulse(rival0.forward_vec() * 5000.0)
		await _frames(10)
		print("  afterImpulse speed=", rival0.speed_ms(), " vel=", rival0.linear_velocity,
			" pos=", rival0.global_position, " contacts=", rival0.get_colliding_bodies())
	race.player.input_override = {}
	race.free()
	await _frames(5)
	return ok


func test_finish_grants_reward() -> bool:
	prof.reset_profile()
	var cash_before := int(prof.cash)
	var races_before := int(prof.races_played)
	var race := await _spawn_race()
	if race == null:
		return false
	var ok := true
	var waited := 0
	while int(race.phase) == 1 and waited < 20000:
		await physics_frame
		waited += 1
	ok = ok and int(race.phase) == 2
	# Тот же код, что и при реальном финише.
	race.debug_finish_race()
	await _frames(10)
	ok = ok and int(race.phase) == 3  # Phase.FINISHED
	ok = ok and race.hud.result_panel.visible
	ok = ok and int(prof.cash) > cash_before
	ok = ok and int(prof.races_played) == races_before + 1
	ok = ok and int(prof.energy) == 10
	if not ok:
		print("  finish failed: phase=", race.phase, " cash=", prof.cash, " visible=", race.hud.result_panel.visible)
	race.free()
	await _frames(5)
	return ok


func test_event_race_mode() -> bool:
	prof.reset_profile()
	var ev := load("res://scripts/event_service.gd").new(prof) as EventService
	ev.ensure_instance(prof.now())
	ev.register(prof.now())
	var res: Dictionary = ev.reserve_attempt(0, prof.now())
	if not bool(res.get("ok", false)):
		print("  event reserve failed: ", res)
		return false
	var energy_before: int = prof.energy
	var race := await _spawn_race()
	if race == null:
		return false
	var ok := true
	# Y.5: серия стартует без списания основной энергии.
	ok = ok and race.event_mode == true
	ok = ok and prof.energy == energy_before
	# Отсчёт → RACING (по игровому времени).
	var waited := 0
	while int(race.phase) == 1 and waited < 20000:
		await physics_frame
		waited += 1
	ok = ok and int(race.phase) == 2
	ok = ok and str(prof.event_state.get("pendingAttempt", "")) == ""
	ok = ok and str(prof.event_state.get("activeAttempt", "")) != ""
	# Финиш кодом события: узел засчитан, карьерной награды нет.
	var cash0: int = prof.cash
	var races0: int = prof.races_played
	race.debug_finish_race()
	await _frames(20)
	ok = ok and int(race.phase) == 3
	var progress: Variant = prof.event_state.get("progress", {})
	ok = ok and progress is Dictionary and (progress as Dictionary).has("n1")
	# Карьерной награды нет (races_played не растёт); награда узла события — да.
	ok = ok and prof.cash == cash0 + 400 and prof.races_played == races0
	ok = ok and prof.energy == energy_before
	if not ok:
		print("  event race: phase=", race.phase, " energy=", prof.energy,
			" progress=", prof.event_state.get("progress"), " status=", ev.status())
	race.free()
	await _frames(5)
	return ok


func test_shortage_shows_disabled_ads_button() -> bool:
	prof.reset_profile()
	prof.energy = 0
	prof.next_regen_at = 0
	var race := await _spawn_race()
	if race == null:
		return false
	var ok := true
	ok = ok and int(race.phase) == 0  # Phase.BLOCKED
	ok = ok and race.hud.shortage_panel.visible
	var ads: Button = race.hud.ads_button_shortage
	ok = ok and ads != null and ads.disabled
	ok = ok and ads.text.contains("Восстановить за рекламу")
	ok = ok and int(prof.energy) == 0  # старт не списал энергию
	# Тап по disabled-кнопке ничего не меняет (AB.4 QA): состояние не изменилось.
	ads.pressed.emit()  # even a stray signal call must not grant anything
	ok = ok and int(prof.energy) == 0
	if not ok:
		print("  shortage failed: phase=", race.phase, " visible=", race.hud.shortage_panel.visible)
	race.free()
	await _frames(5)
	prof.reset_profile()
	return ok
