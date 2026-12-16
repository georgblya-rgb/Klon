class_name PlayerCar
extends BaseCar
## Игрок: аркадное управление, touch + клавиатура (одни и те же Input Actions).
## Edge-событие нитро ставится в очередь и снимается один раз в физшаге — не зависит
## от частоты кадров (контракт AA: NitroEdge → очередь до обработки шага).
## Drift и Nitro — независимые флаги, одновременно разрешены.

## Переопределяются из каталога выбранной машины (Y.3: игрок выбирает машину).
var max_speed: float = 50.0
var base_accel: float = 9.0
const GRIP := 7.0

var _nitro_queue: bool = false
var _nitro_was: bool = false
## Последнее прочитанное значение газа — для шкалы тяги HUD.
var last_throttle: float = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("nitro"):
		_nitro_queue = true


func _input_strength(action: String) -> float:
	if input_override.has(action):
		return float(input_override[action])
	return Input.get_action_strength(action)


func _physics_process(dt: float) -> void:
	if track == null:
		return
	# Edge очереди: снимаем один edge за физшаг, затем семплируем состояние на следующий.
	var edge := _nitro_queue
	_nitro_queue = false
	var nitro_now := _input_strength("nitro") > 0.5
	if nitro_now and not _nitro_was:
		_nitro_queue = true
	_nitro_was = nitro_now

	_update_track_state(dt)
	if finished_flag:
		return
	tick_nitro(dt, edge)

	var throttle := clampf(_input_strength("throttle"), 0.0, 1.0)
	last_throttle = throttle
	var brake := clampf(_input_strength("brake"), 0.0, 1.0)
	var steer := clampf(_input_strength("steer_right") - _input_strength("steer_left"), -1.0, 1.0)
	if input_override.has("steer"):
		steer = clampf(float(input_override["steer"]), -1.0, 1.0)

	var accel := base_accel
	if nitro_active:
		accel *= 1.85
	apply_arcade_forces(dt, throttle, brake, steer, GRIP, max_speed, accel)
