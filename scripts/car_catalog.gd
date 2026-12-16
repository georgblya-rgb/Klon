class_name CarCatalog
extends RefCounted
## Каталог машин — 36 позиций по Части 10 ТЗ (10.2: ID/класс/цены/статы).
## Источник данных: таблица спецификации; конвертация: maxSpeed = topSpeed/3.6 (м/с),
## baseAccel = 27.78 / zeroToHundred (0-100 км/ч), nitroPower = nitro_idx * 1.6.
## grant: "gift" у стартового подарка (его нельзя купить), "purchase" у остальных (гейт
## try_purchase_car). handling/drift/hp/goldPrice — данные для прокачки/аудита (Части 10.3/12), в физику
## среза пока не входят. Чертежи: A/S=10 (спека 10.4), B=5 (допущение), C=3, D=3 (0 у подарка).

const STARTER_ID := "ar_kromka"
const DELTA_ID := "ar_skat"           # первая покупная D — цель E2E/карьеры
const EVENT_CAR_ID := "ka_ebb"        # приз спецсобытия (класс C, выдача)
const EVENT_COMPENSATION_CASH := 500
const BLUEPRINTS_PER_RACE := 2

const CARS: Array[Dictionary] = [
	{"id": "ar_kromka", "name": "Арден Кромка", "grant": "gift", "class": "D", "priceCash": 0, "goldPrice": 0, "priceBlueprints": 0, "maxSpeed": 54.2, "baseAccel": 5.67, "nitroPower": 9.6, "handling": 7.0, "drift": 8.5, "hp": 280, "zeroToHundred": 4.9},
	{"id": "ar_skat", "name": "Арден Скат", "grant": "purchase", "class": "D", "priceCash": 3000, "goldPrice": 50, "priceBlueprints": 3, "maxSpeed": 51.4, "baseAccel": 5.05, "nitroPower": 8.8, "handling": 7.5, "drift": 9.5, "hp": 250, "zeroToHundred": 5.5},
	{"id": "ve_pulse", "name": "Ветра Пульс", "grant": "purchase", "class": "D", "priceCash": 3500, "goldPrice": 60, "priceBlueprints": 3, "maxSpeed": 52.8, "baseAccel": 5.34, "nitroPower": 8.0, "handling": 8.0, "drift": 6.0, "hp": 320, "zeroToHundred": 5.2},
	{"id": "me_nakat", "name": "Меро Накат", "grant": "purchase", "class": "D", "priceCash": 4000, "goldPrice": 70, "priceBlueprints": 3, "maxSpeed": 52.2, "baseAccel": 5.14, "nitroPower": 8.0, "handling": 7.8, "drift": 6.5, "hp": 290, "zeroToHundred": 5.4},
	{"id": "ra_gravel", "name": "Раден Гравий", "grant": "purchase", "class": "D", "priceCash": 4500, "goldPrice": 80, "priceBlueprints": 3, "maxSpeed": 53.3, "baseAccel": 5.91, "nitroPower": 8.8, "handling": 7.6, "drift": 7.0, "hp": 350, "zeroToHundred": 4.7},
	{"id": "ka_shift", "name": "Кайра Сдвиг", "grant": "purchase", "class": "D", "priceCash": 5000, "goldPrice": 90, "priceBlueprints": 3, "maxSpeed": 55.0, "baseAccel": 5.79, "nitroPower": 9.6, "handling": 8.2, "drift": 8.0, "hp": 300, "zeroToHundred": 4.8},
	{"id": "ka_ebb", "name": "Кайра Отлив", "grant": "purchase", "class": "C", "priceCash": 8000, "goldPrice": 150, "priceBlueprints": 3, "maxSpeed": 62.5, "baseAccel": 6.17, "nitroPower": 11.2, "handling": 7.2, "drift": 9.0, "hp": 320, "zeroToHundred": 4.5},
	{"id": "ar_gale", "name": "Арден Шквал", "grant": "purchase", "class": "C", "priceCash": 9000, "goldPrice": 160, "priceBlueprints": 3, "maxSpeed": 61.1, "baseAccel": 5.79, "nitroPower": 10.4, "handling": 8.5, "drift": 9.2, "hp": 280, "zeroToHundred": 4.8},
	{"id": "me_coil", "name": "Меро Виток", "grant": "purchase", "class": "C", "priceCash": 8500, "goldPrice": 155, "priceBlueprints": 3, "maxSpeed": 59.7, "baseAccel": 5.56, "nitroPower": 9.6, "handling": 7.8, "drift": 8.8, "hp": 240, "zeroToHundred": 5.0},
	{"id": "br_border", "name": "Брант Рубеж", "grant": "purchase", "class": "C", "priceCash": 10000, "goldPrice": 180, "priceBlueprints": 3, "maxSpeed": 65.3, "baseAccel": 6.61, "nitroPower": 12.0, "handling": 6.5, "drift": 7.5, "hp": 460, "zeroToHundred": 4.2},
	{"id": "br_alloy", "name": "Брант Сплав", "grant": "purchase", "class": "C", "priceCash": 11000, "goldPrice": 190, "priceBlueprints": 3, "maxSpeed": 66.1, "baseAccel": 6.95, "nitroPower": 12.0, "handling": 6.8, "drift": 7.0, "hp": 455, "zeroToHundred": 4.0},
	{"id": "ka_glide", "name": "Кайра Глисс", "grant": "purchase", "class": "C", "priceCash": 9500, "goldPrice": 170, "priceBlueprints": 3, "maxSpeed": 60.6, "baseAccel": 4.41, "nitroPower": 9.6, "handling": 8.8, "drift": 8.5, "hp": 200, "zeroToHundred": 6.3},
	{"id": "ra_crease", "name": "Раден Перелом", "grant": "purchase", "class": "C", "priceCash": 12000, "goldPrice": 200, "priceBlueprints": 3, "maxSpeed": 67.2, "baseAccel": 6.17, "nitroPower": 11.2, "handling": 7.5, "drift": 8.0, "hp": 343, "zeroToHundred": 4.5},
	{"id": "ve_thalweg", "name": "Ветра Тальвег", "grant": "purchase", "class": "C", "priceCash": 13000, "goldPrice": 220, "priceBlueprints": 3, "maxSpeed": 68.1, "baseAccel": 6.78, "nitroPower": 11.2, "handling": 7.8, "drift": 6.5, "hp": 400, "zeroToHundred": 4.1},
	{"id": "ra_layer", "name": "Раден Пласт", "grant": "purchase", "class": "B", "priceCash": 25000, "goldPrice": 400, "priceBlueprints": 5, "maxSpeed": 73.6, "baseAccel": 7.94, "nitroPower": 12.8, "handling": 8.0, "drift": 7.5, "hp": 510, "zeroToHundred": 3.5},
	{"id": "ca_volta", "name": "Кальдер Вольта", "grant": "purchase", "class": "B", "priceCash": 28000, "goldPrice": 450, "priceBlueprints": 5, "maxSpeed": 75.0, "baseAccel": 7.31, "nitroPower": 12.8, "handling": 7.8, "drift": 7.0, "hp": 515, "zeroToHundred": 3.8},
	{"id": "ve_edge", "name": "Ветра Грань", "grant": "purchase", "class": "B", "priceCash": 26000, "goldPrice": 420, "priceBlueprints": 5, "maxSpeed": 74.4, "baseAccel": 7.51, "nitroPower": 12.0, "handling": 8.2, "drift": 7.0, "hp": 450, "zeroToHundred": 3.7},
	{"id": "br_roll", "name": "Брант Крен", "grant": "purchase", "class": "B", "priceCash": 24000, "goldPrice": 380, "priceBlueprints": 5, "maxSpeed": 72.2, "baseAccel": 6.95, "nitroPower": 13.6, "handling": 6.5, "drift": 7.8, "hp": 485, "zeroToHundred": 4.0},
	{"id": "ca_vortex", "name": "Кальдер Вихрь", "grant": "purchase", "class": "B", "priceCash": 30000, "goldPrice": 500, "priceBlueprints": 5, "maxSpeed": 76.4, "baseAccel": 8.42, "nitroPower": 13.6, "handling": 7.0, "drift": 8.0, "hp": 645, "zeroToHundred": 3.3},
	{"id": "br_opal", "name": "Брант Опал", "grant": "purchase", "class": "B", "priceCash": 27000, "goldPrice": 440, "priceBlueprints": 5, "maxSpeed": 75.6, "baseAccel": 7.31, "nitroPower": 12.8, "handling": 7.5, "drift": 7.5, "hp": 460, "zeroToHundred": 3.8},
	{"id": "ar_flow", "name": "Арден Поток", "grant": "purchase", "class": "B", "priceCash": 32000, "goldPrice": 550, "priceBlueprints": 5, "maxSpeed": 79.2, "baseAccel": 9.92, "nitroPower": 13.6, "handling": 8.5, "drift": 7.0, "hp": 565, "zeroToHundred": 2.8},
	{"id": "ka_pull", "name": "Кайра Тяга", "grant": "purchase", "class": "B", "priceCash": 29000, "goldPrice": 480, "priceBlueprints": 5, "maxSpeed": 72.8, "baseAccel": 7.12, "nitroPower": 12.0, "handling": 8.0, "drift": 8.2, "hp": 387, "zeroToHundred": 3.9},
	{"id": "lu_prism", "name": "Люмер Призма", "grant": "purchase", "class": "A", "priceCash": 60000, "goldPrice": 900, "priceBlueprints": 10, "maxSpeed": 84.7, "baseAccel": 9.58, "nitroPower": 14.4, "handling": 8.8, "drift": 6.5, "hp": 640, "zeroToHundred": 2.9},
	{"id": "sa_dawn", "name": "Сарно Закат", "grant": "purchase", "class": "A", "priceCash": 70000, "goldPrice": 1000, "priceBlueprints": 10, "maxSpeed": 87.5, "baseAccel": 9.26, "nitroPower": 14.4, "handling": 8.5, "drift": 6.0, "hp": 670, "zeroToHundred": 3.0},
	{"id": "me_horizon", "name": "Меро Горизонт", "grant": "purchase", "class": "A", "priceCash": 65000, "goldPrice": 950, "priceBlueprints": 10, "maxSpeed": 86.1, "baseAccel": 10.29, "nitroPower": 13.6, "handling": 9.0, "drift": 6.5, "hp": 650, "zeroToHundred": 2.7},
	{"id": "ve_nimbus", "name": "Ветра Нимб", "grant": "purchase", "class": "A", "priceCash": 62000, "goldPrice": 920, "priceBlueprints": 10, "maxSpeed": 85.6, "baseAccel": 8.96, "nitroPower": 13.6, "handling": 8.7, "drift": 6.0, "hp": 610, "zeroToHundred": 3.1},
	{"id": "va_outline", "name": "Вельтар Абрис", "grant": "purchase", "class": "A", "priceCash": 68000, "goldPrice": 980, "priceBlueprints": 10, "maxSpeed": 86.7, "baseAccel": 8.68, "nitroPower": 13.6, "handling": 8.6, "drift": 6.0, "hp": 570, "zeroToHundred": 3.2},
	{"id": "ca_grotto", "name": "Кальдер Грот", "grant": "purchase", "class": "A", "priceCash": 80000, "goldPrice": 1100, "priceBlueprints": 10, "maxSpeed": 88.3, "baseAccel": 8.68, "nitroPower": 14.4, "handling": 8.8, "drift": 6.5, "hp": 730, "zeroToHundred": 3.2},
	{"id": "ed_frost", "name": "Эдвен Иней", "grant": "purchase", "class": "A", "priceCash": 75000, "goldPrice": 1050, "priceBlueprints": 10, "maxSpeed": 87.5, "baseAccel": 7.51, "nitroPower": 13.6, "handling": 8.2, "drift": 6.0, "hp": 630, "zeroToHundred": 3.7},
	{"id": "ka_resonance", "name": "Кайра Резонанс", "grant": "purchase", "class": "A", "priceCash": 72000, "goldPrice": 1020, "priceBlueprints": 10, "maxSpeed": 86.1, "baseAccel": 8.96, "nitroPower": 13.6, "handling": 8.9, "drift": 6.5, "hp": 600, "zeroToHundred": 3.1},
	{"id": "va_meridian", "name": "Вельтар Меридиан", "grant": "purchase", "class": "S", "priceCash": 150000, "goldPrice": 2000, "priceBlueprints": 10, "maxSpeed": 100.0, "baseAccel": 11.11, "nitroPower": 15.2, "handling": 9.2, "drift": 5.5, "hp": 1360, "zeroToHundred": 2.5},
	{"id": "sa_quartz", "name": "Сарно Кварц", "grant": "purchase", "class": "S", "priceCash": 180000, "goldPrice": 2400, "priceBlueprints": 10, "maxSpeed": 98.6, "baseAccel": 10.68, "nitroPower": 15.2, "handling": 9.0, "drift": 5.5, "hp": 963, "zeroToHundred": 2.6},
	{"id": "va_vault", "name": "Вельтар Свод", "grant": "purchase", "class": "S", "priceCash": 170000, "goldPrice": 2200, "priceBlueprints": 10, "maxSpeed": 97.2, "baseAccel": 9.92, "nitroPower": 15.2, "handling": 9.1, "drift": 5.5, "hp": 916, "zeroToHundred": 2.8},
	{"id": "lu_rift", "name": "Люмер Рифт", "grant": "purchase", "class": "S", "priceCash": 160000, "goldPrice": 2100, "priceBlueprints": 10, "maxSpeed": 102.8, "baseAccel": 10.29, "nitroPower": 14.4, "handling": 8.5, "drift": 5.0, "hp": 1244, "zeroToHundred": 2.7},
	{"id": "ca_beacon", "name": "Кальдер Маяк", "grant": "purchase", "class": "S", "priceCash": 200000, "goldPrice": 2600, "priceBlueprints": 10, "maxSpeed": 105.6, "baseAccel": 11.11, "nitroPower": 15.2, "handling": 9.3, "drift": 5.5, "hp": 1360, "zeroToHundred": 2.5},
	{"id": "lu_albedo", "name": "Люмер Альбедо", "grant": "purchase", "class": "S", "priceCash": 250000, "goldPrice": 3000, "priceBlueprints": 10, "maxSpeed": 111.1, "baseAccel": 11.58, "nitroPower": 16.0, "handling": 9.5, "drift": 5.0, "hp": 1600, "zeroToHundred": 2.4},
]


static func get_car(car_id: String) -> Dictionary:
	for c: Dictionary in CARS:
		if str(c["id"]) == car_id:
			return c
	return {}


static func all_ids() -> Array:
	var out: Array = []
	for c: Dictionary in CARS:
		out.append(str(c["id"]))
	return out


## Награда за гонку карьеры: наличные по позиции + гарантированные чертежи (R1).
func race_reward(position: int) -> Dictionary:
	var bonus := 0
	if position == 1:
		bonus = 200
	elif position == 2:
		bonus = 100
	elif position == 3:
		bonus = 50
	return {"cash": 800 + bonus, "blueprints": BLUEPRINTS_PER_RACE, "carId": DELTA_ID}
