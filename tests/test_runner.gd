extends SceneTree
## Headless-тесты этапа 1 (по скиллу godot-gdscript-headless-testing).
## Запуск: godot --headless --path . --script res://tests/test_runner.gd
## Код выхода: 0 — все тесты прошли, 1 — есть провалы.
## ВАЖНО: exit code определяется только quit(...) — assert() здесь не используется.

var passed: int = 0
var failed: int = 0


func _initialize() -> void:
	for t: String in [
		"test_project_metadata",
		"test_main_scene_loads",
		"test_technical_markup_present",
		"test_icon_loads",
		"test_android_only_preset",
	]:
		var result: Variant = call(t)
		if result == true:
			passed += 1
			print("PASS ", t)
		else:
			failed += 1
			push_error("FAIL " + t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func test_project_metadata() -> bool:
	var project_name: String = str(ProjectSettings.get_setting("application/config/name", ""))
	if project_name != "Каскад: Ночные заезды":
		print("  unexpected project name: ", project_name)
		return false
	var version: String = str(ProjectSettings.get_setting("application/config/version", ""))
	if not version.begins_with("0.1.0"):
		print("  unexpected version: ", version)
		return false
	var main_scene: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
	if main_scene != "res://scenes/technical_boot.tscn":
		print("  unexpected main scene: ", main_scene)
		return false
	return true


func test_main_scene_loads() -> bool:
	var path: String = str(ProjectSettings.get_setting("application/run/main_scene", ""))
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		print("  failed to load: ", path)
		return false
	var root: Node = packed.instantiate()
	if root == null:
		print("  failed to instantiate: ", path)
		return false
	var ok: bool = root is Node3D and root.get_script() != null
	root.free()
	return ok


func test_technical_markup_present() -> bool:
	var packed: PackedScene = load("res://scenes/technical_boot.tscn") as PackedScene
	if packed == null:
		return false
	var root: Node = packed.instantiate()
	var build_label: Label = root.find_child("BuildLabel", true, false) as Label
	var marked: bool = build_label != null and build_label.text.contains("ТЕХНИЧЕСКАЯ СБОРКА")
	var info_label: Label = root.find_child("InfoLabel", true, false) as Label
	var info_ok: bool = info_label != null and info_label.text.contains("minSdk 34")
	root.free()
	if not marked:
		print("  BuildLabel missing or not marked as technical")
		return false
	if not info_ok:
		print("  InfoLabel missing or lacks minSdk 34 marker")
		return false
	return true


func test_icon_loads() -> bool:
	return load("res://icon.svg") != null


func test_android_only_preset() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") != OK:
		print("  export_presets.cfg not found")
		return false
	if cfg.get_section_keys("preset.0").is_empty():
		print("  preset.0 missing")
		return false
	var platform: String = str(cfg.get_value("preset.0", "platform", ""))
	if platform != "Android":
		print("  unexpected platform: ", platform)
		return false
	if cfg.has_section("preset.1"):
		print("  project must be Android-only (preset.1 found)")
		return false
	var min_sdk: String = str(cfg.get_value("preset.0.options", "gradle_build/min_sdk", ""))
	if min_sdk != "34":
		print("  unexpected min_sdk: ", min_sdk)
		return false
	var arm64: bool = bool(cfg.get_value("preset.0.options", "architectures/arm64-v8a", false))
	if not arm64:
		print("  arm64-v8a not enabled")
		return false
	return true
