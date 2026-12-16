class_name BaseCar
extends RigidBody3D
## Общая физика/логика машин среза (скилл physics-tuning):
## — все силы и чтение состояния только в _physics_process (фикс. шаг 60 Hz);
## — speed-cap против прохода сквозь стены + continuous_cd у быстрых тел;
## — axis_lock angular X/Z: кузов не переворачивается (плоская трасса), свободен yaw;
## — отслеживание прогресса по сэмплам сплайна: индекс, круг, позиция, сектор;
## — respawn на последний валидный anchor: сброс вертикального импульса и input latch,
##   без засчёта промежуточного финиша (mid-track restart, AA).
## Слои: 1 world, 2 player, 3 rival, 4 traffic.

signal lap_changed(lap: int)
signal finished
signal flags_changed(drift: bool, nitro: bool)
signal crashed(intensity: float)

const ROAD_HALF := 6.0
const OFFROAD_LIMIT := ROAD_HALF + 1.6
const OFFROAD_GRACE := 2.5
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_RIVAL := 4
const LAYER_TRAFFIC := 8

var track: Track = null
var car_id: String = ""
var lap: int = 0
var sample_idx: int = 0
var last_anchor_idx: int = 0
var finished_flag: bool = false
var drift_active: bool = false
var nitro_active: bool = false
var nitro_left_s: float = 0.0
var nitro_cooldown_s: float = 0.0
## Визуальные пламени нитро (CarBody.build); toggle по nitro_active (AD-6).
var nitro_flame: Node3D = null
var _offroad_s: float = 0.0
var _anchor_timer_s: float = 0.0
var _wrap_armed: bool = true
var _prev_drift: bool = false

## Для тестов: переопределяет ввод (throttle, brake: 0..1; steer: -1..1; nitro_edge: bool).
var input_override: Dictionary = {}


func setup_car(p_track: Track, p_id: String, paint: Color, hero: bool, p_visuals: Dictionary = {}) -> void:
	track = p_track
	car_id = p_id
	mass = 1250.0
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.3, 0.0)
	continuous_cd = true
	# Контакты для звука столкновений (Часть16.2): сила удара по Δv.
	contact_monitor = true
	max_contacts_reported = 4
	body_entered.connect(_on_contact_body)
	# Гоночные тела не засыпают: спящий RigidBody игнорирует apply_central_force,
	# и стартующая с сетки машина оставалась стоять навсегда.
	can_sleep = false
	axis_lock_angular_x = true
	axis_lock_angular_z = true
	angular_damp = 2.0
	linear_damp = 0.02
	var pm := PhysicsMaterial.new()
	# Контактное трение выключено: сцепление в поворотах и торможение дают
	# аркадные силы (grip/brake в apply_arcade_forces). Трение 0.85×g≈8.3 м/с²
	# почти полностью гасило тягу (accel 9/7.5) — машины не разгонялись.
	pm.friction = 0.0
	pm.bounce = 0.0
	physics_material_override = pm
	if hero:
		collision_layer = LAYER_PLAYER
	elif p_id.begins_with("rival"):
		collision_layer = LAYER_RIVAL
	else:
		collision_layer = LAYER_TRAFFIC
	collision_mask = LAYER_WORLD | LAYER_PLAYER | LAYER_RIVAL | LAYER_TRAFFIC

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CarBody.BODY_W, 1.05, CarBody.BODY_L)
	shape.shape = box
	shape.position = Vector3(0, 0.55, 0)
	add_child(shape)

	var visuals := Node3D.new()
	visuals.name = "Visuals"
	add_child(visuals)
	CarBody.build(visuals, paint, hero, p_visuals)
	# Пламени нитро (создаёт CarBody) — для toggle в tick_nitro.
	nitro_flame = visuals.get_node_or_null("NitroFlames") as Node3D


func forward_vec() -> Vector3:
	var f := -global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.001 else Vector3.FORWARD


func right_vec() -> Vector3:
	var r := global_transform.basis.x
	r.y = 0.0
	return r.normalized() if r.length_squared() > 0.001 else Vector3.RIGHT


func speed_ms() -> float:
	return Vector3(linear_velocity.x, 0.0, linear_velocity.z).length()


func speed_kmh() -> float:
	return speed_ms() * 3.6


func progress_fraction() -> float:
	if track == null or track.sample_count() == 0:
		return 0.0
	return float(sample_idx) / float(track.sample_count())


func race_progress() -> float:
	return float(lap) + progress_fraction()


func reset_for_grid(pos: Vector3, yaw_deg: float, idx: int) -> void:
	global_position = pos
	rotation_degrees = Vector3(0, yaw_deg, 0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	sample_idx = idx
	last_anchor_idx = idx
	lap = 0
	finished_flag = false
	_offroad_s = 0.0
	nitro_left_s = 0.0
	_wrap_armed = true


## Mid-track restart: последний допустимый anchor, сброс импульсов и input latch.
func respawn_at_anchor() -> void:
	if track == null:
		return
	var idx := last_anchor_idx
	var p: Vector3 = track.point_at(idx)
	var t: Vector3 = track.tangent_at(idx)
	global_position = p + Vector3(0, 0.6, 0)
	rotation_degrees = Vector3(0, rad_to_deg(atan2(-t.x, -t.z)), 0)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	nitro_left_s = 0.0
	_offroad_s = 0.0
	reset_physics_interpolation()
	# Латч ввода сброшен; промежуточный финиш не засчитывается до повторного
	# прохождения стартового окна вперёд.
	_wrap_armed = false


func _update_track_state(dt: float) -> void:
	if track == null or track.sample_count() == 0:
		return
	var prev := sample_idx
	sample_idx = track.nearest_sample(global_position, sample_idx, 12)
	var n := track.sample_count()
	if _wrap_armed:
		if prev >= int(n * 0.9) and sample_idx <= int(n * 0.1) and linear_velocity.dot(forward_vec()) > 2.0:
			lap += 1
			lap_changed.emit(lap)
			_wrap_armed = false
	elif sample_idx > int(n * 0.3):
		_wrap_armed = true
	if prev <= int(n * 0.1) and sample_idx >= int(n * 0.9):
		lap = maxi(lap - 1, 0)

	_anchor_timer_s += dt
	if _anchor_timer_s >= 0.5:
		_anchor_timer_s = 0.0
		if track.distance_to_center(global_position, sample_idx) <= ROAD_HALF:
			last_anchor_idx = sample_idx

	var off_dist := track.distance_to_center(global_position, sample_idx)
	if off_dist > OFFROAD_LIMIT:
		_offroad_s += dt
		if _offroad_s >= OFFROAD_GRACE:
			respawn_at_anchor()
	else:
		_offroad_s = 0.0


## Общая аркадная модель: тяга вперёд, боковое сцепление, руль через yaw,
## дрифт — снижение сцепа при торможении на скорости (Drift независим от Nitro).
func apply_arcade_forces(dt: float, throttle: float, brake: float, steer: float, grip: float, max_speed: float, accel: float) -> void:
	var fwd := forward_vec()
	var rgt := right_vec()
	var v := linear_velocity
	var v_fwd: float = v.dot(fwd)
	var v_lat: float = v.dot(rgt)

	var force := Vector3.ZERO
	# Нитро толкает и без газа (drive floor 0.55); при газе — без изменений.
	var drive := throttle
	if nitro_active:
		drive = maxf(drive, 0.55)
	if drive > 0.0:
		force += fwd * (drive * accel * mass)
	if brake > 0.0:
		var dir: float = -signf(v_fwd) if absf(v_fwd) > 0.4 else -1.0
		force += fwd * (dir * brake * 12.0 * mass)
	# Квадратичное аэродинамическое сопротивление (потолок скорости ~50 м/с при accel 9).
	force += -fwd * (v_fwd * absf(v_fwd) * 0.0035 * mass)
	force += -v * (0.06 * mass)

	var grip_eff := grip
	drift_active = false
	if brake > 0.3 and absf(steer) > 0.55 and absf(v_fwd) > 11.0:
		grip_eff = grip * 0.28
		drift_active = true
	force += -rgt * (v_lat * grip_eff * mass)
	apply_central_force(force)

	var speed_fade := clampf(1.0 - absf(v_fwd) / 85.0, 0.4, 1.0)
	var dir_sign: float = 1.0 if v_fwd >= -0.5 else -1.0
	# Знак руля (аппаратная проверка беты): steer +1 = вправо, а положительный
	# yaw в Godot (+Y вверх, правило правой руки) — поворот ВЛЕВО, поэтому
	# минус. Правка здесь одна чинит все схемы разом: стрелки/клавиши/◀▶/
	# геймпад/слайдер и ИИ-соперников (atan2 даёт + при цели справа).
	var desired_yaw: float = -steer * 1.9 * speed_fade * dir_sign * (0.55 + 0.45 * clampf(absf(v_fwd) / 14.0, 0.0, 1.0))
	angular_velocity.y = move_toward(angular_velocity.y, desired_yaw, 7.0 * dt)

	var cap := max_speed
	if nitro_active:
		cap *= 1.35
	var hspeed := Vector3(linear_velocity.x, 0.0, linear_velocity.z)
	if hspeed.length() > cap:
		linear_velocity = hspeed.normalized() * cap + Vector3(0.0, linear_velocity.y, 0.0)

	if drift_active != _prev_drift:
		_prev_drift = drift_active
		flags_changed.emit(drift_active, nitro_active)


# held: кнопка удерживается — активация по готовности (кулдаун + окно буста).
# Истечение буста: nitro_left_s убывает каждый шаг (раньше не убывал вовсе — дефект A).
func tick_nitro(dt: float, held: bool) -> void:
	if nitro_cooldown_s > 0.0:
		nitro_cooldown_s -= dt
	if nitro_left_s > 0.0:
		nitro_left_s = maxf(nitro_left_s - dt, 0.0)
	if held and nitro_cooldown_s <= 0.0 and nitro_left_s <= 0.0:
		nitro_left_s = 2.0
		nitro_cooldown_s = 4.5
	var was := nitro_active
	nitro_active = nitro_left_s > 0.0
	if was != nitro_active:
		if nitro_flame != null:
			nitro_flame.visible = nitro_active
		flags_changed.emit(drift_active, nitro_active)


var _prev_contact_vel := Vector3.ZERO


func _on_contact_body(_body: Node) -> void:
	var dv := (_prev_contact_vel - linear_velocity).length()
	if dv > 5.0:
		crashed.emit(clampf(dv / 30.0, 0.15, 1.0))


func _physics_process(dt: float) -> void:
	_prev_contact_vel = linear_velocity
	if track == null:
		return
	_update_track_state(dt)
	if finished_flag:
		return
	tick_nitro(dt, _consume_nitro_edge())


func _consume_nitro_edge() -> bool:
	return false


func mark_finished() -> void:
	if finished_flag:
		return
	finished_flag = true
	finished.emit()
