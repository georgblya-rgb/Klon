class_name EventService
## Спецсобытие этапа 2.5 (контракт Y.5, архипелаг Z.0 «короткая серия»).
## Всё состояние — в ProfileService.event_state (один атомарный сейв, save-systems).
## Локальные часы: только catch_up по сохранённым меткам, без клэмпа назад —
## перестановка часов не даёт билетов сверх капа (Y.5).
##
## Цепочка состояний: Announced → EntryOpen → Registered → InProgress →
## RewardReady/Expired → Archived. Билеты: cap 6, +1/35 мин; AttemptId
## резервирует билет на commit к управляемому старту (confirm отсчёта),
## не при просмотре карточки; возврат до появления управления.

const EVENT_ID := "Z.EVT.SERIES.001"
const CONFIG_VERSION := 1
const FAMILY := "short_series"
const DURATION_S := 7 * 24 * 3600
const RECOVERY_POLICY := "local_journal"
## Обязательные узлы (Y.5: завершение всех даёт машину; звёзды — бонус).
## Архипелаг Z.0: результат — упорядоченные абсолютные финиши (место ≤ target).
const NODES: Array[Dictionary] = [
	{"id": "n1", "title": "Разогрев", "targetPlace": 3, "cash": 400, "blueprints": 1},
	{"id": "n2", "title": "Давление", "targetPlace": 2, "cash": 600, "blueprints": 1},
	{"id": "n3", "title": "Финишный рывок", "targetPlace": 1, "cash": 1000, "blueprints": 2},
]

var prof: ProfileService


func _init(p_profile: ProfileService) -> void:
	prof = p_profile


func _state() -> Dictionary:
	return prof.event_state


func _tickets() -> Dictionary:
	var t: Variant = _state().get("tickets", null)
	if t is Dictionary:
		return t
	return {"count": ProfileService.EVENT_TICKET_CAP, "nextAt": 0}


func _set_tickets(count: int, next_at: int) -> void:
	_state()["tickets"] = {"count": count, "nextAt": next_at}


func now() -> int:
	return prof.now()


# --- Время и билеты ---------------------------------------------------------

## Догон по сохранённым меткам (как AB.3): билеты + статусы по часам.
func catch_up(now_unix: int) -> void:
	var st := _state()
	# Билеты.
	var tk := _tickets()
	var count := int(tk.get("count", ProfileService.EVENT_TICKET_CAP))
	var next_at := int(tk.get("nextAt", 0))
	if count >= ProfileService.EVENT_TICKET_CAP:
		next_at = 0
	elif next_at > 0:
		while count < ProfileService.EVENT_TICKET_CAP and now_unix >= next_at:
			count += 1
			next_at += ProfileService.EVENT_TICKET_REGEN
		if count >= ProfileService.EVENT_TICKET_CAP:
			next_at = 0
	_set_tickets(count, next_at)
	# Статусы по времени ( Announced → EntryOpen; закрытие → Expired).
	var inst: Variant = st.get("instance", null)
	if inst is Dictionary and not (inst as Dictionary).is_empty():
		var ii := inst as Dictionary
		var status := str(st.get("status", "none"))
		if status == "Announced" and now_unix >= int(ii.get("opensAtUtc", 0)):
			st["status"] = "EntryOpen"
		if status in ["Registered", "InProgress", "RewardReady"] and now_unix >= int(ii.get("closesAtUtc", 0)):
			st["status"] = "Expired"


func seconds_to_ticket(now_unix: int = -1) -> int:
	var nt: int = now() if now_unix < 0 else now_unix
	catch_up(nt)
	var tk := _tickets()
	if int(tk.get("count", 0)) >= ProfileService.EVENT_TICKET_CAP or int(tk.get("nextAt", 0)) <= 0:
		return 0
	return maxi(int(tk.get("nextAt", 0)) - nt, 0)


# --- Инстанс (Y.5 instanceId-поля) ------------------------------------------

## Ленивое создание инстанса при первом открытии карточки.
func ensure_instance(now_unix: int) -> Dictionary:
	var st := _state()
	var inst: Variant = st.get("instance", null)
	if inst is Dictionary and not (inst as Dictionary).is_empty():
		# Ротация (spec-006 M2): окно следующего события вытесняет старое в архив,
		# если игрок не закрепил серию повтором из архива (event_pinned).
		var cur_id := SpecialEvents.current_id(now_unix)
		if str((inst as Dictionary).get("eventId", "")) != cur_id and str(prof.event_pinned) == "":
			_rotate_to(now_unix, cur_id)
			st = _state()
			inst = st.get("instance", null)
		st["loanerId"] = SpecialEvents.loaner_id(str((inst as Dictionary).get("eventId", "")))
		catch_up(now_unix)
		return st.get("instance", {}) as Dictionary
	var ev := SpecialEvents.current(now_unix)
	var closes := SpecialEvents.window_end_unix(now_unix)
	var pin := str(prof.event_pinned)
	if pin != "" and not SpecialEvents.by_id(pin).is_empty():
		# Закреплённая серия (повтор из архива): своё окно — не ротационное.
		ev = SpecialEvents.by_id(pin)
		closes = now_unix + DURATION_S
	var created := {
		"eventId": str(ev["id"]),
		"configVersion": CONFIG_VERSION,
		"selectedFamily": str(ev.get("family", FAMILY)),
		"startedAtUtc": now_unix,
		"opensAtUtc": now_unix,
		"closesAtUtc": closes,
		"contentHash": "local-%d-%d" % [CONFIG_VERSION, NODES.hash()],
		"recoveryPolicy": RECOVERY_POLICY,
	}
	st["instance"] = created
	st["status"] = "EntryOpen"
	st["loanerId"] = SpecialEvents.loaner_id(str(ev["id"]))
	prof.save_now()
	prof.profile_changed.emit()
	return created


## Текущий id ротации для момента now_unix.
static func current_event_id(now_unix: int) -> String:
	return SpecialEvents.current_id(now_unix)


## Вытеснение окна: старая серия уходит в архив, создаётся окно cur_id.
func _rotate_to(now_unix: int, cur_id: String) -> void:
	var st := _state()
	if str(st.get("status", "none")) != "none":
		var snap: Dictionary = st.duplicate(true)
		snap["archivedAtUtc"] = now_unix
		prof.event_archive.append(snap)
		while prof.event_archive.size() > 24:
			prof.event_archive.pop_front()
	prof.event_state = prof._default_event_state()
	var ev := SpecialEvents.by_id(cur_id)
	var created := {
		"eventId": cur_id,
		"configVersion": CONFIG_VERSION,
		"selectedFamily": str(ev.get("family", FAMILY)),
		"startedAtUtc": now_unix,
		"opensAtUtc": now_unix,
		"closesAtUtc": SpecialEvents.window_end_unix(now_unix),
		"contentHash": "local-%d-%d" % [CONFIG_VERSION, NODES.hash()],
		"recoveryPolicy": RECOVERY_POLICY,
	}
	prof.event_state["instance"] = created
	prof.event_state["status"] = "EntryOpen"
	prof.event_state["loanerId"] = SpecialEvents.loaner_id(cur_id)
	prof.save_now()
	prof.profile_changed.emit()


## Повтор из архива (Y.5): отдельная попытка, пин защищает от ротации.
func activate_from_archive(event_id: String, now_unix: int) -> Dictionary:
	var st := _state()
	var s := str(st.get("status", "none"))
	if s == "InProgress" or s == "Registered" or str(st.get("pendingAttempt", "")) != "":
		return {"ok": false, "reason": "busy", "state": s}
	# Текущую незапущенную/завершённую серию — в архив (не теряем прогресс).
	if s != "none":
		var snap: Dictionary = st.duplicate(true)
		snap["archivedAtUtc"] = now_unix
		prof.event_archive.append(snap)
	var idx := -1
	for i: int in prof.event_archive.size():
		var a: Dictionary = prof.event_archive[i]
		var ai: Variant = a.get("instance", null)
		if ai is Dictionary and str((ai as Dictionary).get("eventId", "")) == event_id:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "reason": "notfound"}
	var chosen: Dictionary = (prof.event_archive[idx] as Dictionary).duplicate(true)
	prof.event_archive.remove_at(idx)
	# Хвост попытки — возврат билета (как в apply_state, Y.5).
	if str(chosen.get("pendingAttempt", "")) != "":
		var tk: Variant = chosen.get("tickets", null)
		var tickets: Dictionary = {"count": ProfileService.EVENT_TICKET_CAP, "nextAt": 0}
		if tk is Dictionary:
			tickets = (tk as Dictionary).duplicate()
		tickets["count"] = mini(int(tickets.get("count", ProfileService.EVENT_TICKET_CAP)) + 1, ProfileService.EVENT_TICKET_CAP)
		chosen["tickets"] = tickets
		chosen["pendingAttempt"] = ""
		chosen["pendingNode"] = -1
	prof.event_state = chosen
	prof.event_pinned = event_id
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true}


## Определение награды текущего инстанса (Z.SE: car/cash/part/vinyl).
func _event_def() -> Dictionary:
	var inst: Variant = _state().get("instance", null)
	var eid := ""
	if inst is Dictionary:
		eid = str((inst as Dictionary).get("eventId", ""))
	var ev := SpecialEvents.by_id(eid)
	if ev.is_empty():
		# Легаси-инстанс до ротации: прежняя награда (ka_ebb).
		ev = {"id": eid, "rewardKind": "car", "rewardCarId": CarCatalog.EVENT_CAR_ID, "rewardValue": 0}
	return ev


func status() -> String:
	catch_up(now())
	return str(_state().get("status", "none"))


# --- Регистрация и попытки --------------------------------------------------

func register(now_unix: int) -> Dictionary:
	catch_up(now_unix)
	var st := _state()
	var s := str(st.get("status", "none"))
	if s == "Registered" or s == "InProgress":
		return {"ok": true, "already": true}
	if s != "EntryOpen":
		return {"ok": false, "reason": "state", "state": s}
	st["status"] = "Registered"
	_append_journal("registered", now_unix, {})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true}


## Commit к управляемому старту: резерв билета (Y.5), не при просмотре карточки.
func reserve_attempt(node_idx: int, now_unix: int) -> Dictionary:
	catch_up(now_unix)
	var st := _state()
	# Идемпотентность: уже зарезервировано — тот же attemptId.
	var pending := str(st.get("pendingAttempt", ""))
	if pending != "":
		return {"ok": true, "attemptId": pending, "alreadyPending": true}
	var s := str(st.get("status", "none"))
	if s not in ["Registered", "InProgress"]:
		return {"ok": false, "reason": "state", "state": s}
	if node_idx < 0 or node_idx >= NODES.size():
		return {"ok": false, "reason": "node"}
	var node_id := str(NODES[node_idx]["id"])
	var progress: Variant = st.get("progress", null)
	if progress is Dictionary and (progress as Dictionary).has(node_id):
		return {"ok": false, "reason": "node_done"}
	var tk := _tickets()
	var count := int(tk.get("count", 0))
	if count <= 0:
		return {"ok": false, "reason": "tickets", "nextIn": seconds_to_ticket(now_unix)}
	# Расход: таймер регена стартует от полного (паттерн AB.3).
	var was_full: bool = count >= ProfileService.EVENT_TICKET_CAP and int(tk.get("nextAt", 0)) == 0
	var next_at := int(tk.get("nextAt", 0))
	if was_full:
		next_at = now_unix + ProfileService.EVENT_TICKET_REGEN
	count -= 1
	_set_tickets(count, next_at)
	var attempt := "evt-%s-%d-%d" % [node_id, node_idx, now_unix]
	st["pendingAttempt"] = attempt
	st["pendingNode"] = node_idx
	if s == "Registered":
		st["status"] = "InProgress"
	_append_journal("attempt_reserved", now_unix, {"attemptId": attempt, "node": node_id})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true, "attemptId": attempt}


## Появление управления (конец отсчёта): билет остаётся списанным.
func confirm_attempt(now_unix: int) -> Dictionary:
	var st := _state()
	var pending := str(st.get("pendingAttempt", ""))
	if pending == "":
		return {"ok": false, "reason": "none"}
	st["pendingAttempt"] = ""
	st["activeAttempt"] = pending
	st["activeNode"] = int(st.get("pendingNode", -1))
	st["pendingNode"] = -1
	_append_journal("attempt_confirmed", now_unix, {"attemptId": pending})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true, "attemptId": pending}


## Отмена до появления управления — возврат билета (в т.ч. см. profile.apply_state).
func cancel_attempt(now_unix: int) -> Dictionary:
	var st := _state()
	if str(st.get("pendingAttempt", "")) == "":
		return {"ok": false, "reason": "none"}
	var tk := _tickets()
	_set_tickets(mini(int(tk.get("count", 0)) + 1, ProfileService.EVENT_TICKET_CAP), int(tk.get("nextAt", 0)))
	st["pendingAttempt"] = ""
	st["pendingNode"] = -1
	_append_journal("attempt_cancelled", now_unix, {})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true}


# --- Узлы и награды ---------------------------------------------------------

## Звёзды бонуса (Y.5): 1-е — 3, внутри цели — 2, финиш — 1.
func stars_for(rank: int, target_place: int) -> int:
	if rank <= 1:
		return 3
	if rank <= target_place:
		return 2
	return 1


## Финиш узла: атомарно по attemptId (ledger идемпотентен, повтор — no-op).
func complete_node(rank: int, now_unix: int) -> Dictionary:
	var st := _state()
	var attempt := str(st.get("activeAttempt", ""))
	if attempt == "":
		return {"ok": false, "reason": "no_attempt"}
	var node_idx := int(st.get("activeNode", -1))
	if node_idx < 0 or node_idx >= NODES.size():
		return {"ok": false, "reason": "node"}
	# Tail window Y.5: старт зарезервирован до closesAtUtc, финиш — в +5 мин.
	var inst: Variant = st.get("instance", null)
	if inst is Dictionary and now_unix > int((inst as Dictionary).get("closesAtUtc", 0)) + 300:
		return {"ok": false, "reason": "expired_tail"}
	# Идемпотентность: этот attemptId уже применён.
	var ledger: Variant = st.get("ledger", null)
	if ledger is Array:
		for e: Variant in (ledger as Array):
			if e is Dictionary and str((e as Dictionary).get("attemptId", "")) == attempt:
				st["activeAttempt"] = ""
				st["activeNode"] = -1
				return {"ok": true, "alreadyApplied": true}
	var node := NODES[node_idx]
	var node_id := str(node["id"])
	var target := int(node["targetPlace"])
	st["activeAttempt"] = ""
	st["activeNode"] = -1
	var success: bool = rank <= target
	if ledger == null:
		ledger = []
		(st as Dictionary)["ledger"] = ledger
	(ledger as Array).append({
		"attemptId": attempt, "nodeId": node_id, "ok": success,
		"rank": rank, "ts": now_unix,
	})
	if not success:
		# Абсолютный финиш не достигнут: билет потрачен, узел можно повторить.
		_append_journal("node_failed", now_unix, {"attemptId": attempt, "node": node_id, "rank": rank})
		prof.save_now()
		prof.profile_changed.emit()
		return {"ok": true, "completed": false, "reason": "objective", "rank": rank}
	var stars := stars_for(rank, target)
	var progress: Variant = st.get("progress", null)
	if not (progress is Dictionary):
		progress = {}
		st["progress"] = progress
	(progress as Dictionary)[node_id] = {"rank": rank, "stars": stars, "ts": now_unix}
	# Награды узла (один atomic-применение; основная награда гонки НЕ выдаётся).
	prof.cash += int(node["cash"])
	prof.blueprints[CarCatalog.DELTA_ID] = int(prof.blueprints.get(CarCatalog.DELTA_ID, 0)) + int(node["blueprints"])
	_append_journal("node_completed", now_unix, {"attemptId": attempt, "node": node_id, "stars": stars})
	# Все обязательные узлы выполнены → RewardReady (машина ждёт выдачи).
	if _all_nodes_done():
		st["status"] = "RewardReady"
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true, "completed": true, "stars": stars, "cash": int(node["cash"]), "blueprints": int(node["blueprints"])}


func _all_nodes_done() -> bool:
	var progress: Variant = _state().get("progress", null)
	if not (progress is Dictionary):
		return false
	for n: Dictionary in NODES:
		if not (progress as Dictionary).has(str(n["id"])):
			return false
	return true


## Выдача машины за обязательные узлы (Y.5) или фиксированная компенсация,
## если машина ужеOwned; повтор из архива — отдельная попытка, не вторая выдача.
func claim_rewards(now_unix: int) -> Dictionary:
	catch_up(now_unix)
	var st := _state()
	if bool(st.get("claimed", false)):
		return {"ok": false, "reason": "claimed"}
	var s := str(st.get("status", "none"))
	if s != "RewardReady" and not (s == "Expired" and _all_nodes_done()):
		return {"ok": false, "reason": "state", "state": s}
	var ev := _event_def()
	var kind := str(ev.get("rewardKind", "car"))
	var compensation := 0
	var car_granted := false
	if kind == "car":
		var reward_car := str(ev.get("rewardCarId", CarCatalog.EVENT_CAR_ID))
		if prof.owned_cars.has(reward_car):
			compensation = CarCatalog.EVENT_COMPENSATION_CASH
			prof.cash += compensation
		else:
			prof.owned_cars.append(reward_car)
			car_granted = true
	else:
		# cash/part/vinyl: фиксированная награда (part/vinyl — cash-фолбэк до M6).
		compensation = int(ev.get("rewardValue", 0))
		prof.cash += compensation
	st["claimed"] = true
	st["status"] = "Archived"
	prof.event_pinned = ""
	_append_journal("claimed", now_unix, {"compensation": compensation})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true, "car": car_granted, "compensation": compensation}


## Повторный старт из архива — отдельная попытка (Y.5), не вторая выдача.
func restart_from_archive(now_unix: int) -> Dictionary:
	catch_up(now_unix)
	var st := _state()
	if str(st.get("status", "none")) != "Archived":
		return {"ok": false, "reason": "state", "state": str(st.get("status", "none"))}
	st["progress"] = {}
	st["claimed"] = false
	st["status"] = "EntryOpen"
	var inst: Variant = st.get("instance", null)
	if inst is Dictionary:
		# Новое окно: closesAtUtc переносится, журнал прошлой попытки сохраняется.
		(inst as Dictionary)["startedAtUtc"] = now_unix
		(inst as Dictionary)["closesAtUtc"] = now_unix + DURATION_S
	_append_journal("restarted", now_unix, {})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true}


## Явная архивация из Expired/RewardReady (без машины, если узлы не все).
func archive(now_unix: int) -> Dictionary:
	var st := _state()
	var s := str(st.get("status", "none"))
	if s not in ["Expired", "RewardReady"]:
		return {"ok": false, "reason": "state", "state": s}
	st["status"] = "Archived"
	prof.event_pinned = ""
	_append_journal("archived", now_unix, {})
	prof.save_now()
	prof.profile_changed.emit()
	return {"ok": true}


func _append_journal(kind: String, now_unix: int, extra: Dictionary) -> void:
	var st := _state()
	var j: Variant = st.get("journal", null)
	if not (j is Array):
		j = []
		st["journal"] = j
	var entry := {"kind": kind, "ts": now_unix}
	for k: Variant in extra:
		entry[str(k)] = extra[k]
	(j as Array).append(entry)


## Отчёт «прошло» для карточки: читает журнал наград (Y.5).
func claimed_report() -> Dictionary:
	var st := _state()
	return {
		"status": str(st.get("status", "none")),
		"claimed": bool(st.get("claimed", false)),
		"progress": st.get("progress", {}).duplicate(true) if st.get("progress", null) is Dictionary else {},
		"journalSize": (st.get("journal", []) as Array).size() if st.get("journal", null) is Array else 0,
	}
