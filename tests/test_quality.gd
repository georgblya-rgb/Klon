extends SceneTree
## Тест пресетов графики (spec-007 G1 / AA.2): применение к Environment,
## границы авто-разрешения, персист настроек.
## Запуск: godot --headless --path . --script res://tests/test_quality.gd


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _init() -> void:
	var ok := true
	if FileAccess.file_exists(QualityManager.PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QualityManager.PATH))
	QualityManager.reset_for_test()
	QualityManager.load_settings()
	print("=== spec-007 G1: качество графики ===")

	# Дефолт: Высокая, авто-разрешение вкл, glow+тени активны.
	ok = _check(QualityManager.preset == 2, "пресет по умолчанию — Высокая") and ok
	ok = _check(QualityManager.auto_scale, "авто-разрешение вкл") and ok
	ok = _check(QualityManager.glow_enabled() and QualityManager.shadows_enabled(),
		"High: glow + тени включены") and ok

	# Применение к Environment: ACES, glow, туман, контраст.
	var env := Environment.new()
	QualityManager.apply_environment(env)
	ok = _check(env.glow_enabled, "glow применён к Environment") and ok
	ok = _check(env.tonemap_mode == Environment.TONE_MAPPER_ACES, "ACES-тонмап") and ok
	ok = _check(env.fog_enabled and env.adjustment_enabled, "туман + контраст") and ok

	# Пресет Низкая: glow/тени выкл, нижняя граница разрешения0.55.
	QualityManager.preset = 0
	var env0 := Environment.new()
	QualityManager.apply_environment(env0)
	ok = _check(not env0.glow_enabled, "Low: glow выкл") and ok
	ok = _check(not QualityManager.shadows_enabled(), "Low: тени выкл") and ok
	ok = _check(absf(QualityManager.scale_min() - 0.55) < 0.001, "Low: min scale 0.55") and ok

	# Авто-шаг разрешения: просадка FPS → вниз, запас → вверх, пол в границах.
	var lo := QualityManager.scale_min()
	var hi := QualityManager.scale_max()
	var down := QualityManager.auto_step(60.0, hi)
	ok = _check(down < hi, "авто: 60 FPS → разрешение вниз") and ok
	var up := QualityManager.auto_step(95.0, lo)
	ok = _check(up > lo, "авто: 95 FPS → разрешение вверх") and ok
	var floored := QualityManager.auto_step(10.0, 0.1)
	ok = _check(floored >= lo, "авто: пол в границах пресета") and ok

	# Персист настроек.
	QualityManager.preset = 3
	QualityManager.auto_scale = false
	QualityManager.show_fps = true
	QualityManager.save_settings()
	QualityManager.reset_for_test()
	QualityManager.load_settings()
	ok = _check(QualityManager.preset == 3 and not QualityManager.auto_scale
		and QualityManager.show_fps, "настройки пережили перезагрузку") and ok

	# Возврат дефолтов и чистка.
	QualityManager.reset_for_test()
	if FileAccess.file_exists(QualityManager.PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QualityManager.PATH))
	print("ALL: ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)
