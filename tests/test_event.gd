extends SceneTree
## Этап 2.5 (R2): спецсобытие Y.5 — состояния, билеты cap6/+35мин, резерв на
## controlled start, возвраты, ledger-идемпотентность, выдача/компенсация/архив,
## Expired+tail, отсутствие влияния на основную энергию.
## Запуск: godot --headless --path . --script res://tests/test_event.gd

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	for t: String in [
		"test_instance_and_states",
		"test_ticket_cap_and_regen",
		"test_reserve_confirm_cancel",
		"test_node_completion_and_idempotency",
		"test_full_series_claim_and_archive_restart",
		"test_expiry_and_tail_window",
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


func _make(path: String) -> Array:
	var p := load("res://scripts/profile.gd").new() as ProfileService
	p.save_path = path
	p.delete_save_files()
	root.add_child(p)
	p.load_now()
	# Детерминизм (spec-006 M2): фиксируем серию special_03 — награда ka_ebb
	# (= CarCatalog.EVENT_CAR_ID) в любом календарном дне.
	p.event_pinned = "special_03"
	var ev := load("res://scripts/event_service.gd").new(p) as EventService
	return [p, ev]


func test_instance_and_states() -> bool:
	var pair := _make("user://t25e_inst.json")
	var p: ProfileService = pair[0]
	var ev: EventService = pair[1]
	var ok := true
	# До открытия — Announced достижим через opensAtUtc в будущем.
	p.event_state["instance"] = {
		"eventId": EventService.EVENT_ID, "configVersion": EventService.CONFIG_VERSION,
		"selectedFamily": EventService.FAMILY, "startedAtUtc": 1000,
		"opensAtUtc": 2000, "closesAtUtc": 1000 + EventService.DURATION_S,
		"contentHash": "local-x", "recoveryPolicy": EventService.RECOVERY_POLICY,
	}
	p.event_state["status"] = "Announced"
	ev.catch_up(1500)
	# Сырое чтение: ev.status() дёргает catch_up с реальным «сейчас».
	ok = ok and str(p.event_state.get("status", "")) == "Announced"
	ev.catch_up(2500)
	ok = ok and str(p.event_state.get("status", "")) == "EntryOpen"
	# Ленивое создание инстанса — все поля Y.5 на месте.
	p.event_state = p._default_event_state()
	var now := p.now()
	var inst: Dictionary = ev.ensure_instance(now)
	ok = ok and str(inst.get("eventId", "")) == "special_03"
	ok = ok and int(inst.get("configVersion", -1)) == EventService.CONFIG_VERSION
	ok = ok and str(inst.get("selectedFamily", "")) == str(SpecialEvents.by_id("special_03").get("family", ""))
	ok = ok and int(inst.get("closesAtUtc", 0)) == now + EventService.DURATION_S
	ok = ok and str(inst.get("contentHash", "")) != ""
	ok = ok and str(inst.get("recoveryPolicy", "")) == EventService.RECOVERY_POLICY
	ok = ok and ev.status() == "EntryOpen"
	# Регистрация → Registered; повтор — идемпотентно.
	ok = ok and bool(ev.register(now).get("ok", false))
	ok = ok and ev.status() == "Registered"
	ok = ok and bool((ev.register(now) as Dictionary).get("already", false))
	if not ok:
		print("  inst: status=", ev.status())
	p.free()
	return ok


func test_ticket_cap_and_regen() -> bool:
	var pair := _make("user://t25e_tickets.json")
	var p: ProfileService = pair[0]
	var ev: EventService = pair[1]
	ev.ensure_instance(p.now())
	var ok := true
	# Кап 6; таймер выключен на полном.
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 6
	ok = ok and ev.seconds_to_ticket() == 0
	# Реген: 0 → +1 каждые 2100 с, до капа, сверх не копится.
	p.event_state["tickets"] = {"count": 0, "nextAt": 1000}
	ev.catch_up(1000 + 2100 * 2 + 5)  # тики на 1000/3100/5200 → 3-й включён
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 3
	ev.catch_up(1000 + 2100 * 100)
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 6
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("nextAt", -1)) == 0
	# Резерв от полного запускает таймер (паттерн AB.3).
	var now := p.now()
	p.event_state["tickets"] = {"count": 6, "nextAt": 0}
	p.event_state["status"] = "Registered"
	var r: Dictionary = ev.reserve_attempt(0, now)
	ok = ok and bool(r.get("ok", false))
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 5
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("nextAt", -1)) == now + ProfileService.EVENT_TICKET_REGEN
	# Без билетов — отказ с временем ожидания.
	p.event_state["tickets"] = {"count": 0, "nextAt": p.now() + 100}
	p.event_state["pendingAttempt"] = ""
	var r2: Dictionary = ev.reserve_attempt(0, p.now())
	ok = ok and not bool(r2.get("ok", true)) and str(r2.get("reason", "")) == "tickets"
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 0
	if not ok:
		print("  tickets: ", p.event_state.get("tickets"))
	p.free()
	return ok


func test_reserve_confirm_cancel() -> bool:
	var pair := _make("user://t25e_attempt.json")
	var p: ProfileService = pair[0]
	var ev: EventService = pair[1]
	ev.ensure_instance(p.now())
	ev.register(p.now())
	var ok := true
	var now := p.now()
	# Резерв → pending (билет списан), не active.
	var r: Dictionary = ev.reserve_attempt(0, now)
	ok = ok and bool(r.get("ok", false))
	var attempt := str(r.get("attemptId", ""))
	ok = ok and attempt != ""
	ok = ok and str(p.event_state.get("pendingAttempt", "")) == attempt
	ok = ok and str(p.event_state.get("activeAttempt", "")) == ""
	# Идемпотентный повтор резерва — тот же attemptId, билет не дважды.
	var r2: Dictionary = ev.reserve_attempt(1, now)
	ok = ok and str(r2.get("attemptId", "")) == attempt and bool(r2.get("alreadyPending", false))
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 5
	# Отмена до управления — возврат билета.
	ok = ok and bool(ev.cancel_attempt(now).get("ok", false))
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 6
	ok = ok and str(p.event_state.get("pendingAttempt", "")) == ""
	# Новый резерв + confirm (появление управления) — билет остаётся списанным.
	var r3: Dictionary = ev.reserve_attempt(0, now + 10)
	ok = ok and bool(r3.get("ok", false))
	ok = ok and bool(ev.confirm_attempt(now + 15).get("ok", false))
	ok = ok and str(p.event_state.get("activeAttempt", "")) == str(r3.get("attemptId", ""))
	ok = ok and str(p.event_state.get("pendingAttempt", "")) == ""
	ok = ok and int((p.event_state["tickets"] as Dictionary).get("count", -1)) == 5
	# Нет pending → cancel/confirm отказывают.
	ok = ok and not bool(ev.cancel_attempt(now + 16).get("ok", true))
	if not ok:
		print("  attempt: pending=", p.event_state.get("pendingAttempt"), " active=", p.event_state.get("activeAttempt"))
	p.free()
	return ok


func test_node_completion_and_idempotency() -> bool:
	var pair := _make("user://t25e_nodes.json")
	var p: ProfileService = pair[0]
	var ev: EventService = pair[1]
	ev.ensure_instance(p.now())
	ev.register(p.now())
	var ok := true
	var cash0 := p.cash
	# Узел n1: цель место ≤3; ранг 4 → не выполнен (билет потрачен, наград нет).
	var r: Dictionary = ev.reserve_attempt(0, p.now())
	ev.confirm_attempt(p.now())
	var fin: Dictionary = ev.complete_node(4, p.now())
	ok = ok and bool(fin.get("ok", false)) and not bool(fin.get("completed", true))
	ok = ok and p.cash == cash0
	ok = ok and ev.status() == "InProgress"
	# Повторная попытка того же узла → ранг 2 → награды + звёзды 2.
	var r2: Dictionary = ev.reserve_attempt(0, p.now() + 1)
	ok = ok and bool(r2.get("ok", false))
	ev.confirm_attempt(p.now() + 1)
	var cash_before := p.cash
	var bp_before := int(p.blueprints.get(CarCatalog.DELTA_ID, 0))
	var fin2: Dictionary = ev.complete_node(2, p.now() + 2)
	ok = ok and bool(fin2.get("completed", false)) and int(fin2.get("stars", 0)) == 2
	ok = ok and p.cash == cash_before + 400
	ok = ok and int(p.blueprints.get(CarCatalog.DELTA_ID, 0)) == bp_before + 1
	# Идемпотентность R2.7: повторный apply того же attemptId — no-op.
	var ledger: Array = p.event_state.get("ledger", [])
	ok = ok and ledger.size() == 2  # failed + success
	var success_attempt := ""
	for e: Dictionary in ledger:
		if bool(e.get("ok", false)):
			success_attempt = str(e.get("attemptId", ""))
	p.event_state["activeAttempt"] = success_attempt
	p.event_state["activeNode"] = 0
	var cash_dup := p.cash
	var dup: Dictionary = ev.complete_node(1, p.now() + 5)
	ok = ok and bool(dup.get("alreadyApplied", false)) and p.cash == cash_dup
	# Узел уже выполнен → новый резерв по n1 запрещён.
	var r3: Dictionary = ev.reserve_attempt(0, p.now() + 3)
	ok = ok and not bool(r3.get("ok", true)) and str(r3.get("reason", "")) == "node_done"
	# Энергия события не трогала основную.
	ok = ok and p.energy == 12
	if not ok:
		print("  nodes: cash=", p.cash, " ledger=", ledger.size(), " status=", ev.status())
	p.free()
	return ok


func test_full_series_claim_and_archive_restart() -> bool:
	var pair := _make("user://t25e_full.json")
	var p: ProfileService = pair[0]
	var ev: EventService = pair[1]
	ev.ensure_instance(p.now())
	ev.register(p.now())
	var ok := true
	# Проходим все 3 узла (места в цели).
	for i: int in EventService.NODES.size():
		var target := int(EventService.NODES[i]["targetPlace"])
		var r: Dictionary = ev.reserve_attempt(i, p.now() + i * 10)
		ok = ok and bool(r.get("ok", false))
		ev.confirm_attempt(p.now() + i * 10 + 1)
		var fin: Dictionary = ev.complete_node(target, p.now() + i * 10 + 2)
		ok = ok and bool(fin.get("completed", false))
	ok = ok and ev.status() == "RewardReady"
	# Выдача машины (не покупка) + Archived.
	var claim: Dictionary = ev.claim_rewards(p.now())
	ok = ok and bool(claim.get("ok", false)) and bool(claim.get("car", false))
	ok = ok and p.owned_cars.has(CarCatalog.EVENT_CAR_ID)
	ok = ok and ev.status() == "Archived"
	# Повторный claim — отказ.
	ok = ok and not bool(ev.claim_rewards(p.now()).get("ok", true))
	# «Прошло» читает журнал наград.
	var rep: Dictionary = ev.claimed_report()
	ok = ok and bool(rep.get("claimed", false)) and str(rep.get("status", "")) == "Archived"
	# Повтор из архива — отдельная попытка: прогресс сброшен, выдача НЕ повторяется.
	ok = ok and bool(ev.restart_from_archive(p.now() + 100).get("ok", false))
	ok = ok and ev.status() == "EntryOpen"
	ok = ok and bool(ev.register(p.now() + 101).get("ok", false))
	for i: int in EventService.NODES.size():
		ok = ok and bool(ev.reserve_attempt(i, p.now() + 200 + i).get("ok", false))
		ev.confirm_attempt(p.now() + 200 + i)
		ok = ok and bool(ev.complete_node(1, p.now() + 200 + i).get("completed", false))
	ok = ok and ev.status() == "RewardReady"
	var cash_before := p.cash
	var claim2: Dictionary = ev.claim_rewards(p.now() + 300)
	ok = ok and bool(claim2.get("ok", false))
	ok = ok and not bool(claim2.get("car", true))  # не вторая выдача
	ok = ok and int(claim2.get("compensation", -1)) == CarCatalog.EVENT_COMPENSATION_CASH
	ok = ok and p.cash == cash_before + CarCatalog.EVENT_COMPENSATION_CASH
	ok = ok and p.owned_cars.has(CarCatalog.EVENT_CAR_ID)
	# Основная энергия события не касалась (12/12 на всём пути).
	ok = ok and p.energy == 12
	if not ok:
		print("  full: status=", ev.status(), " owned=", p.owned_cars, " cash=", p.cash)
	p.free()
	return ok


func test_expiry_and_tail_window() -> bool:
	var pair := _make("user://t25e_expiry.json")
	var p: ProfileService = pair[0]
	var ev: EventService = pair[1]
	ev.ensure_instance(p.now())
	ev.register(p.now())
	var ok := true
	# Часы уехали за closesAtUtc → Expired, новые попытки закрыты.
	var closes := int((p.event_state["instance"] as Dictionary).get("closesAtUtc", 0))
	ev.catch_up(closes + 10)
	ok = ok and ev.status() == "Expired"
	var r: Dictionary = ev.reserve_attempt(0, closes + 11)
	ok = ok and not bool(r.get("ok", true)) and str(r.get("reason", "")) == "state"
	# Завершённые до закрытия узлы сохраняются (награды уже в кошельке).
	p.event_state["progress"] = {"n1": {"rank": 1, "stars": 3, "ts": 1}}
	# Архивация из Expired — явная, без выдачи машины (узлы не все).
	ok = ok and bool(ev.archive(closes + 12).get("ok", false))
	ok = ok and ev.status() == "Archived"
	# Tail window: подтверждённый старт до закрытия, финиш в +5 мин — валиден;
	# позже +5 мин — отказ expired_tail.
	p.event_state = p._default_event_state()
	ev.ensure_instance(p.now())
	ev.register(p.now())
	var closes2 := int((p.event_state["instance"] as Dictionary).get("closesAtUtc", 0))
	# Резерв «до закрытия»: подставим pending вручную как зарезервированный до closes.
	p.event_state["status"] = "InProgress"
	p.event_state["pendingAttempt"] = "evt-tail"
	p.event_state["pendingNode"] = 0
	ev.confirm_attempt(closes2 - 10)
	var in_tail: Dictionary = ev.complete_node(1, closes2 + 299)
	ok = ok and bool(in_tail.get("ok", false)) and bool(in_tail.get("completed", false))
	# Второй узел: finishe за пределом хвоста → expired_tail.
	p.event_state["status"] = "InProgress"
	p.event_state["pendingAttempt"] = "evt-tail2"
	p.event_state["pendingNode"] = 1
	ev.confirm_attempt(closes2 + 400)
	var too_late: Dictionary = ev.complete_node(1, closes2 + 401)
	ok = ok and not bool(too_late.get("ok", true)) and str(too_late.get("reason", "")) == "expired_tail"
	if not ok:
		print("  expiry: status=", ev.status(), " tail=", in_tail, " late=", too_late)
	p.free()
	return ok
