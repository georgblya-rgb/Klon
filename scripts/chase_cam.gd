class_name ChaseCam
extends Node3D
## Камера погони (скилл camera-systems): собственная ветвь (не потомок машины),
## сглаживание 1-exp(-rate*dt) — независимо от FPS, следование ПОСЛЕ физики по
## интерполированному трансформу (physics_interpolation включён в project.godot),
## hard-cut при respawn (без «пружины» через всю трассу), FOV-кик на нитро.

const FOLLOW_RATE := 7.0
const LOOK_RATE := 9.0
const OFFSET := Vector3(0.0, 2.7, 7.6)  # позиция камеры относительно машины (+Z — сзади)
const BASE_FOV := 66.0
const NITRO_FOV := 74.0

var target: BaseCar = null
var _cam: Camera3D = null
var _look_at := Vector3.ZERO
var _cut_pending := false


func _ready() -> void:
	_cam = Camera3D.new()
	_cam.name = "Camera3D"
	_cam.fov = BASE_FOV
	_cam.current = true
	add_child(_cam)


func set_target(car: BaseCar) -> void:
	target = car
	_snap_now()


func _snap_now() -> void:
	if target == null:
		return
	var tf := target.get_global_transform_interpolated()
	global_position = tf.origin + tf.basis * OFFSET
	_look_at = tf.origin + (-tf.basis.z) * 6.0 + Vector3.UP * 1.4
	_cam.fov = NITRO_FOV if target.nitro_active else BASE_FOV
	_cut_pending = false


## Вызывается при respawn — мгновенный возврат без сглаживания.
func hard_cut() -> void:
	_cut_pending = true


func _process(dt: float) -> void:
	if target == null or _cam == null:
		return
	if _cut_pending:
		_snap_now()
		return
	var tf := target.get_global_transform_interpolated()
	var desired_pos: Vector3 = tf.origin + tf.basis * OFFSET
	var desired_look: Vector3 = tf.origin + (-tf.basis.z) * 6.0 + Vector3.UP * 1.4
	var k_pos := 1.0 - exp(-FOLLOW_RATE * dt)
	var k_look := 1.0 - exp(-LOOK_RATE * dt)
	global_position = global_position.lerp(desired_pos, k_pos)
	_look_at = _look_at.lerp(desired_look, k_look)
	_cam.look_at_from_position(global_position, _look_at, Vector3.UP)
	var want_fov: float = NITRO_FOV if target.nitro_active else BASE_FOV
	_cam.fov = lerpf(_cam.fov, want_fov, 1.0 - exp(-5.0 * dt))
