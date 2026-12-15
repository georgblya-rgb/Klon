class_name AiCar
extends BaseCar
## Соперники (rival) и трафик (traffic): следование по сплайну с боковым смещением
## в полосе, P-регулятор скорости, физика та же аркадная (общая с игроком).
## Прогресс/круги считает BaseCar — позиция в гонке едина для всех машин.

enum Role { RIVAL, TRAFFIC }

var role: Role = Role.RIVAL
var target_speed: float = 40.0
var lane_offset: float = 0.0
var look_ahead: int = 18


func setup_ai(p_track: Track, p_id: String, paint: Color, p_role: Role, p_speed: float, p_lane: float) -> void:
	role = p_role
	target_speed = p_speed
	lane_offset = p_lane
	look_ahead = 18 if p_role == Role.RIVAL else 12
	setup_car(p_track, p_id, paint, p_role == Role.RIVAL)
	linear_damp = 0.05


func _physics_process(dt: float) -> void:
	if track == null:
		return
	_update_track_state(dt)
	if finished_flag:
		return

	var n := track.sample_count()
	var aim_idx := (sample_idx + look_ahead) % n
	var aim: Vector3 = track.point_at(aim_idx) + track.right_at(aim_idx) * lane_offset
	var to_aim := aim - global_position
	to_aim.y = 0.0

	var fwd := forward_vec()
	var rgt := right_vec()
	var steer := 0.0
	if to_aim.length_squared() > 0.25:
		var fwd_d: float = fwd.dot(to_aim.normalized())
		var side: float = rgt.dot(to_aim.normalized())
		steer = clampf(atan2(side, maxf(fwd_d, 0.15)) * 1.6, -1.0, 1.0)

	var speed := speed_ms()
	var throttle := clampf((target_speed - speed) * 0.35, 0.0, 1.0)
	var brake := 0.0
	if speed > target_speed * 1.18:
		throttle = 0.0
		brake = 0.35

	var accel := 7.5 if role == Role.RIVAL else 6.0
	var grip := 6.0 if role == Role.RIVAL else 5.0
	var max_speed := target_speed + 6.0
	apply_arcade_forces(dt, throttle, brake, steer, grip, max_speed, accel)
