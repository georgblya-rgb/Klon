class_name CarCatalog
## Каталог машин этапа 2.5 (AA.4/Y.3): оригинальные вымышленные модели,
## никаких чужих брендов. Данные статичны; balanceStatus честно UNVERIFIED,
## пока нет подтверждённых референсных порогов (AA.4).

const STARTER_ID := "Z.CAR.S.001"
const DELTA_ID := "Z.CAR.D.001"
const EVENT_CAR_ID := "Z.CAR.E.001"
## Фиксированная компенсация за ужеOwned призовую машину (Y.5, видна на карточке).
const EVENT_COMPENSATION_CASH := 500

const CARS: Dictionary = {
	STARTER_ID: {
		"name": "Вега-Старт",
		"class": "D",
		"grant": "starter",  # стартовый подарок — выдача, не покупка (AA.4)
		"priceCash": 0,
		"priceBlueprints": 0,
		"source": "Стартовый подарок новому профилю",
		"balanceStatus": "N/A",
		"maxSpeed": 46.0,
		"accel": 8.5,
	},
	DELTA_ID: {
		"name": "Каскад-Дельта",
		"class": "D",
		"grant": "purchase",
		"priceCash": 1500,
		"priceBlueprints": 3,
		"source": "Гарантированный: повторяемые круговые гонки, +2 целевых чертежа за гонку",
		"balanceStatus": "UNVERIFIED",
		"maxSpeed": 50.0,
		"accel": 9.0,
	},
	EVENT_CAR_ID: {
		"name": "Ночной Импульс",
		"class": "C",
		"grant": "event",  # только выдача за спецсобытие (Y.5), не покупка
		"priceCash": 0,
		"priceBlueprints": 0,
		"source": "Спецсобытие Z.EVT.SERIES.001: завершение обязательных узлов",
		"balanceStatus": "N/A",
		"maxSpeed": 54.0,
		"accel": 10.0,
	},
}


static func get_car(car_id: String) -> Dictionary:
	return CARS.get(car_id, {})


static func all_ids() -> Array:
	return CARS.keys()


## Машины, доступные обычной покупкой (наличные + целевые чертежи, AA.4).
static func purchasable_ids() -> Array:
	var out: Array = []
	for id: Variant in CARS:
		if str((CARS[id] as Dictionary).get("grant", "")) == "purchase":
			out.append(str(id))
	return out
