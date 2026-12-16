extends SceneTree
## T-заглушка этапа 2: каждый продакшен-скрипт обязан загрузиться без parse error.


func _initialize() -> void:
	var scripts: Array[String] = [
		"res://scripts/profile.gd",
		"res://scripts/ads_stub.gd",
		"res://scripts/car_body.gd",
		"res://scripts/base_car.gd",
		"res://scripts/player_car.gd",
		"res://scripts/ai_car.gd",
		"res://scripts/track.gd",
		"res://scripts/chase_cam.gd",
		"res://scripts/hud.gd",
		"res://scripts/pause_overlay.gd",
		"res://scripts/special_events.gd",
		"res://scripts/sound_manager.gd",
		"res://scripts/control_settings.gd",
		"res://scripts/tuning.gd",
		"res://scripts/quality_manager.gd",
		"res://scripts/touch_pad_button.gd",
		"res://scripts/thrust_scale.gd",
		"res://scripts/race.gd",
		"res://scenes/technical_boot.gd",
		"res://scenes/garage/garage.gd",
		"res://scenes/garage/garage.tscn",
	]
	var bad: Array[String] = []
	for path in scripts:
		if load(path) == null:
			bad.append(path)
	print("compile check: ", scripts.size(), " scripts, failed=", bad.size(), " ", bad)
	if bad.size() > 0:
		push_error("FAIL test_scripts_compile")
		quit(1)
	else:
		print("PASS test_scripts_compile")
		quit(0)
