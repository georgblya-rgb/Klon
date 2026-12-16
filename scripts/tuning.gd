class_name Tuning
## Тюнинг (Часть 13 спеки):6 слотов апгрейдов ур.1–5 (цены2000…15000,
## бонусы +3…+20%), визуал (цвет/неон/тонировка/спойлер/диски), setup-слайдеры
## (прижим/передатка). Данные — в профиле (upgrades/car_visuals/car_setup).

const SLOTS := ["engine", "gearbox", "suspension", "brakes", "turbo", "body"]
const SLOT_NAMES := {
	"engine": "Двигатель", "gearbox": "Коробка", "suspension": "Подвеска",
	"brakes": "Тормоза", "turbo": "Турбо", "body": "Кузов",
}
const MAX_LEVEL := 5
## Цена следующего уровня (ур.1 покупается по индексу0).
const LEVEL_COST := [2000, 4000, 7000, 10000, 15000]
## Бонусы за уровень: speed/accel/grip/brake — множители к базе каталога.
const SLOT_BONUS := {
	"engine": {"speed": 0.04, "accel": 0.03},
	"gearbox": {"accel": 0.04, "speed": 0.01},
	"suspension": {"grip": 0.04},
	"brakes": {"brake": 0.06},
	"turbo": {"accel": 0.05, "speed": 0.02},
	"body": {"grip": 0.02, "speed": 0.02},
}
## Палитра цветов (Часть13: «50+ цветов» — ядро палитры, расширяемо).
const COLORS := [
	"#b9c3cf", "#e8e8e8", "#2b2f36", "#8a0f1a", "#d94f1e", "#f2b11d",
	"#2f9e44", "#12b886", "#1c7ed6", "#4c6ef5", "#7048e8", "#c2255c",
	"#845ef7", "#0ca678", "#e8590c", "#f03e3e", "#5c7cfa", "#94d82d",
	"#868e96", "#1864ab",
]
## Цвета дисков (disc: индекс).
const DISC_COLORS := ["#c9ccd1", "#d4a017", "#1a1a1a", "#b03030"]


static func level(p: ProfileService, car_id: String, slot: String) -> int:
	var ups: Variant = p.upgrades.get(car_id, null)
	if not (ups is Dictionary):
		return 0
	return int((ups as Dictionary).get(slot, 0))


static func cost_for(level_now: int) -> int:
	if level_now < 0 or level_now >= LEVEL_COST.size():
		return -1
	return int(LEVEL_COST[level_now])


static func buy(p: ProfileService, car_id: String, slot: String) -> Dictionary:
	if not SLOTS.has(slot):
		return {"ok": false, "reason": "slot"}
	var lvl := level(p, car_id, slot)
	if lvl >= MAX_LEVEL:
		return {"ok": false, "reason": "max"}
	var cost := cost_for(lvl)
	if p.cash < cost:
		return {"ok": false, "reason": "cash", "need": cost}
	if not p.upgrades.has(car_id):
		p.upgrades[car_id] = {}
	var ups: Dictionary = p.upgrades[car_id]
	ups[slot] = lvl + 1
	p.cash -= cost
	p.save_now()
	p.profile_changed.emit()
	return {"ok": true, "level": lvl + 1, "cost": cost}


static func _mult(p: ProfileService, car_id: String, key: String) -> float:
	var m := 1.0
	var ups: Variant = p.upgrades.get(car_id, null)
	if not (ups is Dictionary):
		return m
	for slot: String in SLOTS:
		var lvl := int((ups as Dictionary).get(slot, 0))
		if lvl <= 0:
			continue
		m += float(SLOT_BONUS[slot].get(key, 0.0)) * float(lvl)
	return m


static func speed_mult(p: ProfileService, car_id: String) -> float:
	return _mult(p, car_id, "speed")


static func accel_mult(p: ProfileService, car_id: String) -> float:
	return _mult(p, car_id, "accel")


static func grip_mult(p: ProfileService, car_id: String) -> float:
	return _mult(p, car_id, "grip")


static func brake_mult(p: ProfileService, car_id: String) -> float:
	return _mult(p, car_id, "brake")


## Setup-слайдеры (Часть13): прижим0..1, передатка0..1.
static func setup_vals(p: ProfileService, car_id: String) -> Dictionary:
	var s: Variant = p.car_setup.get(car_id, null)
	if not (s is Dictionary):
		return {"downforce": 0.0, "gearing": 0.0}
	return {
		"downforce": clampf(float((s as Dictionary).get("downforce", 0.0)), 0.0, 1.0),
		"gearing": clampf(float((s as Dictionary).get("gearing", 0.0)), 0.0, 1.0),
	}


static func set_setup(p: ProfileService, car_id: String, key: String, value: float) -> void:
	if not p.car_setup.has(car_id):
		p.car_setup[car_id] = {"downforce": 0.0, "gearing": 0.0}
	var s: Dictionary = p.car_setup[car_id]
	s[key] = clampf(value, 0.0, 1.0)
	p.save_now()
	p.profile_changed.emit()


static func visuals(p: ProfileService, car_id: String) -> Dictionary:
	var v: Variant = p.car_visuals.get(car_id, null)
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


static func set_visual(p: ProfileService, car_id: String, key: String, value: Variant) -> void:
	if not p.car_visuals.has(car_id):
		p.car_visuals[car_id] = {}
	var v: Dictionary = p.car_visuals[car_id]
	v[key] = value
	p.save_now()
	p.profile_changed.emit()
