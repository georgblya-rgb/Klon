extends SceneTree
## AC-1 (specs/006-full-assembly): пауза гонки — заморозка race_time_s, кнопка ⏸
## в HUD, открытие по ui_cancel и WM_GO_BACK (включая двойную доставку GO_BACK —
## обработчик «только открыть»), resume по кнопке оверлея.
## Запуск: godot --headless --path . --script res://tests/test_pause.gd

const RACE_SCENE := "res://scenes/race/race.tscn"

var passed: int = 0
var failed: int = 0
var prof: Node = null


func _initialize() -> void:
	prof = await _ensure_profile()
	for t: String in [
		"test_pause_freezes_race_time",
		"test_back_opens_pause_idempotent",
		"test_resume_unfreezes",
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
		p.save_path = "user://t_pause_profile.json"
		p.delete_save_files()
		root.add_child(p)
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


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _cleanup(race: Node) -> void:
	if race != null and is_instance_valid(race):
		race.set_paused(false)
		race.free()
	get_tree().paused = false
	await _frames(3)


func test_pause_freezes_race_time() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	if not await _wait_racing(race):
		await _cleanup(race)
		return false
	# Кнопка ⏸ есть в HUD (Часть 7.1).
	var ok: bool = race.hud.get_node_or_null("pause_btn") != null
	# Пауза замораживает игровое время.
	race.set_paused(true)
	var t0: float = race.race_time_s
	await _frames(30)
	ok = ok and absf(race.race_time_s - t0) < 0.001
	ok = ok and get_tree().paused and bool(race.pause_overlay.visible)
	await _cleanup(race)
	if not ok:
		print("  freeze failed: t0=", t0, " now=", race.race_time_s if is_instance_valid(race) else -1.0)
	return ok


func test_back_opens_pause_idempotent() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	if not await _wait_racing(race):
		await _cleanup(race)
		return false
	# Тот же обход, что делает движок (Window::_propagate_window_notification).
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	var ok := get_tree().paused and bool(race.pause_overlay.visible)
	# Вторая доставка GO_BACK (репродукция Android: key-event + callback) —
	# пауза должна ОСТАТЬСЯ открытой, а не закрыться toggle'ом.
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames(2)
	ok = ok and get_tree().paused and bool(race.pause_overlay.visible)
	# ESC/ui_cancel тоже открывает паузу (десктоп и fallback).
	race.set_paused(false)
	await _frames(2)
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	race.pause_overlay._unhandled_input(ev)
	await _frames(2)
	ok = ok and get_tree().paused and bool(race.pause_overlay.visible)
	await _cleanup(race)
	if not ok:
		print("  back-open failed: paused=", get_tree().paused)
	return ok


func test_resume_unfreezes() -> bool:
	prof.reset_profile()
	var race := await _spawn_race()
	if race == null:
		return false
	if not await _wait_racing(race):
		await _cleanup(race)
		return false
	race.set_paused(true)
	var t0: float = race.race_time_s
	await _frames(20)
	var frozen: bool = absf(race.race_time_s - t0) < 0.001
	# Кнопка «ПРОДОЛЖИТЬ» оверлея (сигнал resume_requested).
	race.pause_overlay.resume_requested.emit()
	await _frames(20)
	var ok := frozen and not get_tree().paused and race.race_time_s > t0
	await _cleanup(race)
	if not ok:
		print("  resume failed: frozen=", frozen, " t0=", t0)
	return ok
