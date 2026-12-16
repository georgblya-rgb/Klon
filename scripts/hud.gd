class_name RaceHud
extends Control
## HUD вертикального среза (AB.1): собственная асимметричная панель — цифровая
## скорость, вертикальная сегментная шкала тяги, блок следующего сектора.
## Сенсорные зоны — в удобных углах, не перекрывают вырез/жестовую зону (AA.1).
## Маркер технической сборки сохраняется. Кнопка «Восстановить за рекламу» —
## disabled + «Пока недоступно» (AB.4/AA.5), без обработчика и без сети.

signal restart_requested
signal pause_requested
signal menu_requested
signal retry_requested
signal shortage_close_requested

var speed_label: Label
var flags_label: Label
var thrust: ThrustScale
var sector_label: Label
var lap_label: Label
var pos_label: Label
var time_label: Label
var energy_label: Label
var status_label: Label
var pause_btn: Button
var build_label: Label
var countdown_label: Label
var result_panel: PanelContainer
var shortage_panel: PanelContainer
var ads_button_shortage: Button

var _result_pos: Label
var _result_time: Label
var _result_best: Label
var _result_reward: Label
var _shortage_info: Label
var _thrust_value := 0.0
var _thrust_nitro := false
var _btn_left: TouchPadButton
var _btn_right: TouchPadButton
## Размер вьюпорта на момент сборки — вся раскладка относительная, чтобы HUD
## и сенсорные зоны сидели в углах экрана любого телефона (не только 1920×1080).
var _vs := Vector2(1920, 1080)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vs = get_viewport_rect().size
	if _vs.x < 640.0 or _vs.y < 480.0:
		_vs = Vector2(1920, 1080)
	_build_static_labels()
	_build_touch_zones()
	_build_overlays()
	_apply_scheme()


func _label(pos: Vector2, size_v: Vector2, text: String, font_size: int, color: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size_v
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _build_static_labels() -> void:
	# Правая колонка прижата к правому краю вьюпорта (484 + 16 полей).
	var right_x := _vs.x - 500.0
	var bottom := _vs.y
	build_label = _label(Vector2(16, 8), Vector2(700, 34), "ТЕХНИЧЕСКАЯ СБОРКА", 20, Color(1, 0.84, 0.2, 0.85))
	energy_label = _label(Vector2(16, 44), Vector2(760, 34), "ЭНЕРГИЯ —", 24, Color(0.75, 0.85, 0.95))
	# Строка режима (спецсобытие/карьера) — под энергей.
	status_label = _label(Vector2(16, 78), Vector2(760, 34), "", 24, Color(0.55, 0.95, 0.6))

	# Кнопка паузы — верхний левый угол (Часть 7.1, 60×60).
	pause_btn = Button.new()
	pause_btn.name = "pause_btn"
	pause_btn.text = "⏸"
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.position = Vector2(16, 118)
	pause_btn.size = Vector2(60, 60)
	pause_btn.add_theme_font_size_override("font_size", 30)
	pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	add_child(pause_btn)

	# Правый верхний блок: позиция/круг/время/сектор (асимметрия панели).
	pos_label = _label(Vector2(right_x, 12), Vector2(484, 54), "ПОЗ. 1/4", 40, Color(0.95, 0.97, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	lap_label = _label(Vector2(right_x, 66), Vector2(484, 44), "КРУГ 1/3", 32, Color(0.8, 0.88, 0.96), HORIZONTAL_ALIGNMENT_RIGHT)
	time_label = _label(Vector2(right_x, 112), Vector2(484, 44), "0:00.0", 32, Color(0.7, 0.82, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
	sector_label = _label(Vector2(right_x, 160), Vector2(484, 40), "СЕКТОР 1 · СЛЕД. ПРЯМО", 26, Color(0.3, 0.9, 0.8), HORIZONTAL_ALIGNMENT_RIGHT)

	# Левый низ: цифровая скорость + флаги (от нижнего края вьюпорта).
	flags_label = _label(Vector2(120, bottom - 320), Vector2(460, 40), "", 30, Color(1, 0.6, 0.2))
	speed_label = _label(Vector2(80, bottom - 280), Vector2(420, 140), "0", 110, Color(1, 1, 1, 0.95))
	_label(Vector2(400, bottom - 190), Vector2(180, 44), "км/ч", 34, Color(0.7, 0.8, 0.9))

	# Вертикальная сегментная шкала тяги — у самого левого края, вертикально по центру.
	thrust = ThrustScale.new()
	thrust.position = Vector2(24, _vs.y * 0.5 - 160)
	thrust.size = Vector2(34, 320)
	thrust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(thrust)

	# Центральный отсчёт (по центру вьюпорта).
	countdown_label = _label(
		Vector2((_vs.x - 600.0) * 0.5, (_vs.y - 220.0) * 0.5 - 40.0),
		Vector2(600, 220), "", 150, Color(1, 0.9, 0.3), HORIZONTAL_ALIGNMENT_CENTER
	)
	countdown_label.visible = false


func _add_touch(action: String, text: String, pos: Vector2, sz: Vector2, color: Color) -> TouchPadButton:
	var b := TouchPadButton.new(action, text, color)
	b.name = action
	b.position = pos
	b.size = sz
	add_child(b)
	return b


func _build_touch_zones() -> void:
	# Слева — руль, справа — газ/тормоз/нитро; в НИЖНИХ УГЛАХ актуального
	# вьюпорта (раньше координаты были жёстко под 1920×1080 — на телефоне
	# кнопки висели в середине экрана).
	var bottom := _vs.y
	_btn_left = _add_touch("steer_left", "◀", Vector2(40, bottom - 200), Vector2(170, 170), Color(0.3, 0.7, 0.95))
	_btn_right = _add_touch("steer_right", "▶", Vector2(230, bottom - 200), Vector2(170, 170), Color(0.3, 0.7, 0.95))
	_add_touch("throttle", "ГАЗ", Vector2(_vs.x - 290, bottom - 230), Vector2(230, 200), Color(0.3, 0.9, 0.55))
	_add_touch("brake", "ТОРМОЗ", Vector2(_vs.x - 490, bottom - 190), Vector2(170, 160), Color(0.9, 0.35, 0.3))
	_add_touch("nitro", "НИТРО", Vector2(_vs.x - 230, bottom - 450), Vector2(170, 170), Color(1, 0.6, 0.15))

	# Малая кнопка mid-track рестарта (последний якорь, без засчёта финиша).
	var restart := Button.new()
	restart.text = "⟲ РЕСТАРТ"
	restart.position = Vector2((_vs.x - 220.0) * 0.5, 16)
	restart.size = Vector2(220, 56)
	restart.focus_mode = Control.FOCUS_NONE
	restart.add_theme_font_size_override("font_size", 24)
	restart.pressed.connect(func() -> void: restart_requested.emit())
	add_child(restart)


## Схема управления (Часть7): стрелки/геймпад — кнопки; наклон — без кнопок;
## слайдер-руль — горизонтальная полоса внизу по центру.
func _apply_scheme() -> void:
	var s := ControlSettings.scheme
	var arrows_ok := s == "arrows" or s == "gamepad"
	if _btn_left != null:
		_btn_left.visible = arrows_ok
	if _btn_right != null:
		_btn_right.visible = arrows_ok
	var old := get_node_or_null("WheelStrip")
	if old != null:
		old.free()
	if s == "wheel":
		_build_wheel_strip()


func _build_wheel_strip() -> void:
	var strip := Control.new()
	strip.name = "WheelStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_STOP
	var w := clampf(_vs.x - 620.0, 320.0, 560.0)
	strip.size = Vector2(w, 150)
	strip.position = Vector2((_vs.x - w) * 0.5, _vs.y - 210.0)
	var panel := Panel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(panel)
	var lbl := Label.new()
	lbl.text = "РУЛЬ"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(lbl)
	strip.gui_input.connect(_on_wheel_input.bind(strip))
	add_child(strip)


func _on_wheel_input(ev: InputEvent, strip: Control) -> void:
	var half := strip.size.x * 0.5
	if ev is InputEventScreenTouch or ev is InputEventMouseButton:
		var pressed := false
		var px := 0.0
		if ev is InputEventScreenTouch:
			pressed = (ev as InputEventScreenTouch).pressed
			px = (ev as InputEventScreenTouch).position.x
		else:
			var mb := ev as InputEventMouseButton
			pressed = mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
			px = mb.position.x
		if pressed:
			ControlSettings.wheel_value = clampf((px - half) / maxf(half, 1.0), -1.0, 1.0)
		else:
			ControlSettings.wheel_value = 0.0
	elif ev is InputEventScreenDrag or ev is InputEventMouseMotion:
		var dx := 0.0
		if ev is InputEventScreenDrag:
			dx = (ev as InputEventScreenDrag).position.x
		else:
			dx = (ev as InputEventMouseMotion).position.x
		ControlSettings.wheel_value = clampf((dx - half) / maxf(half, 1.0), -1.0, 1.0)


func _make_panel(center: Vector2, sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.07, 0.94)
	style.border_color = Color(0.3, 0.9, 0.8, 0.6)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	p.add_theme_stylebox_override("panel", style)
	p.position = center - sz * 0.5
	p.size = sz
	p.visible = false
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(p)
	return p


func _panel_label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _build_overlays() -> void:
	# --- Финишный экран ---
	result_panel = _make_panel(_vs * 0.5, Vector2(780, 560))
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	result_panel.add_child(vbox)
	_panel_label(vbox, "ФИНИШ", 52, Color(1, 0.84, 0.2))
	_result_pos = _panel_label(vbox, "Позиция: 1/4", 34, Color(0.95, 0.97, 1.0))
	_result_time = _panel_label(vbox, "Время: 0:00.0", 30, Color(0.8, 0.88, 0.96))
	_result_best = _panel_label(vbox, "Лучший круг: —", 30, Color(0.8, 0.88, 0.96))
	_result_reward = _panel_label(vbox, "Награда: —", 30, Color(0.3, 0.9, 0.7))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	vbox.add_child(row)
	var retry := Button.new()
	retry.text = "ЕЩЁ РАЗ"
	retry.focus_mode = Control.FOCUS_NONE
	retry.add_theme_font_size_override("font_size", 32)
	retry.pressed.connect(func() -> void: retry_requested.emit())
	row.add_child(retry)
	var menu := Button.new()
	menu.text = "В МЕНЮ"
	menu.focus_mode = Control.FOCUS_NONE
	menu.add_theme_font_size_override("font_size", 32)
	menu.pressed.connect(func() -> void: menu_requested.emit())
	row.add_child(menu)

	# --- Экран нехватки энергии (AA.5/AB.4) ---
	shortage_panel = _make_panel(_vs * 0.5, Vector2(760, 470))
	var vbox2 := VBoxContainer.new()
	vbox2.add_theme_constant_override("separation", 12)
	shortage_panel.add_child(vbox2)
	_panel_label(vbox2, "НЕДОСТАТОЧНО ЭНЕРГИИ", 38, Color(1, 0.5, 0.4))
	_shortage_info = _panel_label(vbox2, "—", 28, Color(0.9, 0.94, 1.0))
	# Кнопка за рекламу: видимая, отключённая, «Пока недоступно» (AB.4).
	ads_button_shortage = Button.new()
	ads_button_shortage.text = "Восстановить за рекламу"
	ads_button_shortage.disabled = true
	ads_button_shortage.focus_mode = Control.FOCUS_NONE
	ads_button_shortage.custom_minimum_size = Vector2(560, 84)
	ads_button_shortage.add_theme_font_size_override("font_size", 30)
	vbox2.add_child(ads_button_shortage)
	_panel_label(vbox2, "Пока недоступно", 26, Color(0.6, 0.65, 0.72))
	var close := Button.new()
	close.text = "ЗАКРЫТЬ"
	close.focus_mode = Control.FOCUS_NONE
	close.add_theme_font_size_override("font_size", 30)
	close.pressed.connect(func() -> void:
		shortage_panel.visible = false
		shortage_close_requested.emit()
	)
	vbox2.add_child(close)


# --- API для race.gd --------------------------------------------------------

func set_speed(kmh: float) -> void:
	speed_label.text = str(int(round(kmh)))


func set_thrust(v: float, nitro: bool) -> void:
	thrust.set_value(v, nitro)


func set_flags(drift: bool, nitro: bool) -> void:
	var parts: Array[String] = []
	if drift:
		parts.append("ДРИФТ")
	if nitro:
		parts.append("НИТРО")
	flags_label.text = " · ".join(parts)
	flags_label.add_theme_color_override("font_color", Color(1, 0.55, 0.15) if nitro else Color(0.4, 0.85, 1.0))


func set_sector(sector: int, turn: String) -> void:
	sector_label.text = "СЕКТОР %d · СЛЕД. %s" % [sector, turn]


func set_lap(cur: int, total: int) -> void:
	lap_label.text = "КРУГ %d/%d" % [mini(cur, total), total]


func set_place(cur: int, total: int) -> void:
	pos_label.text = "ПОЗ. %d/%d" % [cur, total]


func set_time_ms(ms: int) -> void:
	var s := ms / 1000.0
	time_label.text = "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]


func set_energy(energy: int, cap: int, next_in_s: int) -> void:
	if next_in_s > 0:
		var m := next_in_s / 60
		var sec := next_in_s % 60
		energy_label.text = "ЭНЕРГИЯ %d/%d · +1 через %d:%02d" % [energy, cap, m, sec]
	else:
		energy_label.text = "ЭНЕРГИЯ %d/%d" % [energy, cap]


func show_countdown(text: String) -> void:
	countdown_label.visible = true
	countdown_label.text = text


func hide_countdown() -> void:
	countdown_label.visible = false
	countdown_label.text = ""


func show_result(pos: int, total: int, time_ms: int, best_ms: int, reward: Dictionary, headline := "") -> void:
	_result_pos.text = headline if headline != "" else "Позиция: %d/%d" % [pos, total]
	_result_time.text = "Время: %s" % _fmt_ms(time_ms)
	_result_best.text = "Лучший круг: %s" % (_fmt_ms(best_ms) if best_ms > 0 else "—")
	_result_reward.text = "Награда: +%d наличных · +%d чертежей" % [int(reward.get("cash", 0)), int(reward.get("blueprints", 0))]
	result_panel.visible = true


func hide_result() -> void:
	result_panel.visible = false


func show_shortage(have: int, cost: int, next_in_s: int) -> void:
	var m := next_in_s / 60
	var sec := next_in_s % 60
	_shortage_info.text = "Есть: %d · Стоимость заезда: %d\nДо следующей единицы: %d:%02d" % [have, cost, m, sec]
	shortage_panel.visible = true


func hide_shortage() -> void:
	shortage_panel.visible = false


func _fmt_ms(ms: int) -> String:
	var s := ms / 1000.0
	return "%d:%04.1f" % [int(s) / 60, fmod(s, 60.0)]
