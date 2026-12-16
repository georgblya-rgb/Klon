extends SceneTree
## Регрессия аппаратных правок итоговой сборки (замечания бета-теста):
## — steer +1 = ВПРАВО (yaw отрицательный): ← влево, → вправо — инверсия
##   стрелок из беты не должна вернуться;
## — карта стрелок project.godot не перепутана (KEY_LEFT → steer_left);
## — акселерометр включён (без него схема «Наклон» мертва на Android).
## Запуск: godot --headless --path . --script res://tests/test_steer_sign.gd


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _init() -> void:
	var ok := true
	print("=== Итоговая сборка: знаки управления ===")

	# Карта ввода: ← → steer_left, → → steer_right (клавиатура/коды Godot).
	var kl := InputEventKey.new()
	kl.keycode = KEY_LEFT
	var kr := InputEventKey.new()
	kr.keycode = KEY_RIGHT
	ok = _check(InputMap.event_is_action(kl, "steer_left"), "клавиша ← → steer_left") and ok
	ok = _check(InputMap.event_is_action(kr, "steer_right"), "клавиша → → steer_right") and ok

	# Акселерометр: ProjectSettings флаг (с Godot 4.3 default=false).
	ok = _check(bool(ProjectSettings.get_setting("input_devices/sensors/enable_accelerometer", false)),
		"input_devices/sensors/enable_accelerometer=true") and ok

	# Физика руля (apply_arcade_forces): +1 = вправо → yaw убывает,
	# −1 = влево → yaw растёт. Кадр ожидаем, чтобы тело вошло в дерево
	# (иначе global_transform падает с !is_inside_tree).
	var car := BaseCar.new()
	root.add_child(car)
	await _frames(1)
	car.apply_arcade_forces(0.016, 1.0, 0.0, 1.0, 7.0, 50.0, 9.0)
	var yaw_right: float = car.angular_velocity.y
	car.angular_velocity = Vector3.ZERO
	car.apply_arcade_forces(0.016, 1.0, 0.0, -1.0, 7.0, 50.0, 9.0)
	var yaw_left: float = car.angular_velocity.y
	car.free()
	ok = _check(yaw_right < 0.0, "steer+1 (вправо) → отрицательный yaw") and ok
	ok = _check(yaw_left > 0.0, "steer−1 (влево) → положительный yaw") and ok

	print("ALL: ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)
