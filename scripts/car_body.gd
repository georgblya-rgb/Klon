class_name CarBody
extends RefCounted
## Процедурный ОРИГИНАЛЬНЫЙ кузов среза (AB.1): собственный силуэт — клиновидный
## трёхдверный хэтчбек с длинным капотом, кабиной, сдвинутой назад, тонкой оптикой.
## Никаких чужих моделей/мешей — только примитивы Godot. Материалы раздельные:
## краска (металлик + низкая шероховатость ≈ лак), стекло, резина, хром, оптика.
## Документация силуэта: Docs/Design/car-slice.md.

const BODY_W := 1.86
const BODY_H := 0.62
const BODY_L := 4.35
const WHEEL_R := 0.335


static func make_paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.55
	m.metallic_specular = 0.9
	m.roughness = 0.22  # «лак»: отражения вдоль кривизны (AA.3, в бюджете mobile)
	return m


static func _mat(albedo: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rough
	m.metallic = metal
	return m


static func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color * 0.35
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	m.roughness = 0.4
	return m


static func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	return mi


static func _place(node: Node3D, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	node.position = pos
	node.rotation_degrees = rot_deg


## Собирает визуальный кузов под parent (без коллизии — её добавляет BaseCar).
static func build(parent: Node3D, paint: Color, hero_lights: bool = true, visuals: Dictionary = {}) -> void:
	var paint_mat := make_paint(paint)
	var trim := _mat(Color(0.06, 0.06, 0.07), 0.75)
	var glass := _mat(Color(0.03, 0.05, 0.07), 0.08, 0.2)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color.a = 0.72
	var tire := _mat(Color(0.03, 0.03, 0.03), 0.95)
	var chrome := _mat(Color(0.75, 0.77, 0.8), 0.15, 1.0)

	# Основной корпус: клин (перед ниже и уже) — собираем из трёх секций.
	var nose := _box(Vector3(BODY_W * 0.88, BODY_H * 0.78, 1.15), paint_mat)
	_place(nose, Vector3(0, 0.46, -BODY_L * 0.5 + 0.58), Vector3(-4.5, 0, 0))
	parent.add_child(nose)

	var mid := _box(Vector3(BODY_W, BODY_H, 2.1), paint_mat)
	_place(mid, Vector3(0, 0.5, -0.15))
	parent.add_child(mid)

	var tail := _box(Vector3(BODY_W * 0.96, BODY_H * 1.06, 1.0), paint_mat)
	_place(tail, Vector3(0, 0.54, BODY_L * 0.5 - 0.52), Vector3(6.0, 0, 0))
	parent.add_child(tail)

	# Кабина: сдвинута назад, с наклонным лобовым (клин вида сбоку).
	var cabin := _box(Vector3(BODY_W * 0.82, 0.5, 1.55), glass)
	_place(cabin, Vector3(0, 0.99, 0.42), Vector3(-7.0, 0, 0))
	parent.add_child(cabin)
	var roof := _box(Vector3(BODY_W * 0.78, 0.09, 1.15), paint_mat)
	_place(roof, Vector3(0, 1.24, 0.52))
	parent.add_child(roof)

	# Спойлер-утиный хвост (оригинальная деталь силуэта).
	var ducktail := _box(Vector3(BODY_W * 0.9, 0.07, 0.3), paint_mat)
	_place(ducktail, Vector3(0, 0.92, BODY_L * 0.5 - 0.18), Vector3(9.0, 0, 0))
	parent.add_child(ducktail)

	# Передний сплиттер и решётка.
	var splitter := _box(Vector3(BODY_W * 0.94, 0.09, 0.36), trim)
	_place(splitter, Vector3(0, 0.2, -BODY_L * 0.5 + 0.1))
	parent.add_child(splitter)
	var grille := _box(Vector3(BODY_W * 0.6, 0.18, 0.06), trim)
	_place(grille, Vector3(0, 0.4, -BODY_L * 0.5 + 0.02))
	parent.add_child(grille)

	# Оптика: тонкие вертикальные секции (своя световая подпись, AB.1).
	var light_mat := _emissive(Color(1.0, 0.92, 0.75), 2.4 if hero_lights else 1.6)
	var stop_mat := _emissive(Color(1.0, 0.12, 0.08), 2.2)
	for side: float in [-1.0, 1.0]:
		var hl := _box(Vector3(0.1, 0.14, 0.07), light_mat)
		_place(hl, Vector3(side * BODY_W * 0.36, 0.52, -BODY_L * 0.5 + 0.04))
		parent.add_child(hl)
	var tailbar := _box(Vector3(BODY_W * 0.8, 0.07, 0.06), stop_mat)
	_place(tailbar, Vector3(0, 0.66, BODY_L * 0.5 - 0.02))
	parent.add_child(tailbar)

	# Пламени нитро на выхлопе (unshaded emissive) — визуальный отклик (AD-6).
	# Хвост = +Z (стоп-сигналы на BODY_L*0.5, камера ChaseCam «+Z — сзади»);
	# конус tip (+Z) наружу за бампер, toggle — BaseCar.tick_nitro по nitro_active.
	var flames := Node3D.new()
	flames.name = "NitroFlames"
	flames.visible = false
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.6, 0.15)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color(1.0, 0.45, 0.05)
	flame_mat.emission_energy_multiplier = 4.0
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for side2: float in [-0.4, 0.4]:
		var cone := CylinderMesh.new()
		cone.top_radius = 0.03
		cone.bottom_radius = 0.16
		cone.height = 0.9
		cone.material = flame_mat
		var fmi := MeshInstance3D.new()
		fmi.mesh = cone
		_place(fmi, Vector3(side2, 0.5, 2.6), Vector3(90.0, 0.0, 0.0))
		fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.add_child(fmi)
	parent.add_child(flames)
	if parent is BaseCar:
		(parent as BaseCar).nitro_flame = flames

	# Зеркала.
	for side: float in [-1.0, 1.0]:
		var mirror := _box(Vector3(0.22, 0.09, 0.12), paint_mat)
		_place(mirror, Vector3(side * (BODY_W * 0.5 + 0.08), 0.9, -0.35))
		parent.add_child(mirror)

	# Колёса: резина + диск (хром-диск у героя, матовый у прочих).
	var disc_mat := chrome if hero_lights else _mat(Color(0.5, 0.5, 0.52), 0.35, 0.8)
	var disc_idx := int(visuals.get("disc", 0))
	if disc_idx > 0 and disc_idx < Tuning.DISC_COLORS.size():
		disc_mat = _mat(Color.html(str(Tuning.DISC_COLORS[disc_idx])), 0.2, 0.9)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var wheel := Node3D.new()
			wheel.name = "Wheel"
			var tyre := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = WHEEL_R
			cyl.bottom_radius = WHEEL_R
			cyl.height = 0.26
			tyre.mesh = cyl
			tyre.material_override = tire
			tyre.rotation_degrees = Vector3(0, 0, 90)
			wheel.add_child(tyre)
			var disc := MeshInstance3D.new()
			var dmesh := CylinderMesh.new()
			dmesh.top_radius = WHEEL_R * 0.62
			dmesh.bottom_radius = WHEEL_R * 0.62
			dmesh.height = 0.27
			disc.mesh = dmesh
			disc.material_override = disc_mat
			disc.rotation_degrees = Vector3(0, 0, 90)
			wheel.add_child(disc)
			_place(wheel, Vector3(x * (BODY_W * 0.5 - 0.06), WHEEL_R, z * 1.32))
			parent.add_child(wheel)

	# Визуал (Часть13): тонировка стёкол, спойлер, неон-подсветка.
	if bool(visuals.get("tint", false)):
		glass.albedo_color = Color(0.02, 0.02, 0.03, 0.94)
	if bool(visuals.get("spoiler", false)):
		var wing := _box(Vector3(BODY_W * 0.92, 0.07, 0.24), trim)
		_place(wing, Vector3(0, 1.06, BODY_L * 0.5 - 0.12))
		parent.add_child(wing)
		for side: float in [-1.0, 1.0]:
			var strut := _box(Vector3(0.07, 0.3, 0.1), trim)
			_place(strut, Vector3(side * BODY_W * 0.3, 0.88, BODY_L * 0.5 - 0.12))
			parent.add_child(strut)
	if bool(visuals.get("neon", false)):
		var glow := OmniLight3D.new()
		glow.light_color = Color.html(str(visuals.get("neonColor", "#22d3ee")))
		glow.light_energy = 2.4
		glow.omni_range = 5.5
		glow.position = Vector3(0, 0.15, 0)
		parent.add_child(glow)
