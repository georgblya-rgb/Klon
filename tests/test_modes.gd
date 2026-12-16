extends SceneTree
## Тест режимов (spec-006 M5 / AC-5, Часть 8): дрифт — таймер60с, очки,
## множитель ×1..×5, звёзды5k/15k/30k и награда; время на круг — соло без
## соперников, запись траектории и призрак лучшего круга.


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _phys(n: int) -> void:
	for i: int in n:
		await physics_frame


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _make_profile() -> ProfileService:
	# Гонка читает узел "Profile": берём автолоад, а при его отсутствии —
	# создаём вручную (единственный узел с этим именем).
	var pn: Node = root.get_node_or_null("/root/Profile")
	if pn == null:
		pn = load("res://scripts/profile.gd").new()
		pn.name = "Profile"
		root.add_child(pn)
	var p := pn as ProfileService
	if p == null:
		print("[FAIL] Profile не ProfileService")
		quit(1)
		return null
	p.delete_save_files()
	p.load_now()
	return p


func _spawn(p: ProfileService, mode: String) -> Node:
	p.pending_mode = mode
	var packed := load("res://scenes/race/race.tscn") as PackedScene
	var race := packed.instantiate()
	root.add_child(race)
	await physics_frame
	return race


func _wait_racing(race: Node) -> bool:
	var waited := 0
	while int(race.phase) == 1 and waited < 3000:
		await physics_frame
		waited += 1
	return int(race.phase) == 2


func _init() -> void:
	var all_ok := true
	# Watchdog: любой runtime-ошибка в _init не должен висеть в CI —
	# принудительный выход через90с (тест считается проваленным).
	create_timer(90.0).timeout.connect(func() -> void:
		print("ALL: FAIL (watchdog90s)")
		quit(1)
	)
	# Автолоады и их _ready (Sound) регистрируются после первого кадра
	# в --script mode — спавн гонки только после этого.
	await _frames(2)
	print("=== spec-006 M5: режимы ===")

	# --- Дрифт ---
	var p := _make_profile()
	var race: Node = await _spawn(p, "drift")
	all_ok = _check(await _wait_racing(race), "дрифт: старт до RACING") and all_ok
	all_ok = _check(str(race.get("_mode")) == "drift", "режим дрифта считан") and all_ok
	all_ok = _check((race.get("rivals") as Array).is_empty()
		and (race.get("traffic") as Array).is_empty(), "дрифт — соло (без соперников)") and all_ok
	# Синхронные тики: очки и множитель (до пересчёта физики).
	race.set("race_time_s", 1.0)
	var pl: Node = race.get("player")
	pl.set("linear_velocity", Vector3(0, 0, 30))
	pl.set("drift_active", true)
	race.call("_drift_tick", 0.1)
	all_ok = _check(float(race.get("_drift_score")) > 0.0, "очки дрифта растут") and all_ok
	all_ok = _check(int(race.get("_drift_mult")) == 1, "множитель ×1 на старте") and all_ok
	race.set("_drift_score", 25000.0)
	race.call("_drift_tick", 0.1)
	all_ok = _check(int(race.get("_drift_mult")) == 3, "множитель ×3 от25k очков") and all_ok
	# Таймер0 → финиш:2★ (15k..30k) →1200 наличных.
	var cash0: int = int(p.cash)
	race.set("_drift_time_left", 0.05)
	await _phys(4)
	all_ok = _check(int(race.phase) == 3, "таймер дрифта = FINISHED") and all_ok
	all_ok = _check(int(p.cash) == cash0 + 1200, "награда2★ =1200") and all_ok
	var hud: Node = race.get("hud")
	var pos_txt: String = str(hud.get("_result_pos").get("text"))
	all_ok = _check(pos_txt.contains("ДРИФТ") and pos_txt.contains("★"),
		"результат: заголовок со звёздами") and all_ok
	race.free()
	p.free()

	# --- Время на круг ---
	p = _make_profile()
	race = await _spawn(p, "timeattack")
	all_ok = _check(await _wait_racing(race), "куг: старт до RACING") and all_ok
	all_ok = _check(str(race.get("_mode")) == "timeattack", "режим куга считан") and all_ok
	all_ok = _check((race.get("rivals") as Array).is_empty()
		and (race.get("traffic") as Array).is_empty(), "куг — соло") and all_ok
	await _phys(5)
	var rec: Array = race.get("_ghost_rec")
	all_ok = _check(rec.size() > 0, "траектория записывается") and all_ok
	var st: String = str((race.get("hud") as Node).get("status_label").get("text"))
	all_ok = _check(st.contains("КРУГ"), "статус круга в HUD") and all_ok
	# Лучший круг → призрак следующим кругом.
	var gr: Array = race.get("_ghost_rec")
	gr.clear()
	gr.append(Transform3D())
	gr.append(Transform3D())
	race.set("_best_lap_ms", 0)
	race.call("_on_player_lap", 1)
	all_ok = _check((race.get("_ghost_best") as Array).size() == 2, "призрак = записанный круг") and all_ok
	all_ok = _check(race.get_node_or_null("Ghost") != null, "узел призрака в сцене") and all_ok
	all_ok = _check((race.get("_ghost_rec") as Array).is_empty(), "запись сброшена на новый круг") and all_ok
	await _phys(3)
	var gh: Node3D = race.get("_ghost") as Node3D
	all_ok = _check(gh != null and is_instance_valid(gh), "призрак жив после кадров") and all_ok
	race.free()
	p.free()

	print("ALL: ", "OK" if all_ok else "FAIL")
	quit(0 if all_ok else 1)
