extends SceneTree
## Тест тюнинга (spec-006 M6 / AC-5, Часть 13):6 слотов ур.1–5 с ценами
##2000…15000, множители к базе каталога, setup-слайдеры, визуал, персистентность.


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _phys(n: int) -> void:
	for i: int in n:
		await physics_frame


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _init() -> void:
	var all_ok := true
	var p := load("res://scripts/profile.gd").new() as ProfileService
	root.add_child(p)
	p.delete_save_files()
	p.load_now()
	var cid := CarCatalog.DELTA_ID
	print("=== spec-006 M6: тюнинг ===")

	# Дефолты: без апгрейдов множители1.0.
	all_ok = _check(absf(Tuning.speed_mult(p, cid) - 1.0) < 0.001, "без апгрейдов ×1.0") and all_ok
	all_ok = _check(Tuning.SLOTS.size() >= 6, "6 слотов (Часть13)") and all_ok
	all_ok = _check(Tuning.LEVEL_COST[0] == 2000 and Tuning.LEVEL_COST[4] == 15000,
		"цены2000…15000") and all_ok

	# Покупка уровней: цена растёт, кэш списывается.
	p.cash = 50000
	var r: Dictionary = Tuning.buy(p, cid, "engine")
	all_ok = _check(bool(r.get("ok", false)) and Tuning.level(p, cid, "engine") == 1
		and p.cash == 48000, "ур.1 за2000") and all_ok
	r = Tuning.buy(p, cid, "engine")
	all_ok = _check(bool(r.get("ok", false)) and p.cash == 44000, "ур.2 за4000") and all_ok
	# Множитель скорости: engine2 = +8% + gearbox0 →1.08.
	all_ok = _check(absf(Tuning.speed_mult(p, cid) - 1.08) < 0.001, "speed ×1.08 (engine ур.2)") and all_ok
	# До ур.5 и отказ на ур.5.
	while Tuning.level(p, cid, "engine") < Tuning.MAX_LEVEL:
		r = Tuning.buy(p, cid, "engine")
		all_ok = _check(bool(r.get("ok", false)), "покупка ур.%d" % int(r.get("level", -1))) and all_ok
	r = Tuning.buy(p, cid, "engine")
	all_ok = _check(not bool(r.get("ok", true)) and str(r.get("reason", "")) == "max", "отказ: максимум") and all_ok
	# speed: engine5 = +20%.
	all_ok = _check(absf(Tuning.speed_mult(p, cid) - 1.20) < 0.001, "speed ×1.20 (engine ур.5)") and all_ok
	# Недостаточно кэша.
	p.cash = 100
	r = Tuning.buy(p, cid, "suspension")
	all_ok = _check(not bool(r.get("ok", true)) and str(r.get("reason", "")) == "cash", "отказ: нет кэша") and all_ok

	# Setup-слайдеры: clamp и множители.
	Tuning.set_setup(p, cid, "downforce", 1.0)
	Tuning.set_setup(p, cid, "gearing", 0.5)
	var st: Dictionary = Tuning.setup_vals(p, cid)
	all_ok = _check(absf(float(st["downforce"]) - 1.0) < 0.001
		and absf(float(st["gearing"]) - 0.5) < 0.001, "setup сохранён") and all_ok
	Tuning.set_setup(p, cid, "gearing", 9.9)
	st = Tuning.setup_vals(p, cid)
	all_ok = _check(absf(float(st["gearing"]) - 1.0) < 0.001, "clamp setup ≤1") and all_ok

	# Визуал.
	Tuning.set_visual(p, cid, "color", "#d94f1e")
	Tuning.set_visual(p, cid, "neon", true)
	var vis: Dictionary = Tuning.visuals(p, cid)
	all_ok = _check(str(vis.get("color", "")) == "#d94f1e" and bool(vis.get("neon", false)),
		"визуал сохранён") and all_ok

	# Персистентность: перезагрузка через capture/apply.
	var p2 := load("res://scripts/profile.gd").new() as ProfileService
	root.add_child(p2)
	p2.apply_state(p.capture_state())
	all_ok = _check(Tuning.level(p2, cid, "engine") == Tuning.MAX_LEVEL, "апгрейды пережили reload") and all_ok
	all_ok = _check(str(Tuning.visuals(p2, cid).get("color", "")) == "#d94f1e", "визуал пережил reload") and all_ok
	p2.free()

	# Применение в гонке: апгрейды и setup меняют статы игрока.
	await _frames(2)
	var prof: Node = root.get_node_or_null("/root/Profile")
	if prof == null:
		print("[FAIL] нет автолоада Profile")
		quit(1)
		return
	prof.call("delete_save_files")
	prof.call("load_now")
	prof.set("cash", 50000)
	prof.set("selected_car_id", cid)
	var upg: Dictionary = {cid: {"engine": 5, "suspension": 3, "brakes": 2}}
	prof.set("upgrades", upg)
	var setup: Dictionary = {cid: {"downforce": 1.0, "gearing": 1.0}}
	prof.set("car_setup", setup)
	var packed := load("res://scenes/race/race.tscn") as PackedScene
	var race: Node = packed.instantiate()
	root.add_child(race)
	await physics_frame
	var waited := 0
	while int(race.phase) == 1 and waited < 3000:
		await physics_frame
		waited += 1
	all_ok = _check(int(race.phase) == 2, "гонка до RACING") and all_ok
	var base: Dictionary = CarCatalog.get_car(cid)
	var pl: Node = race.get("player")
	var expect_spd: float = float(base.get("maxSpeed", 0)) * 1.20 * 0.95
	all_ok = _check(absf(float(pl.get("max_speed")) - expect_spd) < 0.01,
		"max_speed = база×1.20×0.95 (engine5 + передатка)") and all_ok
	all_ok = _check(float(pl.get("grip_scale")) > 1.3, "grip_scale >1.3 (подвеска3 + прижим)") and all_ok
	all_ok = _check(float(pl.get("brake_scale")) > 1.05, "brake_scale >1 (тормоза2)") and all_ok
	race.free()

	# Гараж: секция тюнинга существует.
	var g: Node = load("res://scenes/garage/garage.tscn").instantiate()
	root.add_child(g)
	await _frames(3)
	all_ok = _check(g.get_node_or_null("CarScroll/Root/TuneSection") != null, "секция ТЮНИНГ в гараже") and all_ok
	g.free()

	p.free()
	print("ALL: ", "OK" if all_ok else "FAIL")
	quit(0 if all_ok else 1)
