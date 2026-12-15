extends SceneTree
## Регрессионный пробник кадрового бюджета СКРИПТОВ/ФИЗИКИ в headless CI.
## ВАЖНО: это НЕ аппаратный замер AA.2 (нет GPU, нет SurfaceFlinger) — только
## индикатор деградации игрового кода между коммитами. Зачёт 90+ FPS даёт
## только Reports/Performance/fps-scenario.md на Dimensity 8300-Ultra.
## Печатает строку FRAME p50=..ms p95=..ms; выход всегда 0 (WARN в логе).
## Запуск: godot --headless --path . --script res://tests/frame_probe.gd

const WARMUP := 90
const SAMPLES := 420
const WARN_MS := 40.0


func _initialize() -> void:
	var packed := load("res://scenes/race/race.tscn") as PackedScene
	if packed == null:
		push_error("FRAME_BUDGET_FAIL scene missing")
		quit(1)
		return
	var race := packed.instantiate()
	root.add_child(race)
	await physics_frame  # _ready сцены и автолоады откладываются до первого кадра
	# Профиль обязан существовать после сборки сцены (автолоад или созданный сценой).
	var prof := root.get_node_or_null("Profile")
	if prof == null:
		quit(1)
		return

	var times: Array[float] = []
	for i in WARMUP + SAMPLES:
		var t0 := Time.get_ticks_usec()
		await physics_frame
		var dt_us := Time.get_ticks_usec() - t0
		if i >= WARMUP:
			times.append(float(dt_us) / 1000.0)
	race.free()

	times.sort()
	var p50: float = times[times.size() / 2]
	var p95: float = times[int(float(times.size()) * 0.95)]
	var verdict := "FRAME_BUDGET_OK" if p95 <= WARN_MS else "FRAME_BUDGET_WARN"
	print("FRAME p50=%.2fms p95=%.2fms samples=%d %s (script+physics only, not a device FPS)" % [
		p50, p95, times.size(), verdict
	])
	quit(0)
