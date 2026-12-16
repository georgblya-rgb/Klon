extends SceneTree
## Тест карьеры (Часть 9 / спека 004): 50 событий, открытие по цепочке,
## звёзды и награды, машина-веха с компенсацией, персистентность сейва.
## Запуск: godot --headless --path . --script res://tests/test_career.gd

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	var ok := true
	for t: String in [
		"test_data_50",
		"test_unlock_chain",
		"test_next_event",
		"test_stars_rules",
		"test_career_rewards_and_persist",
		"test_milestone_car_and_compensation",
	]:
		var result: Variant = call(t)
		if result == true:
			passed += 1
			print("PASS ", t)
		else:
			failed += 1
			push_error("FAIL " + t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func test_data_50() -> bool:
	var ok: bool = CareerService.TOTAL == 50
	ok = ok and CareerService.CHAPTERS * CareerService.EVENTS_PER_CHAPTER == 50
	var ids: Dictionary = {}
	for i: int in 50:
		var ev: Dictionary = CareerService.event_at(i)
		if ev.is_empty():
			push_error("empty event %d" % i)
			return false
		var key := "%s-%s" % [str(ev["chapter"]), str(ev["inChapter"])]
		if ids.has(key):
			push_error("dup " + key)
			ok = false
		ids[key] = true
		if int(ev["cash"]) < 0:
			ok = false
		if int(ev["trackVariant"]) < 0 or int(ev["trackVariant"]) > 5:
			push_error("bad variant %d" % i)
			ok = false
	# Вехи спеки 9.2–9.6: события 10/20/30/40/50 — машины.
	var milestones := {9: "ar_kromka", 19: "ka_ebb", 29: "ra_crease", 39: "lu_prism", 49: "va_meridian"}
	for idx: Variant in milestones:
		var ev: Dictionary = CareerService.event_at(int(idx))
		ok = ok and str(ev.get("carReward", "")) == str(milestones[idx])
		ok = ok and int(ev.get("cash", -1)) == 0  # веха без наличной награды
	# Награды главы 1 — по спеке 9.2.
	ok = ok and int(CareerService.event_at(0).get("cash", -1)) == 500
	ok = ok and int(CareerService.event_at(4).get("cash", -1)) == 1500
	ok = ok and int(CareerService.event_at(8).get("cash", -1)) == 2500
	# Вне диапазона — пусто.
	ok = ok and CareerService.event_at(-1).is_empty() and CareerService.event_at(50).is_empty()
	return ok


func test_unlock_chain() -> bool:
	var fresh: Dictionary = {}
	var ok: bool = CareerService.is_unlocked(0, fresh)
	ok = ok and not CareerService.is_unlocked(1, fresh)
	ok = ok and not CareerService.is_unlocked(10, fresh)
	var p1: Dictionary = {"0": 1}
	ok = ok and CareerService.is_unlocked(1, p1)
	# Цепочка: idx9 открыт при выполнении idx8; idx10 (глава 2) — только после idx9.
	var almost: Dictionary = {"0": 3, "1": 2, "2": 1, "3": 3, "4": 2, "5": 1, "6": 3, "7": 2, "8": 1}
	ok = ok and CareerService.is_unlocked(9, almost)
	ok = ok and not CareerService.is_unlocked(10, almost)
	almost["9"] = 1
	ok = ok and CareerService.is_unlocked(10, almost)
	return ok


func test_next_event() -> bool:
	var ok: bool = CareerService.next_event_idx({}) == 0
	ok = ok and CareerService.next_event_idx({"0": 2}) == 1
	var full: Dictionary = {}
	for i: int in 50:
		full[str(i)] = 1
	ok = ok and CareerService.next_event_idx(full) == -1
	# Пропущенное (чит-сейв) — вернётся к первому непройденному открытому.
	ok = ok and CareerService.next_event_idx({"0": 1, "1": 1, "2": 1}) == 3
	return ok


func test_stars_rules() -> bool:
	var ok: bool = CareerService.stars_for(1, 0) == 3
	ok = ok and CareerService.stars_for(2, 0) == 2
	ok = ok and CareerService.stars_for(4, 0) == 1  # «финишировать» — любая позиция
	ok = ok and CareerService.stars_for(3, 1) == 0  # победа не взята
	ok = ok and CareerService.stars_for(2, 2) == 2
	ok = ok and CareerService.stars_for(3, 3) == 1
	ok = ok and CareerService.stars_for(4, 3) == 0
	return ok


func test_career_rewards_and_persist() -> bool:
	var path := "user://t_career.json"
	var p := _fresh(path)
	var ok := true
	# Условие выполнено: деньги + чертежи + запись звёзд.
	var r: Dictionary = p.complete_career_event(0, 2, 500, "")
	ok = ok and bool(r.get("ok", false)) and int(r.get("cash", 0)) == 500
	ok = ok and p.cash == 500
	ok = ok and int(p.blueprints.get(CarCatalog.DELTA_ID, 0)) == 2
	ok = ok and p.races_played == 1
	ok = ok and int(p.career_progress.get("0", 0)) == 2
	# Повтор (меньше звёзд) — без второго зачисления, звёзды не ухудшаются.
	var r2: Dictionary = p.complete_career_event(0, 1, 500, "")
	ok = ok and bool(r2.get("ok", false)) and int(r2.get("cash", 0)) == 0
	ok = ok and p.cash == 500 and int(p.career_progress.get("0", 0)) == 2
	# Провал условия — без награды.
	var r3: Dictionary = p.complete_career_event(1, 0, 800, "")
	ok = ok and not bool(r3.get("ok", false)) and p.cash == 500 and not p.career_progress.has("1")
	# Персистентность.
	p.save_now()
	var p2 := _reload(path)
	ok = ok and int(p2.career_progress.get("0", 0)) == 2 and p2.cash == 500
	if not ok:
		print("  career: cash=", p2.cash, " progress=", p2.career_progress)
	p.free()
	p2.free()
	return ok


func test_milestone_car_and_compensation() -> bool:
	var path := "user://t_career_ms.json"
	var p := _fresh(path)
	var ok := true
	# Прогресс до события 20 (idx19): глава 1 пройдена.
	for i: int in 19:
		p.career_progress[str(i)] = 1
	# Машина-веха выдаётся (ka_ebb не в гараже).
	var r: Dictionary = p.complete_career_event(19, 3, 0, CarCatalog.EVENT_CAR_ID)
	ok = ok and bool(r.get("car", false)) and p.owned_cars.has(CarCatalog.EVENT_CAR_ID)
	# УжеOwned на первом прохождении — компенсация без второй выдачи.
	var p2 := _fresh("user://t_career_ms2.json")
	for i: int in 19:
		p2.career_progress[str(i)] = 1
	p2.owned_cars.append(CarCatalog.EVENT_CAR_ID)
	var r2: Dictionary = p2.complete_career_event(19, 3, 0, CarCatalog.EVENT_CAR_ID)
	ok = ok and not bool(r2.get("car", true))
	ok = ok and int(r2.get("compensation", -1)) == CarCatalog.EVENT_COMPENSATION_CASH
	ok = ok and p2.owned_cars.count(CarCatalog.EVENT_CAR_ID) == 1
	if not ok:
		print("  milestone: r=", r, " r2=", r2)
	p.free()
	p2.free()
	return ok


func _fresh(path: String) -> ProfileService:
	var p := load("res://scripts/profile.gd").new() as ProfileService
	p.save_path = path
	p.delete_save_files()
	root.add_child(p)
	p.load_now()
	return p


func _reload(path: String) -> ProfileService:
	var p := load("res://scripts/profile.gd").new() as ProfileService
	p.save_path = path
	root.add_child(p)
	p.load_now()
	return p
