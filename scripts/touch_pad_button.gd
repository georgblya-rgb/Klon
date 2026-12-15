class_name TouchPadButton
extends Control
## Сенсорная зона HUD (AA.1: управление касаниями в приоритете, мультитач).
## Рисует себя сам, пишет в общие Input Actions (как и клавиатура — один путь),
## удерживает несколько пальцев независимо (каждый touch index отдельно).

signal held_changed(held: bool)

var action: String = ""
var label_text: String = ""
var accent := Color(0.2, 0.85, 0.8)
var font_size := 34

var _touches: Dictionary = {}
var _mouse_down := false


func _init(p_action: String = "", p_text: String = "", p_color: Color = Color(0.2, 0.85, 0.8)) -> void:
	action = p_action
	label_text = p_text
	accent = p_color
	focus_mode = Control.FOCUS_NONE
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(150, 150)


func _is_held() -> bool:
	return not _touches.is_empty() or _mouse_down


func _press_from(source: Variant) -> void:
	var was := _is_held()
	if source is int:
		_touches[source] = true
	elif source is String and source == "mouse":
		_mouse_down = true
	if not was and _is_held():
		Input.action_press(action)
		held_changed.emit(true)
		queue_redraw()


func _release_from(source: Variant) -> void:
	if source is int:
		_touches.erase(source)
	elif source is String and source == "mouse":
		_mouse_down = false
	if not _is_held():
		Input.action_release(action)
		held_changed.emit(false)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_press_from(st.index)
		else:
			_release_from(st.index)
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_press_from("mouse")
			else:
				_release_from("mouse")


func _exit_tree() -> void:
	# Гарантия: кнопка не оставляет «залипшую» Action при удалении сцены.
	if _is_held():
		Input.action_release(action)
	_touches.clear()
	_mouse_down = false


func _draw() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(accent.r, accent.g, accent.b, 0.85 if _is_held() else 0.35)
	style.border_color = Color(1, 1, 1, 0.75)
	style.set_border_width_all(2)
	style.set_corner_radius_all(26)
	draw_style_box(style, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	var fs := font_size
	var tw := font.get_string_size(label_text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
	var pos := Vector2((size.x - tw) * 0.5, (size.y + fs * 0.35) * 0.5)
	draw_string(font, pos, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95))
