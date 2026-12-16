class_name PauseOverlay
extends Control
## Оверлей паузы (spec-006 M1, Часть 7.1): кнопки ПРОДОЛЖИТЬ/С НАЧАЛА/В ГАРАЖ
## и Android back работают, пока дерево сцены приостановлено (родитель-CanvasLayer
## с PROCESS_MODE_ALWAYS, сам узел — ALWAYS).
## Back только ОТКРЫВАЕТ паузу: на Android GO_BACK может прийти дважды за одно
## нажатие (key-event + callback), toggle закрыл бы меню тем же нажатием.

signal open_requested
signal resume_requested
signal restart_requested
signal menu_requested


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.06, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 18)
	add_child(box)

	var title := Label.new()
	title.text = "ПАУЗА"
	title.add_theme_font_size_override("font_size", 54)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_add_btn(box, "ПРОДОЛЖИТЬ", resume_requested.emit)
	_add_btn(box, "С НАЧАЛА", restart_requested.emit)
	_add_btn(box, "В ГАРАЖ", menu_requested.emit)
	box.reset_size()


func _add_btn(box: VBoxContainer, text: String, handler: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(460, 78)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(handler)
	box.add_child(b)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_open()


func _open() -> void:
	# Уже на паузе → no-op (вторая доставка GO_BACK безопасна).
	if visible:
		return
	open_requested.emit()
