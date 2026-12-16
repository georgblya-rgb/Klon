extends SceneTree
## Тесты профиля/экономики этапа 2: таблица таймера энергии AB.3,
## идемпотентность резерва старта, атомарная покупка AA.4, сохранение
## (save-systems: version/атомарная запись/.bak), NotConfigured рекламы AA.5.
## Запуск: godot --headless --path . --script res://tests/test_profile.gd

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	for t: String in [
		"test_fresh_profile",
		"test_energy_timer_table",
		"test_spend_from_full_restarts_timer",
		"test_reserve_idempotent_and_refund_on_load",
		"test_atomic_purchase",
		"test_grant_rewards",
		"test_save_roundtrip_and_backup",
		"test_ads_not_configured",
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


func _make_profile(path: String) -> ProfileService:
	var p := load("res://scripts/profile.gd").new() as ProfileService
	p.save_path = path
	p.delete_save_files()
	root.add_child(p)
	p.load_now()  # явно: _ready отложен до первого кадра в SceneTree --script
	return p


func test_fresh_profile() -> bool:
	var p := _make_profile("user://t_profile_fresh.json")
	# Стартовый подарок AA.4: владеет S.001, выбор валиден.
	var ok: bool = p.energy == 12 and p.next_regen_at == 0 and p.cash == 0 \
		and p.owned_cars == [CarCatalog.STARTER_ID] and p.selected_car_id == CarCatalog.STARTER_ID
	if not ok:
		print("  fresh: energy=%d next=%d cash=%d" % [p.energy, p.next_regen_at, p.cash])
	p.free()
	return ok


func test_energy_timer_table() -> bool:
	var p := _make_profile("user://t_profile_timer.json")
	var ok := true
	# 7:59 → 0 новых; 8:00 → +1 (после расхода с полного)
	p.energy = 12
	p.next_regen_at = 0
	var res: Dictionary = p.begin_race_start("timer-1")
	ok = ok and bool(res.get("ok", false))
	ok = ok and p.energy == 10
	var t: int = p.next_regen_at
	ok = ok and t > 0
	p.catch_up_regen(t - 1)
	ok = ok and p.energy == 10
	p.catch_up_regen(t)
	ok = ok and p.energy == 11
	# 24:00 с нуля → 3; 95:59 → 11; 96:00 → 12 (таймер выключен)
	p.energy = 0
	p.next_regen_at = 1000 + ProfileService.REGEN_EVERY_SECONDS
	p.catch_up_regen(1000 + 24 * 60)
	ok = ok and p.energy == 3
	p.energy = 0
	p.next_regen_at = 1000 + ProfileService.REGEN_EVERY_SECONDS
	p.catch_up_regen(1000 + 95 * 60 + 59)
	ok = ok and p.energy == 11
	p.energy = 0
	p.next_regen_at = 1000 + ProfileService.REGEN_EVERY_SECONDS
	p.catch_up_regen(1000 + 96 * 60)
	ok = ok and p.energy == 12 and p.next_regen_at == 0
	# 11 + 2 тика → 12 и таймер выключен; время сверх полного не копится
	p.energy = 11
	p.next_regen_at = 1000 + ProfileService.REGEN_EVERY_SECONDS
	p.catch_up_regen(1000 + 96 * 60 + 600)
	ok = ok and p.energy == 12 and p.next_regen_at == 0
	p.catch_up_regen(1000 + 999999)
	ok = ok and p.energy == 12
	if not ok:
		print("  timer table failed: energy=", p.energy, " next=", p.next_regen_at)
	p.free()
	return ok


func test_spend_from_full_restarts_timer() -> bool:
	var p := _make_profile("user://t_profile_restart.json")
	var ok := true
	p.energy = 12
	p.next_regen_at = 0
	var t0: int = p.now()
	var res: Dictionary = p.begin_race_start("restart-1")
	ok = ok and bool(res.get("ok", false))
	# Старт с полного запускает отсчёт заново с момента расхода.
	ok = ok and (
		p.next_regen_at == t0 + ProfileService.REGEN_EVERY_SECONDS
		or p.next_regen_at == t0 + 1 + ProfileService.REGEN_EVERY_SECONDS
	)
	# Дополнительный расход при живом таймере не сбрасывает его.
	var saved_next: int = p.next_regen_at
	var res2: Dictionary = p.begin_race_start("restart-2")
	ok = ok and bool(res2.get("alreadyPending", false))
	ok = ok and p.next_regen_at == saved_next
	# Подтверждение + повторный расход: таймер не сбрасывается (не был полон).
	p.confirm_race_start()
	var res3: Dictionary = p.begin_race_start("restart-3")
	ok = ok and bool(res3.get("ok", false))
	ok = ok and p.next_regen_at == saved_next
	if not ok:
		print("  restart-timer failed: next=", p.next_regen_at, " saved=", saved_next)
	p.free()
	return ok


func test_reserve_idempotent_and_refund_on_load() -> bool:
	var path := "user://t_profile_refund.json"
	var p := _make_profile(path)
	var ok := true
	p.energy = 12
	p.next_regen_at = 0
	var res: Dictionary = p.begin_race_start("refund-1")
	ok = ok and bool(res.get("ok", false)) and p.energy == 10
	# «Крэш» до confirm: загрузка того же файла возвращает резерв (AB.3).
	# _ready в SceneTree-скрипте отложен до первого кадра — грузим явно.
	var p2 := load("res://scripts/profile.gd").new() as ProfileService
	p2.save_path = path
	root.add_child(p2)
	p2.load_now()
	ok = ok and p2.energy == 12 and p2._pending_start_id == ""
	# Выход до старта возвращает зарезервированное: cancel.
	p2.begin_race_start("refund-2")
	ok = ok and p2.energy == 10
	ok = ok and p2.cancel_race_start() and p2.energy == 12
	if not ok:
		print("  refund failed: p2.energy=", p2.energy)
	p.free()
	p2.free()
	return ok


func test_atomic_purchase() -> bool:
	var p := _make_profile("user://t_profile_purchase.json")
	var ok := true
	var car := ProfileService.SLICE_CAR_ID
	# Не хватает чертежей → отказ, ничего не списано.
	p.cash = ProfileService.SLICE_CAR_PRICE_CASH
	p.blueprints[car] = ProfileService.SLICE_CAR_PRICE_BLUEPRINTS - 1
	var r1: Dictionary = p.try_purchase_car(car)
	ok = ok and not bool(r1.get("ok", false)) and str(r1.get("reason", "")) == "blueprints"
	ok = ok and p.cash == ProfileService.SLICE_CAR_PRICE_CASH
	ok = ok and int(p.blueprints[car]) == ProfileService.SLICE_CAR_PRICE_BLUEPRINTS - 1
	ok = ok and p.purchase_journal.is_empty() and p.owned_cars == [CarCatalog.STARTER_ID]
	# Не хватает наличных → отказ, ничего не списано.
	p.blueprints[car] = ProfileService.SLICE_CAR_PRICE_BLUEPRINTS
	p.cash = ProfileService.SLICE_CAR_PRICE_CASH - 1
	var r2: Dictionary = p.try_purchase_car(car)
	ok = ok and not bool(r2.get("ok", false)) and str(r2.get("reason", "")) == "cash"
	ok = ok and p.cash == ProfileService.SLICE_CAR_PRICE_CASH - 1
	ok = ok and int(p.blueprints[car]) == ProfileService.SLICE_CAR_PRICE_BLUEPRINTS
	# Хватает обоих → атомарно: списания + владение + журнал requestId.
	p.cash = ProfileService.SLICE_CAR_PRICE_CASH
	var r3: Dictionary = p.try_purchase_car(car)
	ok = ok and bool(r3.get("ok", false))
	ok = ok and p.cash == 0
	ok = ok and int(p.blueprints.get(car, -1)) == 0
	ok = ok and p.owned_cars.has(car)
	ok = ok and p.purchase_journal.size() == 1
	ok = ok and str(p.purchase_journal[0].get("requestId", "")) != ""
	# Повторная покупка → «owned», балансы не тронуты.
	var cash_after: int = p.cash
	var r4: Dictionary = p.try_purchase_car(car)
	ok = ok and not bool(r4.get("ok", false)) and str(r4.get("reason", "")) == "owned"
	ok = ok and p.cash == cash_after
	if not ok:
		print("  purchase failed: cash=", p.cash, " owned=", p.owned_cars, " journal=", p.purchase_journal.size())
	p.free()
	return ok


func test_grant_rewards() -> bool:
	var p := _make_profile("user://t_profile_rewards.json")
	var ok := true
	var r: Dictionary = p.grant_race_rewards(1, 55000)
	ok = ok and p.cash == int(r["cash"]) and p.cash >= 500 and p.cash <= 1000
	ok = ok and int(p.blueprints.get(ProfileService.SLICE_CAR_ID, 0)) == 2
	ok = ok and p.races_played == 1 and p.best_lap_ms == 55000
	# Вторая гонка: лучший круг не ухудшается.
	p.grant_race_rewards(2, 70000)
	ok = ok and p.best_lap_ms == 55000 and p.races_played == 2
	p.free()
	return ok


func test_save_roundtrip_and_backup() -> bool:
	var path := "user://t_profile_save.json"
	var p := _make_profile(path)
	var ok := true
	p.best_lap_ms = 12345
	p.cash = 777
	ok = ok and p.save_now() == OK
	p.best_lap_ms = 99999
	ok = ok and p.save_now() == OK  # первый файл стал .bak
	# Порча основного файла → загрузка из .bak (save-systems).
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"version\": 1, \"en")
	f.close()
	var p2 := load("res://scripts/profile.gd").new() as ProfileService
	p2.save_path = path
	root.add_child(p2)
	p2.load_now()
	# Основной файл порчен → .bak (ПЕРВЫЙ сейв: best=12345, cash=777).
	ok = ok and p2.best_lap_ms == 12345 and p2.cash == 777
	# Отказ сейва новее билда: version 999 → не применяется, берётся .bak.
	var f2 := FileAccess.open(path, FileAccess.WRITE)
	f2.store_string("{\"version\": 999, \"energy\": 5}")
	f2.close()
	var p3 := load("res://scripts/profile.gd").new() as ProfileService
	p3.save_path = path
	root.add_child(p3)
	p3.load_now()
	# version 999 > SAVE_VERSION → отказ, берётся .bak (12345).
	ok = ok and p3.best_lap_ms == 12345
	if not ok:
		print("  roundtrip failed: p2.best=", p2.best_lap_ms, " p3.best=", p3.best_lap_ms)
	p.free()
	p2.free()
	p3.free()
	return ok


func test_ads_not_configured() -> bool:
	var ok: bool = AdAvailability.is_reward_available() == false
	ok = ok and AdAvailability.request_reward("energy_panel") == false
	return ok
