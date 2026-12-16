class_name ControlSettings
## Настройки управления (Часть 7 спеки) и вибрации (16.4) — статическое
## хранилище user://controls.json. Схемы: стрелки (default) / наклон / слайдер-
## руль / геймпад (RT-LT-A-B-stick-Start). Чувствительность 0.5–2×, инверсия,
## автогаз; вибрация ON/OFF + интенсивность слабая/сильная.

const PATH := "user://controls.json"
const SCHEMES := ["arrows", "tilt", "wheel", "gamepad"]
const SCHEME_NAMES := {
	"arrows": "Стрелки",
	"tilt": "Наклон",
	"wheel": "Слайдер-руль",
	"gamepad": "Геймпад",
}

static var scheme := "arrows"
static var sensitivity := 1.0  # 0.5..2.0
static var invert := false
static var auto_gas := false
static var vibration := true
static var vibration_strong := true  # сильная/слабая интенсивность (16.4)
static var wheel_value := 0.0  # руль-слайдер: -1..1 (задаёт HUD)
static var _loaded := false


static func _static_init() -> void:
	load_settings()


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (data is Dictionary):
		return
	var d := data as Dictionary
	var s := str(d.get("scheme", scheme))
	if SCHEMES.has(s):
		scheme = s
	sensitivity = clampf(float(d.get("sensitivity", sensitivity)), 0.5, 2.0)
	invert = bool(d.get("invert", invert))
	auto_gas = bool(d.get("autoGas", auto_gas))
	vibration = bool(d.get("vibration", vibration))
	vibration_strong = bool(d.get("vibrationStrong", vibration_strong))


static func save_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"scheme": scheme, "sensitivity": sensitivity, "invert": invert,
			"autoGas": auto_gas, "vibration": vibration,
			"vibrationStrong": vibration_strong,
		}))


static func reset_for_test() -> void:
	scheme = "arrows"
	sensitivity = 1.0
	invert = false
	auto_gas = false
	vibration = true
	vibration_strong = true
	wheel_value = 0.0
	_loaded = false


## Общая обработка руля для всех схем: чувствительность + инверсия (0.5–2×).
static func apply_steer(raw: float) -> float:
	var v := clampf(raw, -1.0, 1.0) * sensitivity
	if invert:
		v = -v
	return clampf(v, -1.0, 1.0)


## Наклон устройства: крен по оси X экрана (м/с²) → руль (+1 = вправо).
## Godot ремапит сенсор под ориентацию экрана, а чтение направлено «вверх
## прибора»: крен вправо даёт −X → знак минус. Мёртвая зона шума держания.
static func tilt_to_steer(accel_x: float) -> float:
	var v := clampf(-accel_x / 9.8, -1.0, 1.0)
	if absf(v) < 0.10:
		return 0.0
	return v


## Полный маппинг наклона: знак + кламп + мёртвая зона + чувствительность/инверсия.
static func steer_from_tilt(accel_x: float) -> float:
	return apply_steer(tilt_to_steer(accel_x))


## Вибрация (16.4): длительность и интенсивность из настроек; на ПК no-op.
static func vibrate(ms: int) -> void:
	if not vibration:
		return
	var amp := 1.0 if vibration_strong else 0.4
	Input.vibrate_handheld(maxi(ms, 1), amp)
