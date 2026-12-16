extends SceneTree
## Этап 2.5 (R1): каталог, стартовый подарок, атомарная покупка по каталогу,
## выбор машины, миграция сейва v1→v2, дефолт и pending-возврат билета события.
## Запуск: godot --headless --path . --script res://tests/test_catalog_profile.gd

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	for t: String in [
		"test_starter_gift_and_selection",
		"test_purchase_via_catalog",
		"test_catalog_full_36",
		"test_selection_persists_and_validates",
		"test_save_migration_v1",
		"test_event_state_default_and_pending_refund",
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


func test_catalog_full_36() -> bool:
	# Часть 10: ровно 36 машин, уникальные ID, диапазоны скоростей классов (10.1),
	# правило чертежей A/S=10 (10.4), стартовый подарок gratis.
	var ok: bool = CarCatalog.CARS.size() == 36
	var ids: Dictionary = {}
	var class_speeds := {"D": [180, 210], "C": [210, 250], "B": [250, 290], "A": [290, 330], "S": [330, 400]}
	for c: Dictionary in CarCatalog.CARS:
		var id := str(c["id"])
		if ids.has(id):
			ok = false
			push_error("duplicate id " + id)
		ids[id] = true
		var cls := str(c["class"])
		var kmh: float = float(c["maxSpeed"]) * 3.6
		var rng: Array = class_speeds.get(cls, [0, 0])
		if kmh < float(rng[0]) - 0.6 or kmh > float(rng[1]) + 0.6:
			ok = false
			push_error("%s speed %.1f out of %s" % [id, kmh, str(rng)])
		var bp: int = int(c["priceBlueprints"])
		if (cls == "A" or cls == "S") and bp != 10:
			ok = false
			push_error(id + " A/S blueprint rule")
		if int(c["priceCash"]) < 0 or int(c["goldPrice"]) < 0:
			ok = false
	var starter: Dictionary = CarCatalog.get_car(CarCatalog.STARTER_ID)
	ok = ok and int(starter.get("priceCash", -1)) == 0
	ok = ok and CarCatalog.get_car(CarCatalog.EVENT_CAR_ID).size() > 0
	ok = ok and CarCatalog.all_ids().size() == 36
	return ok


func _make_profile(path: String) -> ProfileService:
	var p := load("res://scripts/profile.gd").new() as ProfileService
	p.save_path = path
	p.delete_save_files()
	root.add_child(p)
	p.load_now()  # явно: _ready отложен до первого кадра в SceneTree --script
	return p


func test_starter_gift_and_selection() -> bool:
	var p := _make_profile("user://t25_fresh.json")
	var ok: bool = p.owned_cars == [CarCatalog.STARTER_ID]
	ok = ok and p.selected_car_id == CarCatalog.STARTER_ID
	ok = ok and p.event_state.get("status", "") == "none"
	var tk: Dictionary = p.event_state.get("tickets", {})
	ok = ok and int(tk.get("count", -1)) == ProfileService.EVENT_TICKET_CAP
	# Подарок — выдача: покупать его нельзя.
	var buy: Dictionary = p.try_purchase_car(CarCatalog.STARTER_ID)
	ok = ok and bool(buy.get("ok", true)) == false and str(buy.get("reason", "")) == "unknown_car"
	p.free()
	return ok


func test_purchase_via_catalog() -> bool:
	var p := _make_profile("user://t25_purchase.json")
	var ok := true
	var car: Dictionary = CarCatalog.get_car(CarCatalog.DELTA_ID)
	ok = ok and int(car.get("priceCash", 0)) == 3000 and int(car.get("priceBlueprints", 0)) == 3
	# Без чертежей (наличные хватает) — отказ, баланс не тронут.
	p.cash = 4000
	var r1: Dictionary = p.try_purchase_car(CarCatalog.DELTA_ID)
	ok = ok and not bool(r1.get("ok", true)) and str(r1.get("reason", "")) == "blueprints"
	ok = ok and p.cash == 4000 and p.owned_cars == [CarCatalog.STARTER_ID]
	# Без наличных при наличии чертежей — отказ, ничего не списано.
	p.cash = 100
	p.blueprints[CarCatalog.DELTA_ID] = 5
	var r2: Dictionary = p.try_purchase_car(CarCatalog.DELTA_ID)
	ok = ok and not bool(r2.get("ok", true)) and str(r2.get("reason", "")) == "cash"
	ok = ok and p.cash == 100 and int(p.blueprints.get(CarCatalog.DELTA_ID, 0)) == 5
	# Хватает обоих — атомарно: оба списания + журнал.
	p.cash = 3000
	var r3: Dictionary = p.try_purchase_car(CarCatalog.DELTA_ID)
	ok = ok and bool(r3.get("ok", false))
	ok = ok and p.cash == 0 and int(p.blueprints.get(CarCatalog.DELTA_ID, 0)) == 2
	ok = ok and p.owned_cars.has(CarCatalog.DELTA_ID) and p.purchase_journal.size() == 1
	# Повтор — отказ owned, баланс тот же.
	var r4: Dictionary = p.try_purchase_car(CarCatalog.DELTA_ID)
	ok = ok and not bool(r4.get("ok", true)) and str(r4.get("reason", "")) == "owned"
	ok = ok and p.cash == 0
	# Неизвестная машина — отказ.
	ok = ok and not bool(p.try_purchase_car("Z.CAR.X.999").get("ok", true))
	if not ok:
		print("  purchase: cash=%d bp=%s owned=%s" % [p.cash, str(p.blueprints), str(p.owned_cars)])
	p.free()
	return ok


func test_selection_persists_and_validates() -> bool:
	var path := "user://t25_select.json"
	var p := _make_profile(path)
	p.cash = 3000
	p.blueprints[CarCatalog.DELTA_ID] = 3
	var bought: Dictionary = p.try_purchase_car(CarCatalog.DELTA_ID)
	var ok: bool = bool(bought.get("ok", false))
	# Выбор только своей машины.
	ok = ok and not bool(p.select_car("Z.CAR.E.001").get("ok", true))
	ok = ok and bool(p.select_car(CarCatalog.DELTA_ID).get("ok", false))
	ok = ok and p.selected_car_id == CarCatalog.DELTA_ID
	p.save_now()
	# Рестарт: новый экземпляр читает сейв — владение и выбор на месте.
	var p2 := load("res://scripts/profile.gd").new() as ProfileService
	p2.save_path = path
	root.add_child(p2)
	p2.load_now()
	ok = ok and p2.owned_cars.has(CarCatalog.DELTA_ID)
	ok = ok and p2.selected_car_id == CarCatalog.DELTA_ID
	ok = ok and p2.cash == 0
	if not ok:
		print("  persist: owned=%s selected=%s" % [str(p2.owned_cars), p2.selected_car_id])
	p.free()
	p2.free()
	return ok


func test_save_migration_v1() -> bool:
	# Сейв v1 (без selectedCarId/eventState) читается: дефолты + подарок.
	var path := "user://t25_v1.json"
	var legacy := {
		"version": 1, "energy": 9, "nextRegenAt": 0, "cash": 777,
		"blueprints": {}, "ownedCars": [], "bestLapMs": 0, "racesPlayed": 2,
		"purchaseJournal": [], "raceStartJournal": [], "pendingStartId": "",
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy))
	f.close()
	var p := load("res://scripts/profile.gd").new() as ProfileService
	p.save_path = path
	root.add_child(p)
	p.load_now()
	var ok: bool = p.energy == 9 and p.cash == 777
	ok = ok and p.owned_cars == [CarCatalog.STARTER_ID]
	ok = ok and p.selected_car_id == CarCatalog.STARTER_ID
	ok = ok and p.event_state.get("status", "") == "none"
	# Версия новее билда по-прежнему отказывает (контракт этапа 2).
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	f2.store_string(JSON.stringify({"version": 999}))
	f2.close()
	p.load_now()
	ok = ok and p.cash == 777  # откатился не на мусор: осталось предыдущее применённое
	p.delete_save_files()
	p.free()
	return ok


func test_event_state_default_and_pending_refund() -> bool:
	var path := "user://t25_pending.json"
	var p := _make_profile(path)
	var tk: Dictionary = p.event_state.get("tickets", {})
	tk["count"] = 4
	p.event_state["tickets"] = tk
	p.event_state["pendingAttempt"] = "att-1"
	p.event_state["pendingNode"] = 1
	p.save_now()
	# Перезагрузка: билет возвращён до появления управления (Y.5).
	var p2 := load("res://scripts/profile.gd").new() as ProfileService
	p2.save_path = path
	root.add_child(p2)
	p2.load_now()
	var tk2: Dictionary = p2.event_state.get("tickets", {})
	var ok: bool = int(tk2.get("count", -1)) == 5
	ok = ok and str(p2.event_state.get("pendingAttempt", "x")) == ""
	ok = ok and int(p2.event_state.get("pendingNode", -1)) == -1
	# Кап не превышается.
	tk2["count"] = ProfileService.EVENT_TICKET_CAP
	p2.event_state["tickets"] = tk2
	p2.event_state["pendingAttempt"] = "att-2"
	p2.save_now()
	var p3 := load("res://scripts/profile.gd").new() as ProfileService
	p3.save_path = path
	root.add_child(p3)
	p3.load_now()
	ok = ok and int((p3.event_state.get("tickets", {}) as Dictionary).get("count", -1)) == ProfileService.EVENT_TICKET_CAP
	p3.delete_save_files()
	p.free()
	p2.free()
	p3.free()
	return ok
