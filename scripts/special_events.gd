class_name SpecialEvents
## 32 спецсобытия (Приложение Z спеки, Z.SE.01…32) + ротация окнами по дате.
## Сгенерировано из спеки 15.12.2026; стабильные id не меняются (Y.2).
## Награды-исходы (Z.0): золото → наличные ×10 (в проекте нет золотой валюты),
## деталь/винyl → cash-фолбэк до милстоуна M6 (тюнинг).

const ANCHOR_UNIX := 1767225600  # 2026-01-01 UTC — якорь ротации
const DAY_S := 86400

const EVENTS: Array[Dictionary] = [
	{"id": "special_01", "title": "Метка старта", "family": "Короткая серия", "days": 5, "rental": "ar_skat", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ar_skat", "rewardValue": 0},
	{"id": "special_02", "title": "Шлифовка дуги", "family": "Квалификационные испытания", "days": 7, "rental": "ka_shift", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ka_shift", "rewardValue": 0},
	{"id": "special_03", "title": "Ливневой сигнал", "family": "Story", "days": 7, "rental": "ka_ebb", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ka_ebb", "rewardValue": 0},
	{"id": "special_04", "title": "Отбойная волна", "family": "Контроль секций", "days": 7, "rental": "ar_gale", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ar_gale", "rewardValue": 0},
	{"id": "special_05", "title": "Створ на гребне", "family": "Ворота и слалом", "days": 7, "rental": "ra_crease", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ra_crease", "rewardValue": 0},
	{"id": "special_06", "title": "Линия патруля", "family": "Выход из розыска", "days": 7, "rental": "br_border", "rentalMode": "", "rewardKind": "car", "rewardCarId": "br_border", "rewardValue": 0},
	{"id": "special_07", "title": "Зачёт доков", "family": "Командный зачёт", "days": 7, "rental": "ra_layer", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ra_layer", "rewardValue": 0},
	{"id": "special_08", "title": "Сборка к рассвету", "family": "Тюнинг с нуля", "days": 7, "rental": "lu_prism", "rentalMode": "", "rewardKind": "car", "rewardCarId": "lu_prism", "rewardValue": 0},
	{"id": "special_09", "title": "Сигнал на рассвете", "family": "Story", "days": 7, "rental": "ar_flow", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ar_flow", "rewardValue": 0},
	{"id": "special_10", "title": "Чистый протокол", "family": "Квалификационные испытания", "days": 7, "rental": "ca_vortex", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ca_vortex", "rewardValue": 0},
	{"id": "special_11", "title": "Дуга под давлением", "family": "Контроль секций", "days": 7, "rental": "br_opal", "rentalMode": "", "rewardKind": "car", "rewardCarId": "br_opal", "rewardValue": 0},
	{"id": "special_12", "title": "Контур тревоги", "family": "Выход из розыска", "days": 7, "rental": "me_horizon", "rentalMode": "", "rewardKind": "car", "rewardCarId": "me_horizon", "rewardValue": 0},
	{"id": "special_13", "title": "Два маяка", "family": "Этапная миссия", "days": 7, "rental": "ve_edge", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ve_edge", "rewardValue": 0},
	{"id": "special_14", "title": "Рубеж команд", "family": "Командный зачёт", "days": 7, "rental": "sa_dawn", "rentalMode": "", "rewardKind": "car", "rewardCarId": "sa_dawn", "rewardValue": 0},
	{"id": "special_15", "title": "Запас тяги", "family": "Короткая серия", "days": 5, "rental": "ca_volta", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ca_volta", "rewardValue": 0},
	{"id": "special_16", "title": "Без разрыва", "family": "Контроль секций", "days": 7, "rental": "br_roll", "rentalMode": "", "rewardKind": "car", "rewardCarId": "br_roll", "rewardValue": 0},
	{"id": "special_17", "title": "Ворота виадука", "family": "Ворота и слалом", "days": 7, "rental": "va_meridian", "rentalMode": "", "rewardKind": "car", "rewardCarId": "va_meridian", "rewardValue": 0},
	{"id": "special_18", "title": "Собранный баланс", "family": "Тюнинг с нуля", "days": 7, "rental": "ka_glide", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ka_glide", "rewardValue": 0},
	{"id": "special_19", "title": "Подземный ток", "family": "Короткая серия", "days": 5, "rental": "ve_nimbus", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ve_nimbus", "rewardValue": 0},
	{"id": "special_20", "title": "Кромка заката", "family": "Этапная миссия", "days": 7, "rental": "ed_frost", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ed_frost", "rewardValue": 0},
	{"id": "special_21", "title": "Точность прилива", "family": "Квалификационные испытания", "days": 7, "rental": "ka_resonance", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ka_resonance", "rewardValue": 0},
	{"id": "special_22", "title": "Тихий выход", "family": "Выход из розыска", "days": 7, "rental": "sa_quartz", "rentalMode": "", "rewardKind": "car", "rewardCarId": "sa_quartz", "rewardValue": 0},
	{"id": "special_23", "title": "Зачёт кольца", "family": "Командный зачёт", "days": 7, "rental": "va_vault", "rentalMode": "", "rewardKind": "car", "rewardCarId": "va_vault", "rewardValue": 0},
	{"id": "special_24", "title": "Петля города", "family": "Story", "days": 7, "rental": "lu_albedo", "rentalMode": "", "rewardKind": "car", "rewardCarId": "lu_albedo", "rewardValue": 0},
	{"id": "special_25", "title": "Заезд на угол", "family": "Weekend", "days": 2, "rental": "", "rentalMode": "homologation_drift", "rewardKind": "cash", "rewardCarId": "", "rewardValue": 1000},
	{"id": "special_26", "title": "Быстрый створ", "family": "Weekend", "days": 2, "rental": "", "rentalMode": "homologation_sprint", "rewardKind": "cash", "rewardCarId": "", "rewardValue": 1000},
	{"id": "special_27", "title": "Четверть мили", "family": "Weekend", "days": 1, "rental": "", "rentalMode": "homologation_drag", "rewardKind": "part", "rewardCarId": "", "rewardValue": 2000},
	{"id": "special_28", "title": "Дежурный маршрут", "family": "Weekend", "days": 2, "rental": "", "rentalMode": "homologation_pursuit", "rewardKind": "vinyl", "rewardCarId": "", "rewardValue": 500},
	{"id": "special_29", "title": "Секунда запаса", "family": "Weekend", "days": 2, "rental": "", "rentalMode": "homologation_timetrial", "rewardKind": "cash", "rewardCarId": "", "rewardValue": 1500},
	{"id": "special_30", "title": "Финальный створ", "family": "Ворота и слалом", "days": 7, "rental": "ca_beacon", "rentalMode": "", "rewardKind": "car", "rewardCarId": "ca_beacon", "rewardValue": 0},
	{"id": "special_31", "title": "Праздник фонарей", "family": "Story", "days": 7, "rental": "", "rentalMode": "homologation_mixed", "rewardKind": "vinyl", "rewardCarId": "", "rewardValue": 500},
	{"id": "special_32", "title": "Огни Соляных Ворот", "family": "Story", "days": 7, "rental": "lu_rift", "rentalMode": "", "rewardKind": "car", "rewardCarId": "lu_rift", "rewardValue": 0},
]

static func count() -> int:
	return EVENTS.size()


static func at(idx: int) -> Dictionary:
	return EVENTS[clampi(idx, 0, EVENTS.size() - 1)]


static func by_id(event_id: String) -> Dictionary:
	for e: Dictionary in EVENTS:
		if str(e["id"]) == event_id:
			return e
	return {}


static func index_by_id(event_id: String) -> int:
	for i: int in EVENTS.size():
		if str(EVENTS[i]["id"]) == event_id:
			return i
	return -1


static func total_days() -> int:
	var t := 0
	for e: Dictionary in EVENTS:
		t += int(e["days"])
	return t


## Индекс события для момента time_unix — детерминированная ротация окнами.
static func index_at(time_unix: int) -> int:
	var d := floori(float(time_unix - ANCHOR_UNIX) / float(DAY_S))
	var cycle := total_days()
	d = ((d % cycle) + cycle) % cycle
	var acc := 0
	for i: int in EVENTS.size():
		acc += int(EVENTS[i]["days"])
		if d < acc:
			return i
	return EVENTS.size() - 1


static func current(time_unix: int) -> Dictionary:
	return at(index_at(time_unix))


static func current_id(time_unix: int) -> String:
	return str(current(time_unix)["id"])


## Конец окна события (closesAtUtc) — полночь после последнего суток окна.
static func window_end_unix(time_unix: int) -> int:
	var d := floori(float(time_unix - ANCHOR_UNIX) / float(DAY_S))
	var cycle := total_days()
	var pos := ((d % cycle) + cycle) % cycle
	var acc := 0
	for i: int in EVENTS.size():
		acc += int(EVENTS[i]["days"])
		if pos < acc:
			return ANCHOR_UNIX + (d + (acc - pos)) * DAY_S
	return ANCHOR_UNIX + (d + 1) * DAY_S


## Аренда: id машины из каталога или "" (режим-тег homologation_* — rentalMode).
static func loaner_id(event_id: String) -> String:
	var ev := by_id(event_id)
	if ev.is_empty():
		return ""
	var r := str(ev.get("rental", ""))
	if r != "" and CarCatalog.get_car(r).size() > 0:
		return r
	return ""


## Маршрут узла: своя трасса на событие и узел (ротация по индексу).
static func track_variant_for(event_id: String, node_idx: int) -> int:
	var i := index_by_id(event_id)
	if i < 0:
		i = 0
	return (i + node_idx) % 6
