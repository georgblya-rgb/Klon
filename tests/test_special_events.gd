extends SceneTree
## Тест спецсобытий (spec-006 M2 / AC-2):32 события Z.SE, ротация по дате,
## миграция без потери прогресса, архив → повтор отдельной попыткой (Y.5).
const F := "user://t_se.json"


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _cleanup() -> void:
	paused = false
	for f: String in [F, F + ".bak", F + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))


func _make(pinned: String) -> ProfileService:
	_cleanup()
	var p := ProfileService.new()
	p.name = "Profile"
	root.add_child(p)
	p.load_now()
	p.event_pinned = pinned
	return p


func _full_state(p: ProfileService) -> Dictionary:
	var st: Dictionary = p._default_event_state()
	st["instance"] = {
		"eventId": "Z.EVT.SERIES.001", "configVersion": 1,
		"selectedFamily": "short_series", "startedAtUtc": 0,
		"opensAtUtc": 0, "closesAtUtc": int(Time.get_unix_time_from_system()) + 999999,
		"contentHash": "x", "recoveryPolicy": "local_journal",
	}
	st["status"] = "EntryOpen"
	st["progress"] = {"n1": {"place": 3, "cash": 400}}
	return st


func _test_data() -> bool:
	var ok := true
	ok = ok and _check(SpecialEvents.count() == 32, "32 события")
	var ids := {}
	var all: Array = CarCatalog.all_ids()
	for e: Dictionary in SpecialEvents.EVENTS:
		var eid := str(e["id"])
		if ids.has(eid):
			ok = false
		ids[eid] = true
		ok = ok and str(e["title"]) != "" and str(e["family"]) != ""
		var days := int(e["days"])
		ok = ok and days >= 1 and days <= 7
		var kind := str(e["rewardKind"])
		ok = ok and ["car", "cash", "part", "vinyl"].has(kind)
		if kind == "car":
			ok = ok and all.has(str(e["rewardCarId"]))
		else:
			ok = ok and int(e["rewardValue"]) > 0
		var rental := str(e["rental"])
		if rental != "":
			ok = ok and all.has(rental)  # аренда — машина каталога
		else:
			ok = ok and str(e["rentalMode"]).begins_with("homologation_")
	return _check(ok, "данные32 (id/дни/награды/аренда в каталоге)")


func _test_rotation() -> bool:
	var ok := true
	var now := int(Time.get_unix_time_from_system())
	# Детерминизм: одинаковый момент → одинаковый индекс.
	ok = ok and SpecialEvents.index_at(now) == SpecialEvents.index_at(now)
	# Полный цикл: каждый день попадает в окно; счётчик дня == days из данных.
	var counts := {}
	var order_ok := true
	var prev := -1
	var wrap_ok := true
	var d := 0
	var cycle := SpecialEvents.total_days()
	ok = ok and cycle == 192  # 24 события×7 +3×5 + weekend (2+2+1+2+2)
	while d < cycle:
		var ts := SpecialEvents.ANCHOR_UNIX + d * SpecialEvents.DAY_S
		var i := SpecialEvents.index_at(ts)
		counts[i] = int(counts.get(i, 0)) + 1
		if prev >= 0:
			if i == prev or i == prev + 1:
				pass
			elif prev == SpecialEvents.count() - 1 and i == 0:
				wrap_ok = wrap_ok and true
			else:
				order_ok = false
		prev = i
		d += 1
	ok = ok and order_ok and wrap_ok
	ok = ok and counts.size() == 32
	for i: int in SpecialEvents.count():
		ok = ok and int(counts.get(i, -1)) == int(SpecialEvents.at(i)["days"])
	# Окно закрывается не раньше «сейчас» и в пределах7 суток.
	var idx := SpecialEvents.index_at(now)
	var end := SpecialEvents.window_end_unix(now)
	ok = ok and end > now and end - now <= 7 * SpecialEvents.DAY_S
	if idx != SpecialEvents.count() - 1:
		ok = ok and SpecialEvents.index_at(end) != idx
	# Текущее окно согласовано.
	ok = ok and str(SpecialEvents.current(now)["id"]) == SpecialEvents.current_id(now)
	return _check(ok, "ротация: порядок окна, счётчики дней, конец окна")


func test_migration_and_archive() -> bool:
	var ok := true
	var now := int(Time.get_unix_time_from_system())
	# --- Миграция: легаси-инстанс уходит в архив с прогрессом, окно текущее ---
	var p := _make("")
	var ev := load("res://scripts/event_service.gd").new(p) as EventService
	p.event_state = _full_state(p)
	var inst: Dictionary = ev.ensure_instance(now)
	var cur := SpecialEvents.current_id(now)
	ok = ok and _check(str(inst.get("eventId", "")) == cur, "текущее окно ротации")
	ok = ok and _check(p.event_archive.size() == 1, "легаси-серия в архиве")
	if p.event_archive.size() == 1:
		var arch: Dictionary = p.event_archive[0]
		var arch_inst: Variant = arch.get("instance", null)
		var arch_eid := ""
		if arch_inst is Dictionary:
			arch_eid = str((arch_inst as Dictionary).get("eventId", ""))
		ok = ok and _check(arch_eid == "Z.EVT.SERIES.001", "id легаси сохранён")
		ok = ok and _check((arch.get("progress", {}) as Dictionary).has("n1"), "прогресс пережил миграцию")
	ok = ok and _check(str(p.event_state.get("loanerId", "")) == SpecialEvents.loaner_id(cur), "аренда текущего окна")
	p.free()

	# --- Архив → повтор: пин держит серию от ротации, клейм снимает пин ---
	p = _make("")
	ev = load("res://scripts/event_service.gd").new(p) as EventService
	var snap: Dictionary = p._default_event_state()
	snap["instance"] = {
		"eventId": "special_05", "configVersion": EventService.CONFIG_VERSION,
		"selectedFamily": str(SpecialEvents.by_id("special_05")["family"]),
		"startedAtUtc": 0, "opensAtUtc": 0,
		"closesAtUtc": now + EventService.DURATION_S,
		"contentHash": "x", "recoveryPolicy": EventService.RECOVERY_POLICY,
	}
	snap["status"] = "EntryOpen"
	p.event_archive.append(snap)
	var act: Dictionary = ev.activate_from_archive("special_05", now)
	ok = ok and _check(bool(act.get("ok", false)), "активация из архива")
	ok = ok and _check(str(p.event_pinned) == "special_05", "пин повтора")
	ok = ok and _check(str((p.event_state.get("instance", {}) as Dictionary).get("eventId", "")) == "special_05", "серия активна")
	# ensure НЕ вытесняет закреплённую серию (ротация пропущена).
	var inst2: Dictionary = ev.ensure_instance(now + 60)
	ok = ok and _check(str(inst2.get("eventId", "")) == "special_05", "пин защищает от ротации")
	# Прогон узлов → клейм: выдача ra_crease (награда special_05), пин снят.
	ok = ok and _check(bool(ev.register(now + 61).get("ok", false)), "регистрация повтора")
	for i: int in EventService.NODES.size():
		var r: Dictionary = ev.reserve_attempt(i, now + 70 + i)
		ok = ok and _check(bool(r.get("ok", false)), "резерв %d" % i)
		ev.confirm_attempt(now + 71 + i)
		var fin: Dictionary = ev.complete_node(int(EventService.NODES[i]["targetPlace"]), now + 72 + i)
		ok = ok and _check(bool(fin.get("completed", false)), "узел %d" % i)
	ok = ok and _check(ev.status() == "RewardReady", "RewardReady повтора")
	var claim: Dictionary = ev.claim_rewards(now + 80)
	ok = ok and _check(bool(claim.get("car", false)), "выдача машины повтора")
	ok = ok and _check(p.owned_cars.has("ra_crease"), "ra_crease в гараже")
	ok = ok and _check(str(p.event_pinned) == "", "клейм снял пин")
	# После снятия пина ensure возвращается в ротацию текущего окна.
	var inst3: Dictionary = ev.ensure_instance(now + 81)
	ok = ok and _check(str(inst3.get("eventId", "")) == SpecialEvents.current_id(now + 81), "возврат в ротацию")
	p.free()
	_cleanup()
	return ok


func test_garage_card() -> bool:
	# Кадр-пауза: autoload Profile должен быть зарегистрирован до load(garage.tscn),
	# иначе компиляция garage.gd падает на идентификаторе Profile (--script mode).
	await _frames(2)
	var p := _make("")
	var g: Node = load("res://scenes/garage/garage.tscn").instantiate()
	root.add_child(g)
	await _frames(3)
	g.refresh()
	await _frames(3)
	var info: Label = g.get_node_or_null("CarScroll/Root/EventInfo") as Label
	var now := int(Time.get_unix_time_from_system())
	var title := str(SpecialEvents.current(now)["title"])
	var ok := info != null and info.text.contains(title)
	# Карточка несёт аренду/награду текущего окна.
	if info != null:
		ok = ok and info.text.contains("награда:")
	else:
		print("  EventInfo не найден; children=",
			g.find_children("*", "", true, false).map(func(c: Node) -> String: return str(c.name)))
	_cleanup()
	return _check(ok, "карточка гаража показывает «%s»" % title)


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _init() -> void:
	var all_ok := true
	for f: String in [F, F + ".bak", F + ".tmp"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("=== spec-006 M2: спецсобытия ===")
	all_ok = _test_data() and all_ok
	all_ok = _test_rotation() and all_ok
	all_ok = test_migration_and_archive() and all_ok
	var g_ok: bool = await test_garage_card()
	all_ok = g_ok and all_ok
	_cleanup()
	print("ALL: ", "OK" if all_ok else "FAIL")
	quit(0 if all_ok else 1)
