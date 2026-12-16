class_name Track
extends Node3D
## Трасса среза «Соляные Ворота» (вымышленный прибрежный город): закрытый сплайн
## с собственным планом кварталов (AB.1), мокрое ночное полотно (wet_road.gdshader),
## стены-коллайдеры, фонари (в бюджете: без теней у точечных), известняковые фасады,
## световые вывески (emissive), стартовые ворота, 3 сектора + подсказка поворота.

const SAMPLES := 480
const ROAD_W := 12.0
const WALL_EVERY := 10  # каждые 10 сэмплов (~13 м) — сегмент стены

## Часть 14: 6 трасс. Данные — имя/тип/сложность/спековая длина/погода;
## геометрия среза — компактные кольца (масштаб арены), повороты <= 50°.
const VARIANTS: Array[Dictionary] = [
	{"id": "salt_arch", "name": "Соляная арка", "type": "Спринт + Циркулярная",
		"difficulty": "Легко", "lengthM": 2400, "weather": "ночь, туман"},
	{"id": "anchor_docks", "name": "Якорные доки", "type": "Дрифт",
		"difficulty": "Средне", "lengthM": 1800, "weather": "закат, ясно"},
	{"id": "wind_viaduct", "name": "Ветряной виадук", "type": "Спринт",
		"difficulty": "Средне", "lengthM": 3500, "weather": "ночь, дождь"},
	{"id": "stone_ring", "name": "Каменное кольцо", "type": "Циркулярная, Время на круг",
		"difficulty": "Сложно", "lengthM": 1500, "weather": "ночь, ясно"},
	{"id": "tidal_tunnel", "name": "Приливный тоннель", "type": "Дрэг + Спринт",
		"difficulty": "Легко", "lengthM": 2000, "weather": "ночь, неон"},
	{"id": "ochre_escarp", "name": "Охровый уступ", "type": "Спринт, Дрифт",
		"difficulty": "Средне", "lengthM": 2800, "weather": "закат, пыль"},
]

var variant_idx := 0

var _curve := Curve3D.new()
var _pts: PackedVector3Array = PackedVector3Array()
var _tans: PackedVector3Array = PackedVector3Array()
var _rights: PackedVector3Array = PackedVector3Array()
var _dists: PackedFloat32Array = PackedFloat32Array()
var _samples: PackedVector3Array = PackedVector3Array()
var _road_len: float = 0.0


static func variant_points(idx: int) -> Array[Vector2]:
	var i: int = clampi(idx, 0, VARIANTS.size() - 1)
	if i == 0:
		return [
			Vector2(0, 0), Vector2(39, -10), Vector2(78, -39), Vector2(98, -78),
			Vector2(91, -124), Vector2(59, -153), Vector2(13, -156), Vector2(-33, -146),
			Vector2(-72, -124), Vector2(-101, -91), Vector2(-111, -52), Vector2(-101, -16),
			Vector2(-78, 10), Vector2(-46, 23), Vector2(-20, 18),
		]
	if i == 1:  # Якорные доки: широкий дрифт-овал (повороты <= 43°)
		return [
			Vector2(0, 0), Vector2(-16.4, 22.5), Vector2(-47.9, 33.8),
			Vector2(-85.9, 30.8), Vector2(-120.3, 14.4), Vector2(-141.9, -11.1),
			Vector2(-144.9, -38.8), Vector2(-128.5, -61.3), Vector2(-97, -72.6),
			Vector2(-59, -69.6), Vector2(-24.6, -53.2), Vector2(-3, -27.7),
		]
	if i == 2:  # Ветряной виадук: вытянутое шоссе (<= 50°)
		return [
			Vector2(0, 0), Vector2(-7.5, 25.1), Vector2(-35, 48.3),
			Vector2(-77.2, 65), Vector2(-125.7, 71.8), Vector2(-170.9, 67.4),
			Vector2(-203.8, 52.7), Vector2(-217.9, 30.6), Vector2(-210.4, 5.5),
			Vector2(-182.8, -17.7), Vector2(-140.6, -34.4), Vector2(-92.2, -41.2),
			Vector2(-47, -36.8), Vector2(-14.1, -22.1),
		]
	if i == 3:  # Каменное кольцо: компактное (<= 40°)
		return [
			Vector2(0, 0), Vector2(-15, 11.9), Vector2(-36.9, 13.7),
			Vector2(-59.8, 5.1), Vector2(-77.6, -11.7), Vector2(-85.5, -32.2),
			Vector2(-81.4, -50.9), Vector2(-66.4, -62.7), Vector2(-44.5, -64.6),
			Vector2(-21.6, -56), Vector2(-3.8, -39.2), Vector2(4.1, -18.7),
		]
	if i == 4:  # Приливный тоннель: вытянутое кольцо (<= 49°)
		return [
			Vector2(0, 0), Vector2(-11.7, 21.8), Vector2(-41.1, 37.9),
			Vector2(-82.6, 45), Vector2(-127.9, 41.9), Vector2(-168, 29),
			Vector2(-195, 9), Vector2(-203.5, -14.2), Vector2(-191.9, -36),
			Vector2(-162.4, -52.1), Vector2(-120.9, -59.3), Vector2(-75.6, -56.1),
			Vector2(-35.5, -43.2), Vector2(-8.5, -23.2),
		]
	# Охровый уступ: серпантин-кольцо (<= 35°)
	return [
		Vector2(0, 0), Vector2(3, 24.3), Vector2(-7.6, 49.6),
		Vector2(-29.7, 70.9), Vector2(-59, 83.9), Vector2(-89.6, 86.1),
		Vector2(-115.5, 77.1), Vector2(-131.6, 58.6), Vector2(-134.6, 34.3),
		Vector2(-124, 9), Vector2(-101.8, -12.3), Vector2(-72.6, -25.3),
		Vector2(-41.9, -27.5), Vector2(-16, -18.5),
	]


func _ready() -> void:
	_build_curve()
	_bake_samples()
	_build_road()
	_build_floor_and_walls()
	_build_decor()


# --- Геометрия -------------------------------------------------------------

func _build_curve() -> void:
	# Собственный план: овальное с хвостовым «шиканом» и прямой у старта.
	# Гладкое кольцо: все повороты <= 39°, замыкание без зигзага.
	# Прежние точки давали угол 154° на старте (ветка (0,0)->(2,-45) против
	# прихода с (-25,-58)) — тангенсы у замыкания вели вбок: стены и сетка
	# стартов поперёк дороги, соперников выворачивало в стену.
	var raw := variant_points(variant_idx)
	var n := raw.size()
	for i in n:
		var prev: Vector2 = raw[(i - 1 + n) % n]
		var next: Vector2 = raw[(i + 1) % n]
		# Ручки Catmull-Rom как кубическая кривая Безье: (next-prev)/6.
		# Множитель 0.5 давал ручки в 3x длиннее — перелёты у стартового угла,
		# ломаные тангенсы у замыкания → стены и сетка стартов поперёк дороги.
		var t3 := Vector3(next.x - prev.x, 0.0, next.y - prev.y) * (1.0 / 6.0)
		var p := Vector3(raw[i].x, 0.0, raw[i].y)
		_curve.add_point(p, -t3, t3)
	_curve.closed = true


func _bake_samples() -> void:
	var total := _curve.get_baked_length()
	_road_len = total
	var up := Vector3.UP
	for i in SAMPLES:
		var t := float(i) / float(SAMPLES)
		var pos: Vector3 = _curve.sample_baked(t * total, true)
		# Тангенс — численная производная (надёжнее, чем up_vector):
		var t2: float = (float(i) + 0.5) / float(SAMPLES)
		var pos2: Vector3 = _curve.sample_baked(minf(t2 * total, total - 0.01), true)
		var tan: Vector3 = pos2 - pos
		if tan.length_squared() < 0.000001:
			tan = Vector3.FORWARD
		tan.y = 0.0
		tan = tan.normalized()
		_samples.append(pos)
		_tans.append(tan)
		_rights.append(tan.cross(up).normalized())
		_dists.append(t * total)
	# Первый сэмпл — производная по замыканию (переход 0.999→0.001):
	var first: Vector3 = _samples[0]
	var wrap: Vector3 = (_samples[1] - _samples[SAMPLES - 1]).normalized()
	_tans[0] = wrap
	_rights[0] = wrap.cross(up).normalized()


func sample_count() -> int:
	return _samples.size()


func point_at(idx: int) -> Vector3:
	return _samples[clampi(idx, 0, _samples.size() - 1)]


func tangent_at(idx: int) -> Vector3:
	return _tans[clampi(idx, 0, _tans.size() - 1)]


func right_at(idx: int) -> Vector3:
	return _rights[clampi(idx, 0, _rights.size() - 1)]


func distance_along(idx: int) -> float:
	return _dists[clampi(idx, 0, _dists.size() - 1)]


func road_length() -> float:
	return _road_len


## Индекс ближайшего сэмпла в окне вокруг подсказки (дёшево, стабильно на сплайне).
func nearest_sample(pos: Vector3, hint: int, window: int) -> int:
	var n := _samples.size()
	if n == 0:
		return 0
	var best := hint
	var best_d := INF
	for o in range(-window, window + 1):
		var idx: int = ((hint + o) % n + n) % n
		var d: float = _flat_dist2(pos, _samples[idx])
		if d < best_d:
			best_d = d
			best = idx
	return best


## Дистанция до оси полотна (по текущей подсказке).
func distance_to_center(pos: Vector3, hint: int = -1) -> float:
	if _samples.is_empty():
		return 0.0
	var idx: int = nearest_sample(pos, hint if hint >= 0 else 0, 14 if hint >= 0 else _samples.size())
	return sqrt(_flat_dist2(pos, _samples[idx]))


func _flat_dist2(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return dx * dx + dz * dz


## Сектор 0..2 по индексу.
func sector_of(idx: int) -> int:
	return clampi(int(float(idx) / float(_samples.size()) * 3.0), 0, 2)


## Информация для блока «следующий сектор»: индекс и поворот впереди на ~40 м.
func next_sector_info(idx: int) -> Dictionary:
	var n := _samples.size()
	var ahead := (idx + int(n * 0.08)) % n
	var sec := sector_of(ahead)
	var t0 := _tans[idx]
	var t1 := _tans[(idx + int(n * 0.05)) % n]
	var cross := t0.cross(t1).y
	var turn := "ПРЯМО"
	if cross > 0.02:
		turn = "ВПРАВО"
	elif cross < -0.02:
		turn = "ВЛЕВО"
	return {"sector": sec + 1, "turn": turn}


## Трансформация для сетки стартов: позиция + yaw по тангенсу.
func grid_transform(idx: int, lane: float) -> Dictionary:
	var i := ((idx % _samples.size()) + _samples.size()) % _samples.size()
	var p: Vector3 = _samples[i] + _rights[i] * lane + Vector3(0, 0.55, 0)
	var yaw := rad_to_deg(atan2(-_tans[i].x, -_tans[i].z))
	return {"pos": p, "yaw": yaw, "idx": i}


# --- Построение -------------------------------------------------------------

func _build_road() -> void:
	var half := ROAD_W * 0.5
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var n := _samples.size()
	var y := 0.02
	for i in n:
		var p: Vector3 = _samples[i]
		var r: Vector3 = _rights[i]
		var u: float = _dists[i] / 6.0
		verts.append(p - r * half + Vector3(0, y, 0))
		uvs.append(Vector2(u, 0.0))
		verts.append(p + r * half + Vector3(0, y, 0))
		uvs.append(Vector2(u, 1.0))
		var b := i * 2
		if i == n - 1:
			# Замыкание: последняя пара соединяется с первой (вершины 0 и 1).
			indices.append_array(PackedInt32Array([b, b + 1, 1, b, 1, 0]))
		else:
			indices.append_array(PackedInt32Array([b, b + 1, b + 3, b, b + 3, b + 2]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Road"
	mi.mesh = mesh
	var shader := load("res://fx/wet_road.gdshader") as Shader
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mi.material_override = mat
	add_child(mi)


func _build_floor_and_walls() -> void:
	# Пол: одна коробка под всей трассой.
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.collision_layer = 1
	floor_body.collision_mask = 0
	var min_x := INF
	var max_x := -INF
	var min_z := INF
	var max_z := -INF
	for p in _samples:
		min_x = minf(min_x, p.x)
		max_x = maxf(max_x, p.x)
		min_z = minf(min_z, p.z)
		max_z = maxf(max_z, p.z)
	var pad := ROAD_W
	var floor_shape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3((max_x - min_x) + pad * 2.0, 1.0, (max_z - min_z) + pad * 2.0)
	floor_shape.shape = fbox
	floor_shape.position = Vector3((min_x + max_x) * 0.5, -0.5, (min_z + max_z) * 0.5)
	floor_body.add_child(floor_shape)
	# Визуальный асфальт вне полотна (тёмная обочина).
	var ground := MeshInstance3D.new()
	var gmesh := BoxMesh.new()
	gmesh.size = Vector3((max_x - min_x) + pad * 2.0, 0.1, (max_z - min_z) + pad * 2.0)
	ground.mesh = gmesh
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.035, 0.04, 0.045)
	gmat.roughness = 0.95
	ground.material_override = gmat
	ground.position = Vector3((min_x + max_x) * 0.5, -0.06, (min_z + max_z) * 0.5)
	floor_body.add_child(ground)
	add_child(floor_body)

	# Стены: сегменты-коробки вдоль обоих краёв (единый StaticBody3D).
	var walls := StaticBody3D.new()
	walls.name = "Walls"
	walls.collision_layer = 1
	walls.collision_mask = 0
	var n := _samples.size()
	var i := 0
	while i < n:
		var i2 := (i + WALL_EVERY) % n
		for side: float in [-1.0, 1.0]:
			var a: Vector3 = _samples[i] + _rights[i] * (half_w() + 0.45) * side
			var b: Vector3 = _samples[i2] + _rights[i2] * (half_w() + 0.45) * side
			var mid := (a + b) * 0.5
			var seg := (b - a)
			var seg_len := seg.length()
			if seg_len < 0.01:
				continue
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.8, 1.1, seg_len + 0.6)
			cs.shape = box
			cs.position = Vector3(mid.x, 0.55, mid.z)
			var yaw := rad_to_deg(atan2(-seg.x, -seg.z))
			cs.rotation_degrees = Vector3(0, yaw, 0)
			walls.add_child(cs)
			# Визуальная панель стены.
			var vis := MeshInstance3D.new()
			var vmesh := BoxMesh.new()
			vmesh.size = Vector3(0.5, 0.9, seg_len + 0.6)
			vis.mesh = vmesh
			var vmat := StandardMaterial3D.new()
			vmat.albedo_color = Color(0.24, 0.25, 0.27)
			vmat.roughness = 0.7
			vis.material_override = vmat
			vis.position = Vector3(mid.x, 0.5, mid.z)
			vis.rotation_degrees = Vector3(0, yaw, 0)
			walls.add_child(vis)
		i += WALL_EVERY
	add_child(walls)


func half_w() -> float:
	return ROAD_W * 0.5


func _build_decor() -> void:
	# Стартовые ворота (оригинальные: порталы ливневой системы — арка из двух пилонов).
	var start_pos: Vector3 = point_at(0)
	var right: Vector3 = right_at(0)
	for side: float in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.9, 5.0, 0.9)
		pillar.mesh = pmesh
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.78, 0.76, 0.7)  # известняк
		pillar.material_override = pmat
		pillar.position = start_pos + right * (half_w() + 1.4) * side + Vector3(0, 2.5, 0)
		add_child(pillar)
	var banner := MeshInstance3D.new()
	var bmesh := BoxMesh.new()
	bmesh.size = Vector3(ROAD_W + 3.6, 0.7, 0.3)
	banner.mesh = bmesh
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(0.05, 0.05, 0.06)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.84, 0.2)
	bmat.emission_energy_multiplier = 1.6
	banner.material_override = bmat
	banner.position = start_pos + Vector3(0, 4.6, 0)
	banner.rotation_degrees = Vector3(0, rad_to_deg(atan2(-tangent_at(0).x, -tangent_at(0).z)), 0)
	add_child(banner)

	# Фасады кварталов и вывески (световые якоря города AB.1).
	var n := _samples.size()
	var building_i := 0
	var i := 20
	while i < n:
		var side: float = -1.0 if building_i % 2 == 0 else 1.0
		var p: Vector3 = _samples[i] + _rights[i] * (half_w() + 7.0) * side
		var h := 7.0 + float((building_i * 37) % 11)
		var w := 9.0 + float((building_i * 13) % 7)
		var building := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w, h, 10.0)
		building.mesh = bm
		var bmat2 := StandardMaterial3D.new()
		var shade := 0.5 + float((building_i * 17) % 10) * 0.02
		bmat2.albedo_color = Color(shade, shade * 0.96, shade * 0.86)  # известняковый фасад
		bmat2.roughness = 0.9
		building.material_override = bmat2
		building.position = p + Vector3(0, h * 0.5, 0)
		building.rotation_degrees = Vector3(0, rad_to_deg(atan2(-tangent_at(i).x, -tangent_at(i).z)), 0)
		add_child(building)
		# Вывеска: холодный зелёно-синий у воды / бело-янтарная — чередование.
		if building_i % 3 == 0:
			var sign_mesh := MeshInstance3D.new()
			var sm := BoxMesh.new()
			# Тонкая грань — поперёк трассы: вывеска стоит на фасаде лицом к дороге.
			sm.size = Vector3(0.15, 0.9, w * 0.6)
			sign_mesh.mesh = sm
			var smat := StandardMaterial3D.new()
			smat.albedo_color = Color(0.02, 0.03, 0.04)
			smat.emission_enabled = true
			if (building_i / 3) % 2 == 0:
				smat.emission = Color(0.2, 0.85, 0.8)
			else:
				smat.emission = Color(1.0, 0.8, 0.3)
			smat.emission_energy_multiplier = 2.6
			sign_mesh.material_override = smat
			var tangent := tangent_at(i)
			var normal := Vector3(-tangent.z, 0.0, tangent.x) * -side
			sign_mesh.position = p + normal * 5.2 + Vector3(0, h * 0.6, 0)
			sign_mesh.rotation_degrees = building.rotation_degrees
			add_child(sign_mesh)
		building_i += 1
		i += 24

	# Фонари: каждый 40-й сэмпл, освещение только у каждого второго (бюджет mobile).
	var lamp_i := 0
	i = 8
	while i < n:
		var side2: float = 1.0 if lamp_i % 2 == 0 else -1.0
		var lp: Vector3 = _samples[i] + _rights[i] * (half_w() + 1.1) * side2
		var pole := MeshInstance3D.new()
		var polm := CylinderMesh.new()
		polm.top_radius = 0.07
		polm.bottom_radius = 0.1
		polm.height = 5.6
		pole.mesh = polm
		var pmat2 := StandardMaterial3D.new()
		pmat2.albedo_color = Color(0.18, 0.19, 0.2)
		pole.material_override = pmat2
		pole.position = lp + Vector3(0, 2.8, 0)
		add_child(pole)
		var head := MeshInstance3D.new()
		var hm := BoxMesh.new()
		hm.size = Vector3(0.5, 0.16, 0.9)
		head.mesh = hm
		var hmat := StandardMaterial3D.new()
		hmat.albedo_color = Color(0.1, 0.1, 0.1)
		hmat.emission_enabled = true
		hmat.emission = Color(1.0, 0.88, 0.62)
		hmat.emission_energy_multiplier = 3.0
		head.material_override = hmat
		head.position = lp + Vector3(0, 5.5, 0)
		add_child(head)
		if lamp_i % 2 == 0:
			var light := OmniLight3D.new()
			light.light_color = Color(1.0, 0.87, 0.6)
			light.light_energy = 1.6
			light.omni_range = 22.0
			light.shadow_enabled = false  # бюджет: статичное окружение, без теней у точечных
			light.position = lp + Vector3(0, 5.2, 0)
			add_child(light)
		lamp_i += 1
		i += 40
