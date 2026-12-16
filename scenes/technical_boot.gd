extends Node3D
## Техническая сцена-маркер первой сборки (этап 1 по AD) + точка входа в
## вертикальный срез (этап 2): меню гонки, панель энергии с отключённой
## кнопкой «Восстановить за рекламу» (AB.4/AA.5 — без обработчика и сети).

@onready var marker: Node3D = $Marker
@onready var fps_label: Label = $UI/FpsLabel
@onready var info_label: Label = $UI/InfoLabel
@onready var race_button: Button = $UI/RaceButton
@onready var reset_button: Button = $UI/ResetButton
@onready var energy_label: Label = $UI/EnergyLabel

var _elapsed: float = 0.0
var _energy_tick: float = 0.0


func _ready() -> void:
	var version: String = str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
	var v: Dictionary = Engine.get_version_info()
	info_label.text = (
		"«Каскад: Ночные заезды» · v%s · Godot %s.%s.%s\n" % [version, v.major, v.minor, v.patch]
		+ "Android APK · minSdk 34 · arm64-v8a · ТЕХНИЧЕСКАЯ СБОРКА (не финальная игра)"
	)
	# Вместо технического куба — процедурная машина среза (оригинальный силуэт,
	# только примитивы Godot): на стартовом экране сразу видно будущую игру.
	if marker.get_child_count() == 0:
		CarBody.build(marker, Color(0.18, 0.85, 0.8), true)
	race_button.text = "ГАРАЖ И СТАРТ"
	race_button.pressed.connect(_on_race_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	_refresh_energy()


func _on_race_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/garage/garage.tscn")


func _on_reset_pressed() -> void:
	Profile.reset_profile()
	_refresh_energy()


func _refresh_energy() -> void:
	var before := Profile.energy
	Profile.catch_up_regen(Profile.now())
	if Profile.energy != before:
		Profile.save_now()
	var nxt := Profile.seconds_to_next()
	if nxt > 0:
		energy_label.text = "ЭНЕРГИЯ %d/%d · +1 через %d:%02d" % [
			Profile.energy, Profile.ENERGY_CAP, nxt / 60, nxt % 60
		]
	else:
		energy_label.text = "ЭНЕРГИЯ %d/%d" % [Profile.energy, Profile.ENERGY_CAP]


func _process(delta: float) -> void:
	_elapsed += delta
	marker.rotation.y = _elapsed * 0.8
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	_energy_tick += delta
	if _energy_tick >= 1.0:
		_energy_tick = 0.0
		_refresh_energy()


# --- Навигация (spec-006 M1): Android back на главном экране — выход ---------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
