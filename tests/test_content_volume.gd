extends SceneTree
## Аудит объёма контента против TXT V6 FINAL (Части 8/10/12/13/14, AB.3):
## палитра 50+/диски 20+, режимы спринт/циркулярная (круги, соперники,
## rubber-band якорь), 36 машин, 50 событий карьеры, 32 спецсобытия,
## энергия 12/+480 с, реклама NotConfigured (без SDK).
## Запуск: godot --headless --path . --script res://tests/test_content_volume.gd


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _spawn(mode: String) -> Node:
	var pn: Node = root.get_node_or_null("/root/Profile")
	if pn == null:
		pn = load("res://scripts/profile.gd").new()
		pn.name = "Profile"
		root.add_child(pn)
	var p := pn as ProfileService
	p.delete_save_files()
	p.load_now()
	p.pending_mode = mode
	var packed := load("res://scenes/race/race.tscn") as PackedScene
	var race := packed.instantiate()
	root.add_child(race)
	await physics_frame
	return race


func _init() -> void:
	var ok := true
	create_timer(60.0).timeout.connect(func() -> void:
		print("ALL: FAIL (watchdog60s)")
		quit(1)
	)
	# Автолоады регистрируются после первого кадра в --script mode.
	await _frames(2)
	print("=== Аудит объёма контента (TXT V6 FINAL) ===")

	# Объёмы контента (Части 10/13/14, Y/Z).
	ok = _check(Tuning.COLORS.size() >= 50, "палитра цветов >=50 (%d)" % Tuning.COLORS.size()) and ok
	ok = _check(Tuning.DISC_COLORS.size() >= 20, "цвета дисков >=20 (%d)" % Tuning.DISC_COLORS.size()) and ok
	ok = _check(CarCatalog.CARS.size() >= 36, "каталог >=36 машин (%d)" % CarCatalog.CARS.size()) and ok
	ok = _check(CareerService.CHAPTERS * CareerService.EVENTS_PER_CHAPTER == 50, "карьера 5 глав x 10 = 50") and ok
	ok = _check(SpecialEvents.EVENTS.size() == 32, "32 спецсобытия") and ok
	ok = _check(ProfileService.ENERGY_CAP == 12 and ProfileService.REGEN_EVERY_SECONDS == 480,
		"энергия 12 / +1 за 480 с") and ok
	ok = _check(AdAvailability.NOT_CONFIGURED == false, "реклама NotConfigured (без SDK)") and ok

	# Режимы (Часть 8): параметры гонки ставятся в _ready из pending_mode.
	var r1: Node = await _spawn("sprint")
	ok = _check(str(r1.get("_mode")) == "sprint", "спринт: режим считан") and ok
	ok = _check(int(r1.get("_laps")) == 1, "спринт: 1 круг") and ok
	ok = _check(int(r1.get("_rival_count")) == 3, "спринт: 3 соперника") and ok
	r1.free()

	var r2: Node = await _spawn("circular")
	ok = _check(str(r2.get("_mode")) == "circular", "циркулярная: режим считан") and ok
	ok = _check(int(r2.get("_laps")) == 3, "циркулярная: 3 круга") and ok
	ok = _check(int(r2.get("_rival_count")) == 4, "циркулярная: 4 соперника") and ok
	var rivals: Array = r2.get("rivals") as Array
	ok = _check(rivals.size() == 4, "циркулярная: 4 машины на сетке") and ok
	if rivals.size() > 0:
		var aiv: Variant = (rivals[0] as AiCar).get("rubber_anchor")
		ok = _check(aiv == r2.get("player"), "rubber-band: якорь — игрок") and ok
	r2.free()

	print("ALL: ", "OK" if ok else "FAIL")
	quit(0 if ok else 1)
