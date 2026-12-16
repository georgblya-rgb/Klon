extends SceneTree
## Тесты трассы среза: запечённые сэмплы, nearest/сектора/подсказка поворота,
## сетка стартов, дистанция до оси. Запуск headless.

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	var track := load("res://scripts/track.gd").new() as Track
	root.add_child(track)
	# _ready (построение трассы) отложен до первого кадра в SceneTree-скрипте.
	await physics_frame
	for t: String in [
		"test_samples_baked",
		"test_nearest_sample_window",
		"test_sector_and_turn_hint",
		"test_grid_transform",
		"test_distance_to_center",
		"test_variants_geometry",
	]:
		var result: Variant = call(t, track)
		if result == true:
			passed += 1
			print("PASS ", t)
		else:
			failed += 1
			push_error("FAIL " + t)
	print("Results: %d passed, %d failed" % [passed, failed])
	track.free()
	quit(1 if failed > 0 else 0)


func test_samples_baked(track: Track) -> bool:
	var ok: bool = track.sample_count() == 480
	ok = ok and track.road_length() > 400.0
	var t0: Vector3 = track.tangent_at(0)
	ok = ok and absf(t0.length() - 1.0) < 0.05
	var p0: Vector3 = track.point_at(0)
	var p240: Vector3 = track.point_at(240)
	# Половина петли от старта — точка на противоположном плече (не <30 м).
	ok = ok and p0.distance_to(p240) > 30.0
	if not ok:
		print("  samples: count=", track.sample_count(), " len=", track.road_length(),
			" t0len=", t0.length(), " half_dist=", p0.distance_to(p240))
	return ok


func test_nearest_sample_window(track: Track) -> bool:
	var ok := true
	var target: Vector3 = track.point_at(100) + Vector3(0.4, 0.0, -0.3)
	ok = ok and track.nearest_sample(target, 100, 12) == 100
	# Дальняя подсказка в пределах окна.
	ok = ok and track.nearest_sample(target, 92, 12) == 100
	# Замыкание: позиция на нуле при подсказке в конце.
	var at_zero: Vector3 = track.point_at(0) + Vector3(0.2, 0.0, 0.2)
	ok = ok and track.nearest_sample(at_zero, 479, 12) == 0
	return ok


func test_sector_and_turn_hint(track: Track) -> bool:
	var ok := true
	ok = ok and track.sector_of(0) == 0
	ok = ok and track.sector_of(240) == 1
	ok = ok and track.sector_of(479) == 2
	var info: Dictionary = track.next_sector_info(0)
	ok = ok and int(info["sector"]) in [1, 2, 3]
	ok = ok and str(info["turn"]) in ["ВЛЕВО", "ВПРАВО", "ПРЯМО"]
	var info2: Dictionary = track.next_sector_info(300)
	ok = ok and int(info2["sector"]) in [1, 2, 3]
	return ok


func test_grid_transform(track: Track) -> bool:
	var g: Dictionary = track.grid_transform(10, 2.5)
	var idx := int(g["idx"])
	var pos: Vector3 = g["pos"]
	var yaw: float = g["yaw"]
	var ok: bool = idx == 10
	ok = ok and pos.distance_to(track.point_at(10)) < 6.0
	ok = ok and absf(pos.y - 0.55) < 0.01
	ok = ok and absf(yaw) <= 360.0
	return ok


func test_variants_geometry(_track: Track) -> bool:
	# Часть 14: все 6 трасс — уникальные id, плавность (поворот <= 55°),
	# замкнутое кольцо запекается в сэмплы, длина арены >= 200 м.
	var ok := true
	var ids: Dictionary = {}
	for i: int in Track.VARIANTS.size():
		var meta: Dictionary = Track.VARIANTS[i]
		var id := str(meta["id"])
		if ids.has(id):
			ok = false
			push_error("duplicate variant id " + id)
		ids[id] = true
		if int(meta["lengthM"]) <= 0 or str(meta["name"]) == "":
			ok = false
			push_error("bad meta for " + id)
		var pts := Track.variant_points(i)
		var n := pts.size()
		if n < 8:
			ok = false
			push_error(id + " too few points")
		for j: int in n:
			var a: Vector2 = pts[(j - 1 + n) % n]
			var b: Vector2 = pts[j]
			var c: Vector2 = pts[(j + 1) % n]
			var ang := absf(rad_to_deg((b - a).angle_to(c - b)))
			if ang > 55.0:
				ok = false
				push_error("%s turn %.1f at %d" % [id, ang, j])
		var t2 := load("res://scripts/track.gd").new() as Track
		t2.variant_idx = i
		t2._build_curve()
		t2._bake_samples()
		if t2._road_len < 200.0 or t2._samples.size() < 100:
			ok = false
			push_error("%s bake len=%.0f samples=%d" % [id, t2._road_len, t2._samples.size()])
		t2.free()
	if Track.VARIANTS.size() != 6:
		ok = false
		push_error("expected 6 variants")
	return ok


func test_distance_to_center(track: Track) -> bool:
	var center: Vector3 = track.point_at(50)
	var side: Vector3 = track.right_at(50) * 3.0
	var d: float = track.distance_to_center(center + side, 50)
	return absf(d - 3.0) < 0.35
