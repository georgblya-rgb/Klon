extends SceneTree
## AC-1 (specs/005-nitro-scroll-fixes): нитро — активация touch-путём HUD-кнопки
## (TouchPadButton → Input.action → tick_nitro), ускорение (окно с нитро > 1.4×
## окна без нитро), истечение ~2 с (drain), кулдаун 4.5 с, толчок без газа,
## FOV-кик +10. Запуск: godot --headless --path . --script res://tests/test_nitro.gd

const RACE_SCENE := "res://scenes/race/race.tscn"

var passed: int = 0
var failed: int = 0
var prof: Node = null


func _initialize() -> void:
	prof = await _ensure_profile()
	for t: String in [
		"test_nitro_touch_activates_and_boosts",
		"test_nitro_drains_and_cooldown",
		"test_nitro_pushes_without_throttle",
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
		p.save_path = "user://t_nitro_profile.json"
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
	await physics_frame
	return race


func _wait_racing(race: Node) -> bool:
	var waited := 0
	while int(race.phase) == 1 and waited < 20000:
		await physics_frame
		waited += 1
	return int(race.phase) == 2


func _nitro_btn(race: Node) -> Control:
	return race.hud.get_node_or_null("nitro") as Control


func _press(btn: Control) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 11
	ev.position = btn.get_global_rect().get_center()
	ev.pressed = true
	btn._gui_input(ev)


func _release(btn: Control) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 11
	ev.position = btn.get_global_rect().get_center()
	ev.pressed = false
	btn._gui_input(ev)


func _wait_flag(race: Node, want: bool, frames: int) -> bool:
	for i in frames:
		if bool(race.player.nitro_active) == want:
			return true
		await physics_frame
	return bool(race.player.nitro_active) == want


func _drain_frames(n: int) -> void:
	for i in n:
		await physics_frame


func test_nitro_touch_activates_and_boosts() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	if not await _wait_racing(race):
		race.free()
		return false
	race.player.input_override = {"throttle": 1.0}
	# Базовое окно: разгон БЕЗ нитро, замер прироста за 45 физшагов.
	await _drain_frames(45)
	var v0: float = race.player.speed_ms()
	await _drain_frames(45)
	var v1: float = race.player.speed_ms()
	var dv_base: float = v1 - v0
	# Tap «НИТРО» через HUD-кнопку — путь устройства.
	var btn := _nitro_btn(race)
	if btn == null:
		print("  nitro button not found")
		race.free()
		return false
	_press(btn)
	var activated := await _wait_flag(race, true, 30)
	_release(btn)
	if not activated:
		print("  nitro did not activate via HUD button")
		race.free()
		return false
	# Окно С нитро: тот же замер прироста (буст живёт 120 шагов — окно 45 влезает).
	var v2: float = race.player.speed_ms()
	await _drain_frames(45)
	var v3: float = race.player.speed_ms()
	var dv_nitro: float = v3 - v2
	var ok := dv_base > 0.5 and dv_nitro > dv_base * 1.4
	# FOV-кик камеры: BASE 66 → NITRO 76 (спека Part6.3: +10).
	var cam := race.find_child("Camera3D", true, false) as Camera3D
	ok = ok and cam != null and absf(cam.fov - 76.0) < 0.5
	if not ok:
		print("  boost failed: dv_base=", dv_base, " dv_nitro=", dv_nitro,
			" fov=", cam.fov if cam != null else -1.0,
			" nitro_active=", race.player.nitro_active)
	race.free()
	await _drain_frames(3)
	return ok


func test_nitro_drains_and_cooldown() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	if not await _wait_racing(race):
		race.free()
		return false
	var btn := _nitro_btn(race)
	if btn == null:
		race.free()
		return false
	_press(btn)
	var activated := await _wait_flag(race, true, 30)
	_release(btn)
	if not activated:
		print("  activation failed")
		race.free()
		return false
	var t_act: float = race.race_time_s
	# Drain: буст должен истечь ~через 2 с (раньше nitro_left_s не убывал вовсе).
	var drained := false
	var t_end := t_act
	var waited := 0
	while waited < 400:
		await physics_frame
		waited += 1
		if not bool(race.player.nitro_active):
			drained = true
			t_end = race.race_time_s
			break
	var dur: float = t_end - t_act
	var ok := drained and dur >= 1.8 and dur <= 2.6
	# Кулдаун: сразу после drain повторное нажатие не активирует.
	_press(btn)
	await _drain_frames(15)
	var blocked := not bool(race.player.nitro_active)
	_release(btn)
	ok = ok and blocked
	# После кулдауна (4.5 с от активации) нажатие снова работает.
	var waited2 := 0
	while race.race_time_s < t_act + 4.6 and waited2 < 700:
		await physics_frame
		waited2 += 1
	_press(btn)
	var reactivated := await _wait_flag(race, true, 30)
	_release(btn)
	ok = ok and reactivated
	if not ok:
		print("  drain/cooldown: drained=", drained, " dur=", dur, " blocked=", blocked,
			" reactivated=", reactivated, " t_act=", t_act, " now=", race.race_time_s)
	race.free()
	await _drain_frames(3)
	return ok


func test_nitro_pushes_without_throttle() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	if not await _wait_racing(race):
		race.free()
		return false
	# Без газа машина стоит (сил нет).
	await _drain_frames(45)
	var v0: float = race.player.speed_ms()
	var still := v0 < 0.5
	# Нитро без газа: drive floor в apply_arcade_forces толкает машину.
	var btn := _nitro_btn(race)
	if btn == null:
		race.free()
		return false
	_press(btn)
	var activated := await _wait_flag(race, true, 30)
	_release(btn)
	var ok := still and activated
	await _drain_frames(45)
	var v1: float = race.player.speed_ms()
	ok = ok and v1 > 1.0
	if not ok:
		print("  no-throttle: still=", still, " v0=", v0, " activated=", activated, " v1=", v1)
	race.free()
	await _drain_frames(3)
	return ok
