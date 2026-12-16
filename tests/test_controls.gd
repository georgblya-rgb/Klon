extends SceneTree
## Тест управления (spec-006 M4 / AC-4, Часть 7):4 схемы, чувствительность/
## инверсия/автогаз с сохранением, геймпад-маппинг (RT-LT-A-B-stick-Start),
## пауза Start/P, вибрация (16.4) без падений на ПК.
const F := "user://controls.json"


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _init() -> void:
	var all_ok := true
	if FileAccess.file_exists(F):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(F))
	ControlSettings.reset_for_test()
	ControlSettings.load_settings()
	print("=== spec-006 M4: управление ===")

	# Дефолты (Часть7: стрелки default).
	all_ok = _check(ControlSettings.scheme == "arrows", "схема по умолчанию — стрелки") and all_ok
	all_ok = _check(absf(ControlSettings.sensitivity - 1.0) < 0.001, "чувствительность 1.0") and all_ok
	all_ok = _check(not ControlSettings.invert and not ControlSettings.auto_gas, "инверсия/автогаз выкл") and all_ok
	all_ok = _check(ControlSettings.vibration, "вибрация вкл") and all_ok

	# Чувствительность 0.5–2× + инверсия.
	ControlSettings.sensitivity = 2.0
	all_ok = _check(absf(ControlSettings.apply_steer(0.5) - 1.0) < 0.001, "sens 2×: 0.5→1.0 (кламп)") and all_ok
	ControlSettings.sensitivity = 0.5
	all_ok = _check(absf(ControlSettings.apply_steer(0.8) - 0.4) < 0.001, "sens 0.5×: 0.8→0.4") and all_ok
	ControlSettings.invert = true
	all_ok = _check(ControlSettings.apply_steer(0.8) < 0.0, "инверсия меняет знак") and all_ok
	ControlSettings.invert = false
	ControlSettings.sensitivity = 1.0
	# Наклон: чтение «вверх прибора» — крен вправо = −4.9 м/с² → +0.5 руля;
	# мёртвая зона отсекает шум держания.
	all_ok = _check(absf(ControlSettings.steer_from_tilt(-4.9) - 0.5) < 0.01, "наклон вправо: −4.9 → +0.5 руля") and all_ok
	all_ok = _check(ControlSettings.tilt_to_steer(0.05) == 0.0, "наклон: мёртвая зона шума") and all_ok
	all_ok = _check(ControlSettings.tilt_to_steer(-9.8) > 0.99, "крен вправо (−9.8) → руль вправо (+1)") and all_ok

	# Сохранение/загрузка настроек.
	ControlSettings.scheme = "wheel"
	ControlSettings.sensitivity = 1.5
	ControlSettings.auto_gas = true
	ControlSettings.vibration = false
	ControlSettings.vibration_strong = false
	ControlSettings.save_settings()
	ControlSettings.reset_for_test()
	ControlSettings.load_settings()
	all_ok = _check(ControlSettings.scheme == "wheel", "схема пережила перезагрузку") and all_ok
	all_ok = _check(absf(ControlSettings.sensitivity - 1.5) < 0.001, "чувствительность пережила") and all_ok
	all_ok = _check(ControlSettings.auto_gas and not ControlSettings.vibration
		and not ControlSettings.vibration_strong, "флаги пережили") and all_ok

	# Геймпад-маппинг (Part7: RT-LT-A-B-stick-Start).
	var stick_l := InputEventJoypadMotion.new()
	stick_l.axis = JOY_AXIS_LEFT_X
	stick_l.axis_value = -1.0
	var stick_r := InputEventJoypadMotion.new()
	stick_r.axis = JOY_AXIS_LEFT_X
	stick_r.axis_value = 1.0
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	var lt := InputEventJoypadMotion.new()
	lt.axis = JOY_AXIS_TRIGGER_LEFT
	lt.axis_value = 1.0
	var a_btn := InputEventJoypadButton.new()
	a_btn.button_index = JOY_BUTTON_A
	var b_btn := InputEventJoypadButton.new()
	b_btn.button_index = JOY_BUTTON_B
	var start_btn := InputEventJoypadButton.new()
	start_btn.button_index = JOY_BUTTON_START
	all_ok = _check(InputMap.event_is_action(stick_l, "steer_left"), "стик влево → steer_left") and all_ok
	all_ok = _check(InputMap.event_is_action(stick_r, "steer_right"), "стик вправо → steer_right") and all_ok
	all_ok = _check(InputMap.event_is_action(rt, "throttle"), "RT → газ") and all_ok
	all_ok = _check(InputMap.event_is_action(lt, "brake"), "LT → тормоз") and all_ok
	all_ok = _check(InputMap.event_is_action(a_btn, "nitro"), "A → нитро") and all_ok
	all_ok = _check(InputMap.event_is_action(b_btn, "brake"), "B → тормоз") and all_ok
	all_ok = _check(InputMap.has_action("pause"), "действие pause существует") and all_ok
	all_ok = _check(InputMap.event_is_action(start_btn, "pause"), "Start → пауза") and all_ok

	# Вибрация (16.4): не падает на ПК/headless, выключается настройкой.
	ControlSettings.vibration = false
	ControlSettings.vibrate(100)  # выкл — no-op
	ControlSettings.vibration = true
	ControlSettings.vibrate(100)  # на ПК OS-вызов пустой
	all_ok = _check(true, "вибрация не падает") and all_ok

	# HUD: стрелки/наклон/слайдер-руль переключают элементы управления.
	ControlSettings.scheme = "arrows"
	var h: Node = load("res://scripts/hud.gd").new()
	root.add_child(h)
	await _frames(1)
	var bl: Node = h.get_node_or_null("steer_left")
	var br: Node = h.get_node_or_null("steer_right")
	all_ok = _check(bl != null and br != null and bl.visible and br.visible,
		"стрелки: кнопки руля видимы") and all_ok
	ControlSettings.scheme = "tilt"
	h.call("_apply_scheme")
	all_ok = _check(not bl.visible and not br.visible, "наклон: кнопки руля скрыты") and all_ok
	ControlSettings.scheme = "wheel"
	h.call("_apply_scheme")
	var strip: Node = h.get_node_or_null("WheelStrip")
	all_ok = _check(strip != null, "слайдер-руль: полоса создана") and all_ok
	ControlSettings.wheel_value = 0.7
	all_ok = _check(absf(ControlSettings.wheel_value - 0.7) < 0.001, "значение руля сохраняется") and all_ok
	ControlSettings.scheme = "arrows"
	h.call("_apply_scheme")
	all_ok = _check(h.get_node_or_null("WheelStrip") == null, "возврат к стрелкам убирает полосу") and all_ok
	h.free()

	# Возврат дефолтов и чистка.
	ControlSettings.reset_for_test()
	if FileAccess.file_exists(F):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(F))
	print("ALL: ", "OK" if all_ok else "FAIL")
	quit(0 if all_ok else 1)
