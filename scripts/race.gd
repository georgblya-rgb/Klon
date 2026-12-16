extends Node3D
## Контроллер вертикального среза: одна полноценная гонка на тяжёлом ночном
## материале (мокрый асфальт, свет, трафик, нитро). Фазы RaceFlow:
## BLOCKED (нет энергии) → COUNTDOWN → RACING → FINISHED.
## Старт гонки резервирует энергию (Profile.begin/confirm/cancel — журнал AB.3),
## финиш выдаёт награды (Cash + гарантированные чертежи AA.4) и открывает экран результата.

enum Phase { BLOCKED, COUNTDOWN, RACING, FINISHED }

const LAPS := 3
const RIVAL_COUNT := 3
const TRAFFIC_COUNT := 5
const RACE_SCENE := "res://scenes/race/race.tscn"
const MENU_SCENE := "res://scenes/garage/garage.tscn"

var phase: Phase = Phase.BLOCKED
var track: Track
var track_variant := 0  # индекс Track.VARIANTS (карьера задаёт)
var career_idx := -1  # событие карьеры (Часть 9), -1 = быстрая гонка
var prof: ProfileService
var player: PlayerCar
var rivals: Array[AiCar] = []
var traffic: Array[AiCar] = []
var cam: ChaseCam
var hud: RaceHud

var race_time_s: float = 0.0
var _lap_started_s: float = 0.0
var _best_lap_ms: int = 0
var _countdown_s: float = 0.0
var _cd_shown := -2  # последняя показанная цифра отсчёта (для бипов)
var _snd: Variant = null  # автолоад Sound (строковый поиск — без compile-зависимости)
var _start_confirmed: bool = false
var _rank: int = 1
var _hud_tick: float = 0.0
var _energy_tick: float = 0.0
var _player_flags := {"drift": false, "nitro": false}


var events: EventService
var event_mode: bool = false
var event_node_idx: int = -1
var pause_overlay: PauseOverlay
var _paused: bool = false


func _ready() -> void:
	# Автолоад Profile есть в обычном запуске; в --script-тестах может отсутствовать.
	prof = get_tree().root.get_node_or_null("Profile") as ProfileService
	if prof == null:
		prof = load("res://scripts/profile.gd").new() as ProfileService
		prof.name = "Profile"
		get_tree().root.add_child(prof)
	events = EventService.new(prof)
	# Режим события (Y.5): билет зарезервирован гаражем на controlled start —
	# гонка стартует без списания основной энергии.
	var pending_evt := str(prof.event_state.get("pendingAttempt", ""))
	event_mode = pending_evt != ""
	if event_mode:
		event_node_idx = int(prof.event_state.get("pendingNode", -1))
	# Карьера: одноразовый мост из гаража; трасса события — вариант из спеки.
	career_idx = prof.pending_career_idx
	prof.pending_career_idx = -1
	if career_idx >= 0:
		var cev: Dictionary = CareerService.event_at(career_idx)
		track_variant = int(cev.get("trackVariant", 0))
	elif event_mode:
		# Спецсобытие: своя трасса на серию и узел (Z: ротация маршрутов).
		var inst_v: Variant = prof.event_state.get("instance", null)
		var ev_id := ""
		if inst_v is Dictionary:
			ev_id = str((inst_v as Dictionary).get("eventId", ""))
		track_variant = SpecialEvents.track_variant_for(ev_id, maxi(event_node_idx, 0))
	_build_environment()
	track = Track.new()
	track.variant_idx = track_variant
	track.name = "Track"
	add_child(track)

	_spawn_cars()

	cam = ChaseCam.new()
	cam.name = "ChaseCam"
	add_child(cam)
	cam.set_target(player)

	var layer := CanvasLayer.new()
	layer.name = "HUDLayer"
	add_child(layer)
	hud = RaceHud.new()
	hud.name = "Hud"
	layer.add_child(hud)
	hud.restart_requested.connect(_on_restart_requested)
	hud.retry_requested.connect(_on_retry)
	hud.menu_requested.connect(_on_menu)
	hud.shortage_close_requested.connect(_on_menu)
	hud.pause_requested.connect(_on_pause_open)
	_build_pause_overlay()

	player.lap_changed.connect(_on_player_lap)
	player.finished.connect(_on_player_finished)
	player.flags_changed.connect(_on_flags_changed)
	player.crashed.connect(_on_player_crashed)
	_snd = get_tree().root.get_node_or_null("Sound")
	if _snd != null:
		_snd.play_music("race")

	if event_mode:
		# Серия спецсобытия стартует без проверки основной энергии (Y.5).
		phase = Phase.COUNTDOWN
		_countdown_s = 3.4
		hud.show_countdown("3")
		hud.status_label.text = "СПЕЦСОБЫТИЕ · узел %d/%d" % [
			event_node_idx + 1, EventService.NODES.size()
		]
	else:
		# Гейт энергии: без зарезервированной стоимости — старт невозможен (AB.3/AA.5).
		var res: Dictionary = prof.begin_race_start()
		if bool(res.get("ok", false)):
			phase = Phase.COUNTDOWN
			_countdown_s = 3.4
			hud.show_countdown("3")
		else:
			phase = Phase.BLOCKED
			hud.show_shortage(
				int(res.get("have", 0)),
				prof.RACE_COST,
				prof.seconds_to_next()
			)
	_refresh_energy_label()


func _exit_tree() -> void:
	if _snd != null:
		_snd.engine_off()
		_snd.set_nitro(false)
		_snd.set_drift(0.0)
		_snd.stop_music()
	# Пауза не должна пережить сцену (get_tree().paused — глобальное состояние).
	if _paused:
		set_paused(false)
	# Отмена до подтверждения (выход в меню во время отсчёта) — возврат резерва.
	if not _start_confirmed and prof != null:
		if event_mode and events != null:
			events.cancel_attempt(prof.now())
		else:
			prof.cancel_race_start()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.012, 0.018, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.4, 0.52)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.07, 0.1)
	env.fog_density = 0.004
	we.environment = env
	add_child(we)

	# Тусклый лунный источник без теней (бюджет mobile; контакт-тени — дальше по AA.3).
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-52, 40, 0)
	moon.light_color = Color(0.55, 0.66, 0.85)
	moon.light_energy = 0.35
	moon.shadow_enabled = false
	add_child(moon)


func _spawn_cars() -> void:
	player = PlayerCar.new()
	player.name = "PlayerCar"
	add_child(player)
	player.setup_car(track, "player", Color(0.12, 0.55, 0.9), true)
	# Выбранная машина (Y.3/R3.2); аренда спецсобытия (Z) заменяет её в серии.
	var pcid := str(prof.selected_car_id)
	if event_mode:
		var loaner := str(prof.event_state.get("loanerId", ""))
		if loaner != "" and CarCatalog.get_car(loaner).size() > 0:
			pcid = loaner
	var car_def: Dictionary = CarCatalog.get_car(pcid)
	if not car_def.is_empty():
		player.max_speed = float(car_def.get("maxSpeed", player.max_speed))
		player.base_accel = float(car_def.get("baseAccel", player.base_accel))
	var g: Dictionary = track.grid_transform(2, 0.0)
	player.reset_for_grid(g["pos"], g["yaw"], int(g["idx"]))

	var rival_paints: Array[Color] = [
		Color(0.85, 0.18, 0.22),
		Color(0.95, 0.65, 0.12),
		Color(0.2, 0.75, 0.6),
	]
	var rival_lanes: Array[float] = [0.0, 2.4, -2.4]
	var rival_speeds: Array[float] = [38.0, 40.0, 41.5]
	var n := track.sample_count()
	for i in RIVAL_COUNT:
		var car := AiCar.new()
		car.name = "Rival%d" % i
		add_child(car)
		car.setup_ai(track, "rival%d" % i, rival_paints[i], AiCar.Role.RIVAL, rival_speeds[i], rival_lanes[i])
		var idx: int = (n - 6 - i * 5) % n
		var rg: Dictionary = track.grid_transform(idx, rival_lanes[i])
		car.reset_for_grid(rg["pos"], rg["yaw"], int(rg["idx"]))
		rivals.append(car)

	for i in TRAFFIC_COUNT:
		var tcar := AiCar.new()
		tcar.name = "Traffic%d" % i
		add_child(tcar)
		var shade := 0.35 + 0.12 * float(i % 4)
		tcar.setup_ai(
			track, "traffic%d" % i,
			Color(shade, shade, shade * 1.08),
			AiCar.Role.TRAFFIC, 14.0 + float(i % 3) * 2.0, 3.1
		)
		var tidx: int = (30 + i * 34) % n
		var tg: Dictionary = track.grid_transform(tidx, 3.1)
		tcar.reset_for_grid(tg["pos"], tg["yaw"], int(tg["idx"]))
		traffic.append(tcar)


func _physics_process(dt: float) -> void:
	match phase:
		Phase.BLOCKED:
			return
		Phase.COUNTDOWN:
			_countdown_s -= dt
			var shown := int(ceil(_countdown_s - 0.4))
			if shown >= 1:
				hud.show_countdown(str(shown))
			else:
				hud.show_countdown("ПУСК!")
			var cd_key := maxi(shown, 0)
			if shown < 1:
				cd_key = -1  # «ПУСК!»
			if cd_key != _cd_shown:
				_cd_shown = cd_key
				if _snd != null:
					if cd_key >= 1 and cd_key <= 3:
						_snd.countdown_beep()
					elif cd_key == -1:
						_snd.start_horn()
			if _countdown_s <= 0.0:
				_start_confirmed = true
				if event_mode:
					events.confirm_attempt(prof.now())
				else:
					prof.confirm_race_start()
				hud.hide_countdown()
				phase = Phase.RACING
				race_time_s = 0.0
				_lap_started_s = 0.0
		Phase.RACING:
			race_time_s += dt
			_check_finish()
			if _snd != null:
				# Мотор/скрип/ветер по скорости и газу (16.2).
				var s01 := clampf(player.speed_ms() / 60.0, 0.0, 1.0)
				var th := 1.0 if Input.is_action_pressed("throttle") else 0.0
				_snd.set_engine(s01, th)
				_snd.set_drift(1.0 if player.drift_active else 0.0)
			_update_positions()
			_check_lap_times()
		Phase.FINISHED:
			pass

	_update_hud(dt)


func _check_finish() -> void:
	if player.lap >= LAPS and not player.finished_flag:
		player.mark_finished()


func _on_player_finished() -> void:
	if phase != Phase.RACING:
		return
	phase = Phase.FINISHED
	_update_positions()
	var win := _rank == 1
	if event_mode:
		win = _rank <= int(EventService.NODES[clampi(event_node_idx, 0, EventService.NODES.size() - 1)]["targetPlace"])
	elif career_idx >= 0:
		win = _rank <= int(CareerService.event_at(career_idx).get("targetPlace", 1))
	if _snd != null:
		_snd.engine_off()
		_snd.set_nitro(false)
		_snd.set_drift(0.0)
		if win:
			_snd.jingle_win()
		else:
			_snd.jingle_lose()
	var time_ms := int(race_time_s * 1000.0)
	var reward: Dictionary
	if event_mode:
		# Награда узла события (R3.1): без основной награды гонки — без двойного дипа.
		var eres: Dictionary = events.complete_node(_rank, prof.now())
		reward = {
			"cash": int(eres.get("cash", 0)),
			"blueprints": int(eres.get("blueprints", 0)),
			"event": true,
			"completed": bool(eres.get("completed", false)),
			"stars": int(eres.get("stars", 0)),
		}
	elif career_idx >= 0:
		# Карьера (Часть 9): условие по позиции → звёзды, награда события,
		# машина-веха; повтор без дубля денег (max звёзд в профиле).
		var cev: Dictionary = CareerService.event_at(career_idx)
		var stars := CareerService.stars_for(_rank, int(cev.get("targetPlace", 0)))
		var cres: Dictionary = prof.complete_career_event(
			career_idx, stars, int(cev.get("cash", 0)), str(cev.get("carReward", "")),
		)
		reward = {
			"cash": int(cres.get("cash", 0)),
			"blueprints": int(cres.get("blueprints", 0)),
			"career": true,
			"stars": stars,
			"completed": bool(cres.get("ok", false)),
		}
	else:
		reward = prof.grant_race_rewards(_rank, _best_lap_ms)
	hud.show_result(_rank, RIVAL_COUNT + 1, time_ms, _best_lap_ms, reward)
	hud.set_energy(prof.energy, prof.ENERGY_CAP, prof.seconds_to_next())


func _on_player_lap(lap: int) -> void:
	if phase != Phase.RACING:
		return
	var lap_ms := int((race_time_s - _lap_started_s) * 1000.0)
	_lap_started_s = race_time_s
	if lap_ms > 0 and (_best_lap_ms == 0 or lap_ms < _best_lap_ms):
		_best_lap_ms = lap_ms
	if lap >= LAPS:
		player.mark_finished()


func _check_lap_times() -> void:
	pass  # время круга обновляется в _on_player_lap


func _on_flags_changed(drift: bool, nitro: bool) -> void:
	var prev_nitro := bool(_player_flags["nitro"])
	var prev_drift := bool(_player_flags["drift"])
	_player_flags["drift"] = drift
	_player_flags["nitro"] = nitro
	hud.set_flags(drift, nitro)
	if _snd != null:
		_snd.set_nitro(nitro)  # шипение + утюнка музыки (16.3)
	# Вибрация (16.4): нитро50мс, старт дрифта30мс.
	if nitro and not prev_nitro:
		ControlSettings.vibrate(50)
	if drift and not prev_drift:
		ControlSettings.vibrate(30)


func _on_player_crashed(intensity: float) -> void:
	if _snd != null:
		_snd.crash(intensity)
		_snd.duck(0.75, 0.4)
	ControlSettings.vibrate(100)  # столкновение — сильная (16.4)


func _unhandled_input(event: InputEvent) -> void:
	# Пауза с геймпада (Start) и клавиши P — Часть7/8.
	if event.is_action_pressed("pause"):
		_on_pause_open()


func _update_positions() -> void:
	var best := player.race_progress()
	_rank = 1
	for r in rivals:
		if r.race_progress() > best:
			_rank += 1


func _update_hud(dt: float) -> void:
	if hud == null:
		return
	hud.set_speed(player.speed_kmh())
	var throttle: float = player.last_throttle
	if player.nitro_active:
		throttle = 1.0
	hud.set_thrust(throttle, player.nitro_active)

	_hud_tick -= dt
	if _hud_tick <= 0.0:
		_hud_tick = 0.2
		var info: Dictionary = track.next_sector_info(player.sample_idx)
		hud.set_sector(int(info["sector"]), str(info["turn"]))
		hud.set_lap(player.lap + 1, LAPS)
		hud.set_place(_rank, RIVAL_COUNT + 1)
		hud.set_time_ms(int(race_time_s * 1000.0))

	_energy_tick -= dt
	if _energy_tick <= 0.0:
		_energy_tick = 1.0
		_refresh_energy_label()


func _refresh_energy_label() -> void:
	var before := prof.energy
	prof.catch_up_regen(prof.now())
	if prof.energy != before:
		prof.save_now()
	hud.set_energy(prof.energy, prof.ENERGY_CAP, prof.seconds_to_next())


# --- Действия UI ------------------------------------------------------------

func _on_restart_requested() -> void:
	# Mid-track restart: последний якорь, без засчёта промежуточного финиша.
	player.respawn_at_anchor()
	cam.hard_cut()


func _on_retry() -> void:
	if event_mode:
		# Билет уже потрачен: новая попытка резервируется из гаража (Y.5).
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


# --- Пауза (Часть 7.1, spec-006 M1) ------------------------------------


func _build_pause_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PauseLayer"
	layer.layer = 6
	# Узел-родитель ALWAYS: оверлей живёт, пока дерево сцены приостановлено.
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	pause_overlay = PauseOverlay.new()
	pause_overlay.name = "PauseOverlay"
	layer.add_child(pause_overlay)
	pause_overlay.open_requested.connect(_on_pause_open)
	pause_overlay.resume_requested.connect(func() -> void: set_paused(false))
	pause_overlay.restart_requested.connect(_on_pause_restart)
	pause_overlay.menu_requested.connect(_on_pause_menu)


func _on_pause_open() -> void:
	# Android back может прийти дважды (GO_BACK ×2) — «только открыть».
	if phase == Phase.COUNTDOWN or phase == Phase.RACING:
		set_paused(true)


func set_paused(p: bool) -> void:
	_paused = p
	get_tree().paused = p
	if pause_overlay != null:
		pause_overlay.visible = p
	if _snd != null:
		if p:
			_snd.engine_off()
			_snd.set_drift(0.0)
			_snd.set_nitro(false)


func _on_pause_restart() -> void:
	set_paused(false)
	if event_mode:
		# Билет потрачен: повтор только из гаража (Y.5).
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	if career_idx >= 0 and prof != null:
		prof.pending_career_idx = career_idx
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_pause_menu() -> void:
	set_paused(false)
	get_tree().change_scene_to_file(MENU_SCENE)


# --- Тестовые хуки (headless CI) -------------------------------------------

## Достраивает гонку до финиша тем же кодом, что и обычный проход.
func debug_finish_race() -> void:
	if phase == Phase.COUNTDOWN:
		_start_confirmed = true
		if event_mode:
			events.confirm_attempt(prof.now())
		else:
			prof.confirm_race_start()
		hud.hide_countdown()
		phase = Phase.RACING
	if phase != Phase.RACING:
		return
	player.lap = LAPS
	_check_finish()


func get_state() -> Dictionary:
	return {
		"phase": phase,
		"rank": _rank,
		"raceTime": race_time_s,
		"playerLap": player.lap,
		"playerProgress": player.race_progress(),
		"energy": prof.energy,
	}
