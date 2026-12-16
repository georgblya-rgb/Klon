extends SceneTree
## R4.1 (AA.7 п.3) — вертикальный сценарий ЦЕЛИКОМ:
## свежий профиль → гонки с резервом энергии и гарантированными чертежами →
## накопление Cash+Blueprints → атомарная покупка → рестарт сейва и выбор машины →
## спецсобытие до Archived (включая компенсацию без второй выдачи) →
## инварианты: энергия события не трогает основную, реклама NotConfigured.
## Запуск: godot --headless --path . --script res://tests/test_vertical_scenario.gd

var passed: int = 0
var failed: int = 0
var _stage := "init"


func _initialize() -> void:
	var ok := true

	# --- 1. Свежий профиль (AA.7) ---
	_stage = "fresh"
	var path := "user://t25_scenario.json"
	var p := _fresh(path)
	ok = ok and _check(p.owned_cars == [CarCatalog.STARTER_ID], "стартовый подарок")
	ok = ok and _check(p.energy == 12 and p.selected_car_id == CarCatalog.STARTER_ID, "энергия/выбор")

	# --- 2. Гонки: резерв энергии + гарантированные чертежи (+2/гонку) ---
	_stage = "accumulate"
	for i: int in 3:
		var res: Dictionary = p.begin_race_start("sc-%d" % i)
		ok = ok and _check(bool(res.get("ok", false)), "резерв старта %d" % i)
		ok = ok and _check(p.confirm_race_start(), "confirm %d" % i)
		p.grant_race_rewards(1, 0)  # победа: 800+200, +2bp в DELTA (ar_skat 3000)
	ok = ok and _check(p.cash == 3000, "накопление наличных (3000)")
	ok = ok and _check(int(p.blueprints.get(CarCatalog.DELTA_ID, 0)) == 6, "накопление чертежей (6)")
	ok = ok and _check(p.energy == 6, "энергия после трёх стартов (6)")

	# --- 3. Одна атомарная покупка (AA.4) ---
	_stage = "purchase"
	var buy: Dictionary = p.try_purchase_car(CarCatalog.DELTA_ID)
	ok = ok and _check(bool(buy.get("ok", false)), "покупка прошла")
	ok = ok and _check(p.cash == 0 and int(p.blueprints.get(CarCatalog.DELTA_ID, 0)) == 3, "оба списания")
	ok = ok and _check(p.purchase_journal.size() == 1 and str(p.purchase_journal[0].get("requestId", "")) != "", "журнал requestId")

	# --- 4. Рестарт сейва + выбор машины (Y.3) ---
	_stage = "restart_select"
	ok = ok and _check(bool(p.select_car(CarCatalog.DELTA_ID).get("ok", false)), "выбор после покупки")
	p.save_now()
	var p2 := _reload(path)
	ok = ok and _check(p2.owned_cars.has(CarCatalog.DELTA_ID), "владение после рестарта")
	ok = ok and _check(p2.selected_car_id == CarCatalog.DELTA_ID, "выбор после рестарта")
	ok = ok and _check(p2.cash == 0, "баланс после рестарта")
	p.free()
	p = p2

	# --- 5. Спецсобытие до Archived (Y.5) ---
	_stage = "event"
	var ev := load("res://scripts/event_service.gd").new(p) as EventService
	p.event_pinned = "special_03"  # детерминизм M2: награда ka_ebb в любой день
	var inst: Dictionary = ev.ensure_instance(p.now())
	ok = ok and _check(str(inst.get("eventId", "")) == "special_03", "инстанс")
	ok = ok and _check(bool(ev.register(p.now()).get("ok", false)), "регистрация")
	var energy_pre := p.energy
	for i: int in EventService.NODES.size():
		var r: Dictionary = ev.reserve_attempt(i, p.now() + i)
		ok = ok and _check(bool(r.get("ok", false)), "резерв узла %d" % i)
		ok = ok and _check(bool(ev.confirm_attempt(p.now() + i).get("ok", false)), "confirm узла %d" % i)
		var fin: Dictionary = ev.complete_node(int(EventService.NODES[i]["targetPlace"]), p.now() + i)
		ok = ok and _check(bool(fin.get("completed", false)), "узел %d завершён" % i)
		# Рестарт сейва на середине события: применённый прогресс переживает
		# перезагрузку (activeAttempt/progress в одном атомарном сейве).
		if i == 0:
			p.save_now()
			var pmid := _reload(path)
			ok = ok and _check(
				(pmid.event_state.get("progress", {}) as Dictionary).has("n1"),
				"прогресс события пережил рестарт",
			)
			ev = load("res://scripts/event_service.gd").new(pmid) as EventService
			p.free()
			p = pmid
	ok = ok and _check(ev.status() == "RewardReady", "RewardReady")
	ok = ok and _check(p.energy == energy_pre, "энергия не тронута событием")
	var claim: Dictionary = ev.claim_rewards(p.now())
	ok = ok and _check(bool(claim.get("car", false)) and p.owned_cars.has(CarCatalog.EVENT_CAR_ID), "выдача машины")
	ok = ok and _check(ev.status() == "Archived", "Archived")
	# Билеты: 6-3=3; реген +1/2100с → 4.
	ok = ok and _check(int((p.event_state.get("tickets", {}) as Dictionary).get("count", -1)) == 3, "билеты после серии (3)")
	ev.catch_up(p.now() + ProfileService.EVENT_TICKET_REGEN + 1)
	ok = ok and _check(int((p.event_state.get("tickets", {}) as Dictionary).get("count", -1)) == 4, "реген билета (+1)")

	# --- 5b. Повтор из архива: отдельная попытка, не вторая выдача ---
	_stage = "archive_restart"
	ok = ok and _check(bool(ev.restart_from_archive(p.now() + 100).get("ok", false)), "повтор из архива")
	ok = ok and _check(bool(ev.register(p.now() + 101).get("ok", false)), "re-register")
	for i: int in EventService.NODES.size():
		ok = ok and _check(bool(ev.reserve_attempt(i, p.now() + 200 + i).get("ok", false)), "повтор: резерв %d" % i)
		ev.confirm_attempt(p.now() + 200 + i)
		ok = ok and _check(bool(ev.complete_node(int(EventService.NODES[i]["targetPlace"]), p.now() + 200 + i).get("completed", false)), "повтор: узел %d" % i)
	# Снимок ДО второго claim: награды узлов второй серии уже в кошельке.
	var cash_before := p.cash
	var claim2: Dictionary = ev.claim_rewards(p.now() + 300)
	ok = ok and _check(bool(claim2.get("ok", false)), "второй claim")
	ok = ok and _check(not bool(claim2.get("car", true)), "без второй выдачи")
	ok = ok and _check(int(claim2.get("compensation", -1)) == CarCatalog.EVENT_COMPENSATION_CASH, "компенсация")
	ok = ok and _check(p.cash == cash_before + CarCatalog.EVENT_COMPENSATION_CASH, "cash +500")

	# --- 6. Инварианты: энергия и реклама (AA.5) ---
	_stage = "invariants"
	ok = ok and _check(p.energy == energy_pre, "энергия события = до события")
	ok = ok and _check(AdAvailability.is_reward_available() == false, "реклама недоступна")
	ok = ok and _check(AdAvailability.request_reward("energy_panel") == false, "реклама не запрашивается")

	p.delete_save_files()
	p.free()
	print("Results: %d passed, %d failed" % [1 if ok else 0, 0 if ok else 1])
	quit(0 if ok else 1)


func _check(cond: bool, what: String) -> bool:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL [%s] %s" % [_stage, what])
	return cond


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
