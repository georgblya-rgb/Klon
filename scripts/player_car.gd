class_name PlayerCar
extends BaseCar
## Игрок: аркадное управление, touch + клавиатура (одни и те же Input Actions).
## Нитро — level-семантика: пока кнопка удерживается, tick_nitro получает held=true
## каждый физшаг и активирует буст по готовности (кулдаун/окно — внутри tick_nitro).
## Drift и Nitro — независимые флаги, одновременно разрешены.

## Переопределяются из каталога выбранной машины (Y.3: игрок выбирает машину).
var max_speed: float = 50.0
var base_accel: float = 9.0
const GRIP := 7.0
## Множители тюнинга/setup (Часть13) — ставит race при спавне.
var grip_scale := 1.0
var brake_scale := 1.0

## Последнее прочитанное значение газа — для шкалы тяги HUD.
var last_throttle: float = 0.0
## Сглаженный руль наклона (схема «Наклон»).
var _tilt_steer: float = 0.0


func _input_strength(action: String) -> float:
	if input_override.has(action):
		return float(input_override[action])
	return Input.get_action_strength(action)


func _physics_process(dt: float) -> void:
	if track == null:
		return
	_update_track_state(dt)
	if finished_flag:
		return
	tick_nitro(dt, _input_strength("nitro") > 0.5)

	var throttle := clampf(_input_strength("throttle"), 0.0, 1.0)
	if ControlSettings.auto_gas:
		throttle = 1.0  # автогаз (Часть7)
	last_throttle = throttle
	var brake := clampf(_input_strength("brake"), 0.0, 1.0)
	var steer := clampf(_input_strength("steer_right") - _input_strength("steer_left"), -1.0, 1.0)
	if ControlSettings.scheme == "tilt":
		# Наклон устройства (Часть7): знак сенсора + мёртвая зона — в
		# tilt_to_steer, здесь сглаживание от дрожания рук.
		var raw := ControlSettings.tilt_to_steer(Input.get_accelerometer().x)
		_tilt_steer = lerpf(_tilt_steer, raw, clampf(dt * 12.0, 0.0, 1.0))
		steer = _tilt_steer
	elif ControlSettings.scheme == "wheel":
		steer = ControlSettings.wheel_value  # слайдер-руль из HUD
	steer = ControlSettings.apply_steer(steer)  # чувствительность + инверсия
	if input_override.has("steer"):
		steer = clampf(float(input_override["steer"]), -1.0, 1.0)

	var accel := base_accel
	if nitro_active:
		accel *= 1.85
	apply_arcade_forces(dt, throttle, brake * brake_scale, steer, GRIP * grip_scale, max_speed, accel)
