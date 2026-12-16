class_name ProfileService
extends Node
## Профиль игрока (этап 2, вертикальный срез).
## Энергия — контракт AB.3: capacity=12, реген +1/480 с, старт 12/12, персистентный UTC,
## догон при загрузке, расход/выдача идемпотентны с журналом на границе старта гонки.
## Покупки — AA.4: наличные И целевые чертежи, атомарно, всё-или-ничего, журнал requestId.
## Сохранение — скилл save-systems: JSON, version, атомарная запись (tmp + .bak + rename),
## defensive load с откатом на .bak. Никаких объектов Node/Resource в данных.

signal profile_changed

const SAVE_VERSION := 3
const ENERGY_CAP := 12
const REGEN_EVERY_SECONDS := 480
## Проектная цена старта гонки (спринт-круг). Не копия референса (AB.3).
const RACE_COST := 2
const BLUEPRINTS_PER_RACE := 2
## Временный порог покупки среза. Статус баланса: UNVERIFIED (AA.4 — референсных
## данных referenceBlueprintsToInitialOwn нет, порог положительный и временный).
const SLICE_CAR_ID := "ar_skat"
const SLICE_CAR_PRICE_CASH := 3000
const SLICE_CAR_PRICE_BLUEPRINTS := 3
const SLICE_CAR_BALANCE_STATUS := "UNVERIFIED"
## Билеты спецсобытия (Y.5): cap 6, +1/35 мин — отдельно от основной энергии.
const EVENT_TICKET_CAP := 6
const EVENT_TICKET_REGEN := 2100

var save_path: String = "user://profile.json"
var energy: int = ENERGY_CAP
var next_regen_at: int = 0
var cash: int = 0
var blueprints: Dictionary = {}
var owned_cars: Array[String] = []
var best_lap_ms: int = 0
var races_played: int = 0
var purchase_journal: Array[Dictionary] = []
var race_start_journal: Array[Dictionary] = []
var selected_car_id: String = ""
## Состояние спецсобытия (Y.5): инстанс, статус, билеты, прогресс, ledger.
var event_state: Dictionary = {}
## Архив завершённых/вытесненных серий спецсобытий (spec-006 M2, Y.5).
var event_archive: Array = []
## Закреплённая серия при повторе из архива: ротация её не вытесняет.
var event_pinned: String = ""
## Прогресс карьеры: {idx: звёзды} (Часть 9). pending_career_idx — одноразовый
## мост гараж→гонка (в сейв не пишется).
var career_progress: Dictionary = {}
var pending_career_idx := -1
## Одноразовый мост режима из гаража (Часть8): quick|drift|timeattack.
var pending_mode := "quick"
## Тюнинг (Часть13): апгрейды/визуал/setup по машинам.
var upgrades: Dictionary = {}      # carId -> {slot: level}
var car_visuals: Dictionary = {}   # carId -> {color, neon, tint, spoiler, disc}
var car_setup: Dictionary = {}     # carId -> {downforce, gearing}
var _pending_start_id: String = ""


func _ready() -> void:
	load_now()
	catch_up_regen(now())


func now() -> int:
	return int(Time.get_unix_time_from_system())


# --- Ростер и выбор машины (AA.4/Y.3) -------------------------------------

## Стартовый подарок — выдача, не покупка (AA.4); выбор валиден по owned.
func _ensure_roster() -> void:
	if owned_cars.is_empty():
		owned_cars.append(CarCatalog.STARTER_ID)
	if selected_car_id == "" or not owned_cars.has(selected_car_id):
		selected_car_id = owned_cars[0]


func select_car(car_id: String) -> Dictionary:
	if not owned_cars.has(car_id):
		return {"ok": false, "reason": "not_owned"}
	selected_car_id = car_id
	save_now()
	profile_changed.emit()
	return {"ok": true}


func _default_event_state() -> Dictionary:
	return {
		"instance": {},
		"status": "none",
		"tickets": {"count": EVENT_TICKET_CAP, "nextAt": 0},
		"progress": {},
		"ledger": [],
		"pendingAttempt": "",
		"pendingNode": -1,
		"claimed": false,
	}


# --- Энергия (AB.3) -------------------------------------------------------

## Догон пропущенных интервалов; на полном — останов таймера, время сверх не копится.
func catch_up_regen(now_unix: int) -> void:
	if energy >= ENERGY_CAP:
		next_regen_at = 0
		return
	if next_regen_at <= 0:
		return
	while energy < ENERGY_CAP and now_unix >= next_regen_at:
		energy += 1
		next_regen_at += REGEN_EVERY_SECONDS
	if energy >= ENERGY_CAP:
		next_regen_at = 0


## Резерв стоимости старта гонки (идемпотентный: повторный вызов возвращает тот же requestId).
func begin_race_start(request_id: String = "") -> Dictionary:
	var nt := now()
	catch_up_regen(nt)
	if _pending_start_id != "":
		return {"ok": true, "requestId": _pending_start_id, "alreadyPending": true}
	if energy < RACE_COST:
		return {"ok": false, "reason": "energy", "have": energy, "cost": RACE_COST, "nextIn": seconds_to_next()}
	var was_full: bool = energy == ENERGY_CAP
	energy -= RACE_COST
	if was_full and next_regen_at == 0:
		next_regen_at = nt + REGEN_EVERY_SECONDS
	var rid: String = request_id if request_id != "" else "start-%d" % nt
	_pending_start_id = rid
	race_start_journal.append({"requestId": rid, "ts": nt, "cost": RACE_COST})
	save_now()
	profile_changed.emit()
	return {"ok": true, "requestId": rid}


## Подтверждение после появления управления (конец отсчёта).
func confirm_race_start() -> bool:
	if _pending_start_id == "":
		return false
	_pending_start_id = ""
	save_now()
	return true


## Отмена до возможности управления — возврат зарезервированного (и при загрузке тоже).
func cancel_race_start() -> bool:
	if _pending_start_id == "":
		return false
	energy = mini(energy + RACE_COST, ENERGY_CAP)
	_pending_start_id = ""
	save_now()
	profile_changed.emit()
	return true


## Время до следующей единицы в секундах (0 — таймер выключен).
func seconds_to_next(now_unix: int = -1) -> int:
	var nt: int = now() if now_unix < 0 else now_unix
	catch_up_regen(nt)
	if next_regen_at <= 0 or energy >= ENERGY_CAP:
		return 0
	return maxi(next_regen_at - nt, 0)


# --- Награды и покупки (AA.4) ----------------------------------------------

## Награда за гонку: кандидаты проекта, детерминированно по позиции.
func race_reward(pos: int) -> Dictionary:
	var bonus: int = 0
	match pos:
		1:
			bonus = 200
		2:
			bonus = 100
		3:
			bonus = 50
	return {"cash": 800 + bonus, "blueprints": BLUEPRINTS_PER_RACE, "carId": SLICE_CAR_ID}


func grant_race_rewards(pos: int, lap_ms: int) -> Dictionary:
	var r := race_reward(pos)
	cash += int(r["cash"])
	blueprints[SLICE_CAR_ID] = int(blueprints.get(SLICE_CAR_ID, 0)) + int(r["blueprints"])
	if lap_ms > 0 and (best_lap_ms == 0 or lap_ms < best_lap_ms):
		best_lap_ms = lap_ms
	races_played += 1
	save_now()
	profile_changed.emit()
	return r


## Атомарная покупка: все проверки ДО любых списаний; при отказе — ничего не изменено.
## Итог карьерного события (Часть 9): условие не выполнено (stars=0) — без награды;
## иначе cash события + гарантированные чертежи + запись звёзд (максимум) +
## машина-веха (или компенсация, если уже в гараже). Идемпотентно по max звёзд.
func complete_career_event(idx: int, stars: int, cash_reward: int, car_id: String) -> Dictionary:
	var key := str(idx)
	var prev := int(career_progress.get(key, 0))
	var out := {"ok": false, "stars": 0, "cash": 0, "blueprints": 0, "car": false, "compensation": 0}
	if stars <= 0:
		return out
	career_progress[key] = maxi(prev, stars)
	out["ok"] = true
	out["stars"] = stars
	if prev == 0:  # первое прохождение — награда; повтор без дубля денег
		out["cash"] = cash_reward
		cash += cash_reward
		blueprints[SLICE_CAR_ID] = int(blueprints.get(SLICE_CAR_ID, 0)) + BLUEPRINTS_PER_RACE
		out["blueprints"] = BLUEPRINTS_PER_RACE
		races_played += 1
		if car_id != "":
			if owned_cars.has(car_id):
				out["compensation"] = CarCatalog.EVENT_COMPENSATION_CASH
				cash += CarCatalog.EVENT_COMPENSATION_CASH
				out["cash"] += CarCatalog.EVENT_COMPENSATION_CASH
			else:
				owned_cars.append(car_id)
				out["car"] = true
		save_now()
		profile_changed.emit()
	return out


func try_purchase_car(car_id: String) -> Dictionary:
	var nt := now()
	var car: Dictionary = CarCatalog.get_car(car_id)
	if car.is_empty() or str(car.get("grant", "")) != "purchase":
		return {"ok": false, "reason": "unknown_car"}
	if owned_cars.has(car_id):
		return {"ok": false, "reason": "owned"}
	var price_cash := int(car["priceCash"])
	var price_bp := int(car["priceBlueprints"])
	var have_bp := int(blueprints.get(car_id, 0))
	if cash < price_cash:
		return {"ok": false, "reason": "cash", "have": cash, "need": price_cash}
	if have_bp < price_bp:
		return {"ok": false, "reason": "blueprints", "have": have_bp, "need": price_bp}
	# --- атомарная фаза (всё уже проверено) ---
	cash -= price_cash
	blueprints[car_id] = have_bp - price_bp
	owned_cars.append(car_id)
	var request_id := "purchase-%s-%d" % [car_id, nt]
	purchase_journal.append({
		"requestId": request_id,
		"carId": car_id,
		"ts": nt,
		"cashDelta": -price_cash,
		"blueprintDelta": -price_bp,
		"balanceStatus": str(car.get("balanceStatus", "UNVERIFIED")),
	})
	save_now()
	profile_changed.emit()
	return {"ok": true, "requestId": request_id, "blueprintsLeft": have_bp - price_bp}


## Сброс профиля (тесты/разработка; «свежий профиль» AA.7).
func reset_profile() -> void:
	energy = ENERGY_CAP
	next_regen_at = 0
	cash = 0
	blueprints = {}
	owned_cars = []
	best_lap_ms = 0
	races_played = 0
	purchase_journal = []
	race_start_journal = []
	selected_car_id = ""
	event_state = _default_event_state()
	event_archive = []
	event_pinned = ""
	upgrades = {}
	car_visuals = {}
	car_setup = {}
	career_progress = {}
	pending_career_idx = -1
	pending_mode = "quick"
	_pending_start_id = ""
	_ensure_roster()
	save_now()
	profile_changed.emit()


# --- Сохранение (save-systems) ---------------------------------------------

func capture_state() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"energy": energy,
		"nextRegenAt": next_regen_at,
		"cash": cash,
		"blueprints": blueprints.duplicate(),
		"ownedCars": owned_cars.duplicate(),
		"bestLapMs": best_lap_ms,
		"racesPlayed": races_played,
		"purchaseJournal": purchase_journal.duplicate(true),
		"raceStartJournal": race_start_journal.duplicate(true),
		"pendingStartId": _pending_start_id,
		"selectedCarId": selected_car_id,
		"eventState": event_state.duplicate(true),
		"eventArchive": event_archive.duplicate(true),
		"eventPinned": event_pinned,
		"upgrades": upgrades.duplicate(true),
		"carVisuals": car_visuals.duplicate(true),
		"carSetup": car_setup.duplicate(true),
		"careerProgress": career_progress.duplicate(true),
	}


func apply_state(data: Dictionary) -> void:
	energy = clampi(int(data.get("energy", ENERGY_CAP)), 0, ENERGY_CAP)
	next_regen_at = int(data.get("nextRegenAt", 0))
	cash = maxi(int(data.get("cash", 0)), 0)
	blueprints = {}
	var bp: Variant = data.get("blueprints", {})
	if bp is Dictionary:
		for k: Variant in (bp as Dictionary):
			blueprints[str(k)] = int((bp as Dictionary)[k])
	owned_cars = []
	var own: Variant = data.get("ownedCars", [])
	if own is Array:
		for c: Variant in (own as Array):
			owned_cars.append(str(c))
	best_lap_ms = maxi(int(data.get("bestLapMs", 0)), 0)
	races_played = maxi(int(data.get("racesPlayed", 0)), 0)
	selected_car_id = str(data.get("selectedCarId", ""))
	purchase_journal = []
	var pj: Variant = data.get("purchaseJournal", [])
	if pj is Array:
		for e: Variant in (pj as Array):
			if e is Dictionary:
				purchase_journal.append((e as Dictionary).duplicate(true))
	race_start_journal = []
	var rj: Variant = data.get("raceStartJournal", [])
	if rj is Array:
		for e: Variant in (rj as Array):
			if e is Dictionary:
				race_start_journal.append((e as Dictionary).duplicate(true))
	_pending_start_id = str(data.get("pendingStartId", ""))
	# Незавершённый резерв при загрузке — вернуть игроку (AB.3).
	if _pending_start_id != "":
		energy = mini(energy + RACE_COST, ENERGY_CAP)
		_pending_start_id = ""
	# Событие: дефолт + оверлей (миграция v1→v2), возврат зарезервированного
	# билета до появления управления (Y.5).
	event_state = _default_event_state()
	var es: Variant = data.get("eventState", null)
	if es is Dictionary:
		for k: Variant in (es as Dictionary):
			event_state[str(k)] = (es as Dictionary)[k]
	if str(event_state.get("pendingAttempt", "")) != "":
		var tk: Variant = event_state.get("tickets", null)
		var tickets: Dictionary = {"count": EVENT_TICKET_CAP, "nextAt": 0}
		if tk is Dictionary:
			tickets = (tk as Dictionary).duplicate()
		tickets["count"] = mini(int(tickets.get("count", EVENT_TICKET_CAP)) + 1, EVENT_TICKET_CAP)
		event_state["tickets"] = tickets
		event_state["pendingAttempt"] = ""
		event_state["pendingNode"] = -1
	event_archive = []
	var ea: Variant = data.get("eventArchive", [])
	if ea is Array:
		for a: Variant in (ea as Array):
			if a is Dictionary:
				event_archive.append((a as Dictionary).duplicate(true))
	event_pinned = str(data.get("eventPinned", ""))
	upgrades = {}
	var ug: Variant = data.get("upgrades", null)
	if ug is Dictionary:
		for k: Variant in (ug as Dictionary):
			upgrades[str(k)] = (ug as Dictionary)[k]
	car_visuals = {}
	var cv: Variant = data.get("carVisuals", null)
	if cv is Dictionary:
		for k: Variant in (cv as Dictionary):
			car_visuals[str(k)] = (cv as Dictionary)[k]
	car_setup = {}
	var cs: Variant = data.get("carSetup", null)
	if cs is Dictionary:
		for k: Variant in (cs as Dictionary):
			car_setup[str(k)] = (cs as Dictionary)[k]
	career_progress = {}
	var cp: Variant = data.get("careerProgress", {})
	if cp is Dictionary:
		for k: Variant in (cp as Dictionary):
			career_progress[str(k)] = int((cp as Dictionary)[k])
	# Ростер: подарок и валидный выбор.
	_ensure_roster()


func save_now() -> Error:
	var path := save_path
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var text := JSON.stringify(capture_state())
	if not f.store_string(text):
		return ERR_FILE_CANT_WRITE
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(path))


func load_now() -> void:
	for p: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(p))
		if parsed is Dictionary and (parsed as Dictionary).has("version"):
			var data := parsed as Dictionary
			var v := int(data["version"])
			if v > SAVE_VERSION:
				continue  # сейв новее билда — отказ, пробуем .bak
			apply_state(data)
			return
	# файла нет — свежий профиль 12/12 + подарок/выбор/событие
	energy = ENERGY_CAP
	next_regen_at = 0
	event_state = _default_event_state()
	_ensure_roster()


## Удаление файлов теста.
func delete_save_files() -> void:
	for p: String in [save_path, save_path + ".bak", save_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
