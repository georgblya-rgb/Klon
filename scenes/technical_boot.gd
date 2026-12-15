extends Node3D
## Техническая сцена-маркер первой сборки (этап 1 по AD).
## Доказывает, что APK собирается, запускается и рисует сцену.
## Это НЕ игровая логика и НЕ финальная игра.

@onready var marker: MeshInstance3D = $Marker
@onready var fps_label: Label = $UI/FpsLabel
@onready var info_label: Label = $UI/InfoLabel

var _elapsed: float = 0.0


func _ready() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var v: Dictionary = Engine.get_version_info()
	info_label.text = (
		"«Каскад: Ночные заезды» · v%s · Godot %s.%s.%s\n" % [version, v.major, v.minor, v.patch]
		+ "Android APK · minSdk 34 · arm64-v8a · ТЕХНИЧЕСКАЯ СБОРКА (не финальная игра)"
	)


func _process(delta: float) -> void:
	_elapsed += delta
	marker.rotation.y = _elapsed * 0.8
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
