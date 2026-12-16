extends Control
## Гараж этапа 2.5 — хаб вертикального сценария AA.7 п.3:
## витрина с двумя суммами и источником чертежей (AA.4/Y.3), атомарная покупка,
## выбор машины, карточка спецсобытия (Y.5), энергия и неактивная кнопка
## рекламы (AA.5), переходы boot ↔ гараж ↔ гонка. UI собирается кодом —
## минимум .tscn-узлов, логика в сервисах с юнит-тестами.

const RACE_SCENE := "res://scenes/race/race.tscn"
const BOOT_SCENE := "res://scenes/technical_boot.tscn"

var events: EventService
var _status: Label
var _stats: Label
var _energy: Label
var _event_info: Label
var _career_btn: Button
var _cars_box: VBoxContainer
var _nodes_box: VBoxContainer
var _event_buttons: HBoxContainer
var _msg := ""
var _tick := 0.0
var scroll: ScrollContainer
var _cars_sig := ""
var _event_sig := ""
var _archive_box: HBoxContainer
var _arch_sig := ""
var _music_slider: HSlider
var _sfx_slider: HSlider
var _scheme_opt: OptionButton
var _sens_slider: HSlider
var _gfx_opt: OptionButton
var _slot_btns: Array[Button] = []
var _swatch_hex: Array[String] = []
var _swatch_btns: Array[Button] = []
var _neon_btn: Button
var _tint_btn: Button
var _spoiler_btn: Button
var _disc_btn: Button
var _df_slider: HSlider
var _gear_slider: HSlider
var _tune_title: Label
var _tune_sig := ""


func _ready() -> void:
	events = EventService.new(Profile)
	events.ensure_instance(Profile.now())
	_build_ui()
	Profile.profile_changed.connect(func() -> void: call_deferred("refresh"))
	refresh()


func _process(delta: float) -> void:
	_tick += delta
	if _tick >= 1.0:
		_tick = 0.0
		refresh()


# --- Сборка UI --------------------------------------------------------------

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	scroll = ScrollContainer.new()
	scroll.name = "CarScroll"
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	# Нижняя панель старта вне скролла — кнопки гонки ВИДНЫ сразу на телефоне
	# (раньше были в конце прокрутки, под36 машинами и событием).
	scroll.offset_bottom = -124
	add_child(scroll)

	var root := VBoxContainer.new()
	root.name = "Root"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 10)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(root)

	var title := Label.new()
	title.text = "ГАРАЖ · «Каскад: Ночные заезды» · ТЕХНИЧЕСКАЯ СБОРКА (не финальная игра)"
	title.add_theme_font_size_override("font_size", 26)
	root.add_child(title)

	_stats = Label.new()
	_stats.add_theme_font_size_override("font_size", 24)
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_stats)

	_energy = Label.new()
	_energy.add_theme_font_size_override("font_size", 24)
	root.add_child(_energy)

	var ads_row := HBoxContainer.new()
	var ads_btn := Button.new()
	ads_btn.text = "Восстановить за рекламу"
	ads_btn.disabled = true
	ads_row.add_child(ads_btn)
	var ads_hint := Label.new()
	ads_hint.text = "Пока недоступно"
	ads_row.add_child(ads_hint)
	root.add_child(ads_row)

	var cars_title := Label.new()
	cars_title.text = "— МАШИНЫ (36) —"
	cars_title.add_theme_font_size_override("font_size", 24)
	root.add_child(cars_title)

	_cars_box = VBoxContainer.new()
	_cars_box.name = "CarsBox"
	_cars_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cars_box.add_theme_constant_override("separation", 8)
	root.add_child(_cars_box)

	var ev_title := Label.new()
	ev_title.text = "— СПЕЦСОБЫТИЕ (Y.5) —"
	ev_title.add_theme_font_size_override("font_size", 24)
	root.add_child(ev_title)

	_event_info = Label.new()
	_event_info.name = "EventInfo"
	_event_info.add_theme_font_size_override("font_size", 22)
	_event_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_event_info)

	_nodes_box = VBoxContainer.new()
	_nodes_box.name = "NodesBox"
	_nodes_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_nodes_box)

	_event_buttons = HBoxContainer.new()
	_event_buttons.name = "EventButtons"
	_event_buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_event_buttons.add_theme_constant_override("separation", 8)
	root.add_child(_event_buttons)

	# Архив серий: кнопки повтора (spec-006 M2, Y.5 — отдельная попытка).
	_archive_box = HBoxContainer.new()
	_archive_box.name = "ArchiveBox"
	_archive_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_archive_box.add_theme_constant_override("separation", 8)
	root.add_child(_archive_box)

	# Настройки звука (16.3): слайдеры Music/SFX с сохранением.
	var snd_row := HBoxContainer.new()
	snd_row.name = "SoundRow"
	snd_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	snd_row.add_theme_constant_override("separation", 16)
	root.add_child(snd_row)
	_music_slider = _mk_vol_slider(snd_row, "Музыка", true)
	_sfx_slider = _mk_vol_slider(snd_row, "SFX", false)

	# Управление (Часть7): схема, чувствительность, автогаз/инверсия/вибрация.
	var ctl1 := HBoxContainer.new()
	ctl1.name = "ControlRow1"
	ctl1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl1.add_theme_constant_override("separation", 16)
	root.add_child(ctl1)
	var sch_col := VBoxContainer.new()
	sch_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sch_lbl := Label.new()
	sch_lbl.text = "Схема"
	sch_lbl.add_theme_font_size_override("font_size", 20)
	sch_col.add_child(sch_lbl)
	_scheme_opt = OptionButton.new()
	_scheme_opt.focus_mode = Control.FOCUS_NONE
	for s: String in ControlSettings.SCHEMES:
		_scheme_opt.add_item(str(ControlSettings.SCHEME_NAMES[s]))
	_scheme_opt.select(maxi(ControlSettings.SCHEMES.find(ControlSettings.scheme), 0))
	_scheme_opt.item_selected.connect(_on_scheme_selected)
	sch_col.add_child(_scheme_opt)
	ctl1.add_child(sch_col)
	var sens_col := VBoxContainer.new()
	sens_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sens_lbl := Label.new()
	sens_lbl.text = "Чувствительность" 
	sens_lbl.add_theme_font_size_override("font_size", 20)
	sens_col.add_child(sens_lbl)
	_sens_slider = HSlider.new()
	_sens_slider.min_value = 0.5
	_sens_slider.max_value = 2.0
	_sens_slider.step = 0.05
	_sens_slider.value = ControlSettings.sensitivity
	_sens_slider.custom_minimum_size = Vector2(220, 0)
	_sens_slider.focus_mode = Control.FOCUS_NONE
	_sens_slider.value_changed.connect(_on_sens_changed)
	sens_col.add_child(_sens_slider)
	ctl1.add_child(sens_col)
	var ctl2 := HBoxContainer.new()
	ctl2.name = "ControlRow2"
	ctl2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl2.add_theme_constant_override("separation", 10)
	root.add_child(ctl2)
	_mk_check(ctl2, "Автогаз", ControlSettings.auto_gas, "autoGas")
	_mk_check(ctl2, "Инверсия", ControlSettings.invert, "invert")
	_mk_check(ctl2, "Вибрация", ControlSettings.vibration, "vibration")
	_mk_check(ctl2, "Сильная вибрация", ControlSettings.vibration_strong, "strong")

	# Графика (spec-007 G1 / AA.2): пресет, авто-разрешение под90 FPS, счётчик.
	var gfx_row := HBoxContainer.new()
	gfx_row.name = "GraphicsRow"
	gfx_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gfx_row.add_theme_constant_override("separation", 16)
	root.add_child(gfx_row)
	var gfx_col := VBoxContainer.new()
	gfx_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gfx_lbl := Label.new()
	gfx_lbl.text = "Графика"
	gfx_lbl.add_theme_font_size_override("font_size", 20)
	gfx_col.add_child(gfx_lbl)
	_gfx_opt = OptionButton.new()
	_gfx_opt.focus_mode = Control.FOCUS_NONE
	for pn: String in QualityManager.PRESET_NAMES:
		_gfx_opt.add_item(pn)
	_gfx_opt.select(clampi(QualityManager.preset, 0, QualityManager.PRESET_NAMES.size() - 1))
	_gfx_opt.item_selected.connect(_on_gfx_selected)
	gfx_col.add_child(_gfx_opt)
	gfx_row.add_child(gfx_col)
	var auto_chk := Button.new()
	auto_chk.toggle_mode = true
	auto_chk.focus_mode = Control.FOCUS_NONE
	auto_chk.text = "Авто-FPS90"
	auto_chk.add_theme_font_size_override("font_size", 20)
	auto_chk.button_pressed = QualityManager.auto_scale
	auto_chk.toggled.connect(_on_gfx_auto)
	gfx_row.add_child(auto_chk)
	var fps_chk := Button.new()
	fps_chk.toggle_mode = true
	fps_chk.focus_mode = Control.FOCUS_NONE
	fps_chk.text = "FPS-счётчик"
	fps_chk.add_theme_font_size_override("font_size", 20)
	fps_chk.button_pressed = QualityManager.show_fps
	fps_chk.toggled.connect(_on_gfx_fps)
	gfx_row.add_child(fps_chk)

	# Тюнинг (Часть13): слоты апгрейдов, визуал, setup-слайдеры.
	var tune_col := VBoxContainer.new()
	tune_col.name = "TuneSection"
	tune_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tune_col.add_theme_constant_override("separation", 8)
	root.add_child(tune_col)
	_tune_title = Label.new()
	_tune_title.text = "ТЮНИНГ"
	_tune_title.add_theme_font_size_override("font_size", 26)
	tune_col.add_child(_tune_title)
	var slot_row := HBoxContainer.new()
	slot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot_row.add_theme_constant_override("separation", 6)
	tune_col.add_child(slot_row)
	for i: int in Tuning.SLOTS.size():
		var sb := Button.new()
		sb.focus_mode = Control.FOCUS_NONE
		sb.add_theme_font_size_override("font_size", 16)
		var idx := i
		sb.pressed.connect(_on_slot.bind(idx))
		slot_row.add_child(sb)
		_slot_btns.append(sb)
	var vis_row := HFlowContainer.new()
	vis_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vis_row.add_theme_constant_override("h_separation", 6)
	vis_row.add_theme_constant_override("v_separation", 6)
	tune_col.add_child(vis_row)
	for hex: String in Tuning.COLORS:
		var cb := Button.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(40, 34)
		var box := StyleBoxFlat.new()
		box.bg_color = Color.html(hex)
		cb.add_theme_stylebox_override("normal", box)
		var box_h := StyleBoxFlat.new()
		box_h.bg_color = Color.html(hex)
		box_h.border_color = Color(1, 1, 1, 0.7)
		box_h.set_border_width_all(2)
		cb.add_theme_stylebox_override("hover", box_h)
		cb.add_theme_stylebox_override("pressed", box_h)
		cb.pressed.connect(_on_color.bind(hex))
		vis_row.add_child(cb)
		_swatch_hex.append(hex)
		_swatch_btns.append(cb)
	var flag_row := HBoxContainer.new()
	flag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flag_row.add_theme_constant_override("separation", 8)
	tune_col.add_child(flag_row)
	_neon_btn = _mk_flag(flag_row, "Неон", "neon")
	_tint_btn = _mk_flag(flag_row, "Тонировка", "tint")
	_spoiler_btn = _mk_flag(flag_row, "Спойлер", "spoiler")
	_disc_btn = Button.new()
	_disc_btn.focus_mode = Control.FOCUS_NONE
	_disc_btn.text = "Диски: 1"
	_disc_btn.add_theme_font_size_override("font_size", 20)
	_disc_btn.pressed.connect(_on_disc_cycle)
	flag_row.add_child(_disc_btn)
	var setup_row := HBoxContainer.new()
	setup_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	setup_row.add_theme_constant_override("separation", 16)
	tune_col.add_child(setup_row)
	_df_slider = _mk_setup_slider(setup_row, "Прижим", "downforce")
	_gear_slider = _mk_setup_slider(setup_row, "Передатка", "gearing")

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 22)
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)

	# Drag доходит до ScrollContainer: некликабельные контролы прозрачны (AD-5).
	for c: Node in root.get_children():
		if c is Button:
			continue
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_bottom_bar()


## Нижняя панель ВНЕ скролла: старт гонки всегда на виду (один тап).
func _build_bottom_bar() -> void:
	var bar := HBoxContainer.new()
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.anchor_right = 1.0
	bar.offset_top = -116.0
	bar.offset_bottom = -10.0
	bar.offset_left = 12.0
	bar.offset_right = -12.0
	bar.add_theme_constant_override("separation", 12)
	add_child(bar)

	var quick := Button.new()
	quick.text = "▶ БЫСТРАЯ ГОНКА"
	quick.focus_mode = Control.FOCUS_NONE
	quick.add_theme_font_size_override("font_size", 26)
	quick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quick.pressed.connect(_on_quick_race)
	bar.add_child(quick)

	var drift_btn := Button.new()
	drift_btn.text = "ДРИФТ"
	drift_btn.focus_mode = Control.FOCUS_NONE
	drift_btn.add_theme_font_size_override("font_size", 22)
	drift_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drift_btn.pressed.connect(_on_drift_race)
	bar.add_child(drift_btn)

	var ta_btn := Button.new()
	ta_btn.text = "КУГ"
	ta_btn.focus_mode = Control.FOCUS_NONE
	ta_btn.add_theme_font_size_override("font_size", 22)
	ta_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ta_btn.pressed.connect(_on_timeattack_race)
	bar.add_child(ta_btn)

	var sprint_btn := Button.new()
	sprint_btn.text = "СПРИНТ"
	sprint_btn.focus_mode = Control.FOCUS_NONE
	sprint_btn.add_theme_font_size_override("font_size", 22)
	sprint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sprint_btn.pressed.connect(_on_sprint_race)
	bar.add_child(sprint_btn)

	var circ_btn := Button.new()
	circ_btn.text = "ЦИРКУЛЯРНАЯ"
	circ_btn.focus_mode = Control.FOCUS_NONE
	circ_btn.add_theme_font_size_override("font_size", 22)
	circ_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	circ_btn.pressed.connect(_on_circular_race)
	bar.add_child(circ_btn)

	_career_btn = Button.new()
	_career_btn.text = "КАРЬЕРА · СОБЫТИЕ 1/50"
	_career_btn.focus_mode = Control.FOCUS_NONE
	_career_btn.add_theme_font_size_override("font_size", 26)
	_career_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_career_btn.pressed.connect(_on_career_race)
	bar.add_child(_career_btn)

	var back := Button.new()
	back.text = "НАЗАД"
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_font_size_override("font_size", 26)
	back.pressed.connect(func() -> void: get_tree().change_scene_to_file(BOOT_SCENE))
	bar.add_child(back)


# --- Обновление -------------------------------------------------------------

func refresh() -> void:
	if _stats == null:
		return
	var next_c := CareerService.next_event_idx(Profile.career_progress)
	_stats.text = "НАЛИЧНЫЕ: %d · ЧЕРТЕЖИ: %d · ВЛАДЕНИЙ: %d · ВЫБРАНА: %s\nКАРЬЕРА: %d/50 · звёзд %d/150 · следующее: %s" % [
		Profile.cash,
		int(Profile.blueprints.get(CarCatalog.DELTA_ID, 0)),
		Profile.owned_cars.size(),
		Profile.selected_car_id,
		Profile.career_progress.size(),
		CareerService.total_stars(Profile.career_progress),
		("событие %d (глава %d)" % [next_c + 1, next_c / 10 + 1]) if next_c >= 0 else "ВСЕ ПРОЙДЕНО",
	]
	_career_btn.text = ("КАРЬЕРА · СОБЫТИЕ %d/50" % (next_c + 1)) if next_c >= 0 else "КАРЬЕРА ПРОЙДЕНА"
	_career_btn.disabled = next_c < 0
	Profile.catch_up_regen(Profile.now())
	var nxt := Profile.seconds_to_next()
	if nxt > 0:
		_energy.text = "ЭНЕРГИЯ %d/%d · +1 через %d:%02d" % [
			Profile.energy, Profile.ENERGY_CAP, nxt / 60, nxt % 60
		]
	else:
		_energy.text = "ЭНЕРГИЯ %d/%d" % [Profile.energy, Profile.ENERGY_CAP]
	_status.text = _msg
	# Пересборка только по изменению подписи (AD-4): иначе free() каждую
	# секунду обрывает drag под пальцем — список не листается (дефект B).
	var cs := "%d|%s|%s|%s" % [
		Profile.cash, str(Profile.blueprints), str(Profile.owned_cars), Profile.selected_car_id,
	]
	if cs != _cars_sig:
		_cars_sig = cs
		var keep := scroll.scroll_vertical if scroll != null else 0
		_rebuild_cars()
		if scroll != null:
			scroll.scroll_vertical = keep
	var st_ev := events.status()
	var tk_ev: Dictionary = Profile.event_state.get("tickets", {})
	var inst_now: Variant = Profile.event_state.get("instance", null)
	var eid_now := ""
	if inst_now is Dictionary:
		eid_now = str((inst_now as Dictionary).get("eventId", ""))
	var es := "%s|%s|%d|%s|%s|%s" % [
		eid_now, st_ev, int(tk_ev.get("count", 0)),
		str(Profile.event_state.get("progress", {})),
		str(Profile.event_state.get("loanerId", "")), _msg,
	]
	if es != _event_sig:
		_event_sig = es
		_rebuild_event()
	# Временные строки (обратный отсчёт билетов/закрытия) — без пересборки.
	_update_event_info()
	# Архив: пересборка только по изменению состава.
	var arch_ids := ""
	for a: Variant in Profile.event_archive:
		if a is Dictionary:
			var ai: Variant = (a as Dictionary).get("instance", null)
			if ai is Dictionary:
				arch_ids += str((ai as Dictionary).get("eventId", "")) + ";"
	arch_ids += "|pinned=" + str(Profile.event_pinned)
	if arch_ids != _arch_sig:
		_arch_sig = arch_ids
		_rebuild_archive()
	# Тюнинг: пересборка текстов по составу (машина/уроки/визуал/setup).
	var tune_sig := "%s|%s|%s|%s" % [
		_tune_car_id(), str(Profile.upgrades.get(_tune_car_id(), {})),
		str(Profile.car_visuals.get(_tune_car_id(), {})),
		str(Profile.car_setup.get(_tune_car_id(), {})),
	]
	if tune_sig != _tune_sig:
		_tune_sig = tune_sig
		_update_tuning()


func _rebuild_cars() -> void:
	for c: Node in _cars_box.get_children():
		c.free()
	for id: Variant in CarCatalog.all_ids():
		var car_id := str(id)
		var car: Dictionary = CarCatalog.get_car(car_id)
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(v)
		var head := Label.new()
		var owned: bool = Profile.owned_cars.has(car_id)
		var selected: bool = Profile.selected_car_id == car_id
		head.text = "%s · класс %s%s" % [
			str(car.get("name", car_id)), str(car.get("class", "?")),
			" · ВЫБРАНА" if selected else (" · ВЛАДЕЮ" if owned else ""),
		]
		head.add_theme_font_size_override("font_size", 24)
		v.add_child(head)
		var grant := str(car.get("grant", ""))
		if grant == "purchase" and not owned:
			var price_c := int(car.get("priceCash", 0))
			var price_b := int(car.get("priceBlueprints", 0))
			var have_b := int(Profile.blueprints.get(car_id, 0))
			var sum := Label.new()
			sum.text = "Наличные: %d / %d · Чертежи: %d / %d" % [Profile.cash, price_c, have_b, price_b]
			sum.add_theme_font_size_override("font_size", 22)
			v.add_child(sum)
			var src := Label.new()
			var src_text := str(car.get("source", ""))
			if src_text == "":
				src_text = "Гарантированный путь: чертежи из спецсобытий, карьеры и ежедневных наград (спека 10.4)"
			src.text = "Путь к чертежам: %s" % src_text
			src.add_theme_font_size_override("font_size", 20)
			src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(src)
			var buy := Button.new()
			var can: bool = Profile.cash >= price_c and have_b >= price_b
			buy.text = "КУПИТЬ" if can else "КУПИТЬ (не хватает ресурсов)"
			buy.disabled = not can
			buy.focus_mode = Control.FOCUS_NONE
			buy.add_theme_font_size_override("font_size", 24)
			buy.pressed.connect(func() -> void: _on_buy(car_id))
			v.add_child(buy)
		elif grant == "event" and not owned:
			var ev_lbl := Label.new()
			ev_lbl.text = "Только за спецсобытие (выдача, не покупка). %s" % str(car.get("source", ""))
			ev_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(ev_lbl)
		elif grant == "starter" and not selected:
			pass
		if owned and not selected:
			var sel := Button.new()
			sel.text = "ВЫБРАТЬ"
			sel.focus_mode = Control.FOCUS_NONE
			sel.add_theme_font_size_override("font_size", 24)
			sel.pressed.connect(func() -> void: _on_select(car_id))
			v.add_child(sel)
		if owned:
			var specs := Label.new()
			specs.text = "Макс. %d км/ч · 0-100: %s с · л.с. %d" % [
				roundi(float(car.get("maxSpeed", 0.0)) * 3.6),
				str(car.get("zeroToHundred", "?")),
				int(car.get("hp", 0)),
			]
			specs.add_theme_font_size_override("font_size", 20)
			v.add_child(specs)
		for cc: Node in v.get_children():
			if cc is Control and not (cc is Button):
				(cc as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cars_box.add_child(panel)


func _rebuild_event() -> void:
	for c: Node in _nodes_box.get_children():
		c.free()
	for c: Node in _event_buttons.get_children():
		c.free()
	var st := events.status()
	var tk: Dictionary = Profile.event_state.get("tickets", {})
	var tickets := int(tk.get("count", 0))
	var progress: Variant = Profile.event_state.get("progress", null)
	for i: int in EventService.NODES.size():
		var node: Dictionary = EventService.NODES[i]
		var lbl := Label.new()
		var node_id := str(node["id"])
		var star_txt := ""
		if progress is Dictionary and (progress as Dictionary).has(node_id):
			var pr: Dictionary = (progress as Dictionary)[node_id]
			star_txt = " · финиш %d, звёзд %d" % [int(pr.get("rank", 0)), int(pr.get("stars", 0))]
		lbl.text = "%d. %s — место ≤ %d · +%d ₡ · +%d черт.%s" % [
			i + 1, str(node["title"]), int(node["targetPlace"]),
			int(node["cash"]), int(node["blueprints"]), star_txt,
		]
		lbl.add_theme_font_size_override("font_size", 20)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_nodes_box.add_child(lbl)

	_add_event_button("УЧАСТВОВАТЬ", st == "EntryOpen", _on_register)
	var next_node := _next_node_idx()
	_add_event_button(
		"СТАРТ УЗЛА %d" % (next_node + 1),
		next_node >= 0 and (st == "Registered" or st == "InProgress") and tickets > 0,
		func() -> void: _on_start_node(next_node),
	)
	_add_event_button("ЗАБРАТЬ НАГРАДУ", st == "RewardReady", _on_claim)
	_add_event_button("ПОВТОР ИЗ АРХИВА", st == "Archived", _on_restart_event)


## Временные строки карточки события — каждый refresh, без пересборки (AD-4).
func _update_event_info() -> void:
	var st := events.status()
	var tk: Dictionary = Profile.event_state.get("tickets", {})
	var tickets := int(tk.get("count", 0))
	var tnext := events.seconds_to_ticket()
	var inst: Dictionary = events.ensure_instance(Profile.now())
	var eid := str(inst.get("eventId", ""))
	var ev := SpecialEvents.by_id(eid)
	var line := "«%s» · %s · %d сут · состояние: %s · до: %s" % [
		str(ev.get("title", eid)), str(ev.get("family", "серия")),
		int(ev.get("days", 7)), st,
		_time_left(int(inst.get("closesAtUtc", 0))),
	]
	var loaner := str(Profile.event_state.get("loanerId", ""))
	if loaner != "":
		line += " · аренда: %s" % str(CarCatalog.get_car(loaner).get("name", loaner))
	line += " · награда: %s" % _reward_label(eid)
	var progress: Variant = Profile.event_state.get("progress", null)
	var done := 0
	if progress is Dictionary:
		done = (progress as Dictionary).size()
	line += " · узлов %d/%d" % [done, EventService.NODES.size()]
	_event_info.text = line + "\nБилеты: %d/%d%s · награда-недовыдача — компенсация %d (ужеOwned)" % [
		tickets, ProfileService.EVENT_TICKET_CAP,
		(" · +1 через %d:%02d" % [tnext / 60, tnext % 60]) if tnext > 0 else "",
		CarCatalog.EVENT_COMPENSATION_CASH,
	]


func _snd_node() -> Variant:
	return get_tree().root.get_node_or_null("Sound")


func _mk_vol_slider(parent: Control, title: String, is_music: bool) -> HSlider:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 20)
	col.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 100.0
	sl.step = 1.0
	sl.custom_minimum_size = Vector2(200, 0)
	sl.focus_mode = Control.FOCUS_NONE
	var snd: Variant = _snd_node()
	if snd != null:
		sl.value = snd.music_pct if is_music else snd.sfx_pct
	if is_music:
		sl.value_changed.connect(_on_music_vol)
	else:
		sl.value_changed.connect(_on_sfx_vol)
	col.add_child(sl)
	parent.add_child(col)
	return sl


func _on_music_vol(v: float) -> void:
	var s2: Variant = _snd_node()
	if s2 != null:
		s2.set_music_volume(v)


func _on_sfx_vol(v: float) -> void:
	var s2: Variant = _snd_node()
	if s2 != null:
		s2.set_sfx_volume(v)


func _mk_check(parent: Control, text: String, pressed: bool, flag: String) -> void:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.add_theme_font_size_override("font_size", 20)
	b.button_pressed = pressed
	b.toggled.connect(_on_ctl_flag.bind(flag))
	parent.add_child(b)


func _on_scheme_selected(idx: int) -> void:
	if idx >= 0 and idx < ControlSettings.SCHEMES.size():
		ControlSettings.scheme = ControlSettings.SCHEMES[idx]
		ControlSettings.save_settings()
		_msg = "Схема: %s" % str(ControlSettings.SCHEME_NAMES[ControlSettings.scheme])
		refresh()


func _on_gfx_selected(idx: int) -> void:
	if idx >= 0 and idx < QualityManager.PRESET_NAMES.size():
		QualityManager.preset = idx
		QualityManager.save_settings()
		_msg = "Графика: %s" % str(QualityManager.PRESET_NAMES[idx])
		refresh()


func _on_gfx_auto(v: bool) -> void:
	QualityManager.auto_scale = v
	QualityManager.save_settings()
	_msg = "Авто-FPS90: %s" % ("вкл" if v else "выкл")
	refresh()


func _on_gfx_fps(v: bool) -> void:
	QualityManager.show_fps = v
	QualityManager.save_settings()
	_msg = "FPS-счётчик: %s" % ("вкл" if v else "выкл")
	refresh()


func _on_sens_changed(v: float) -> void:
	ControlSettings.sensitivity = clampf(v, 0.5, 2.0)
	ControlSettings.save_settings()


func _on_ctl_flag(on: bool, flag: String) -> void:
	match flag:
		"autoGas":
			ControlSettings.auto_gas = on
		"invert":
			ControlSettings.invert = on
		"vibration":
			ControlSettings.vibration = on
		"strong":
			ControlSettings.vibration_strong = on
	ControlSettings.save_settings()


func _mk_flag(parent: Control, text: String, flag: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.add_theme_font_size_override("font_size", 20)
	b.toggled.connect(_on_vis_flag.bind(flag))
	parent.add_child(b)
	return b


func _mk_setup_slider(parent: Control, title: String, key: String) -> HSlider:
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lbl := Label.new()
	lbl.text = title
	lbl.add_theme_font_size_override("font_size", 18)
	col.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.custom_minimum_size = Vector2(180, 0)
	sl.focus_mode = Control.FOCUS_NONE
	if key == "downforce":
		sl.value_changed.connect(_on_df_changed)
	else:
		sl.value_changed.connect(_on_gear_changed)
	col.add_child(sl)
	parent.add_child(col)
	return sl


func _tune_car_id() -> String:
	return str(Profile.selected_car_id)


func _on_slot(idx: int) -> void:
	var slot := str(Tuning.SLOTS[idx])
	var cid := _tune_car_id()
	if cid == "":
		_msg = "Сначала выберите машину"
		refresh()
		return
	var r: Dictionary = Tuning.buy(Profile, cid, slot)
	if bool(r.get("ok", false)):
		_msg = "%s → ур.%d (−%d)" % [str(Tuning.SLOT_NAMES[slot]), int(r["level"]), int(r["cost"])]
	else:
		var why := str(r.get("reason", ""))
		if why == "cash":
			_msg = "Нужно %d наличных" % int(r.get("need", 0))
		elif why == "max":
			_msg = "%s: максимум ур.5" % str(Tuning.SLOT_NAMES[slot])
		else:
			_msg = "Покупка невозможна"
	refresh()


func _on_color(hex: String) -> void:
	var cid := _tune_car_id()
	if cid == "":
		_msg = "Сначала выберите машину"
		refresh()
		return
	Tuning.set_visual(Profile, cid, "color", hex)
	_msg = "Цвет кузова: %s" % hex
	refresh()


func _on_vis_flag(on: bool, flag: String) -> void:
	var cid := _tune_car_id()
	if cid == "":
		return
	Tuning.set_visual(Profile, cid, flag, on)
	_msg = "%s: %s" % [flag, "вкл" if on else "выкл"]
	refresh()


func _on_disc_cycle() -> void:
	var cid := _tune_car_id()
	if cid == "":
		return
	var cur := int(Tuning.visuals(Profile, cid).get("disc", 0))
	var nxt := (cur + 1) % Tuning.DISC_COLORS.size()
	Tuning.set_visual(Profile, cid, "disc", nxt)
	_msg = "Диски: цвет %d" % (nxt + 1)
	refresh()


func _on_df_changed(v: float) -> void:
	Tuning.set_setup(Profile, _tune_car_id(), "downforce", v)


func _on_gear_changed(v: float) -> void:
	Tuning.set_setup(Profile, _tune_car_id(), "gearing", v)


func _update_tuning() -> void:
	var cid := _tune_car_id()
	_tune_title.text = "ТЮНИНГ · %s" % (str(CarCatalog.get_car(cid).get("name", "—")) if cid != "" else "—")
	for i: int in _slot_btns.size():
		var slot := str(Tuning.SLOTS[i])
		var lvl := Tuning.level(Profile, cid, slot)
		var txt := "%s · ур.%d" % [str(Tuning.SLOT_NAMES[slot]), lvl]
		if lvl < Tuning.MAX_LEVEL:
			txt += " (%d₡)" % Tuning.cost_for(lvl)
		else:
			txt += " ★"
		_slot_btns[i].text = txt
	var vis := Tuning.visuals(Profile, cid)
	for i: int in _swatch_btns.size():
		_swatch_btns[i].set_pressed_no_signal(str(vis.get("color", "")) == _swatch_hex[i])
	_neon_btn.set_pressed_no_signal(bool(vis.get("neon", false)))
	_tint_btn.set_pressed_no_signal(bool(vis.get("tint", false)))
	_spoiler_btn.set_pressed_no_signal(bool(vis.get("spoiler", false)))
	_disc_btn.text = "Диски: %d" % (int(vis.get("disc", 0)) + 1)
	var st := Tuning.setup_vals(Profile, cid)
	_df_slider.set_value_no_signal(float(st["downforce"]))
	_gear_slider.set_value_no_signal(float(st["gearing"]))


func _reward_label(eid: String) -> String:
	var ev := SpecialEvents.by_id(eid)
	if ev.is_empty():
		return "—"
	if str(ev.get("rewardKind", "car")) == "car":
		var cid := str(ev.get("rewardCarId", ""))
		return str(CarCatalog.get_car(cid).get("name", cid))
	return "%d ₡" % int(ev.get("rewardValue", 0))


func _rebuild_archive() -> void:
	for c: Node in _archive_box.get_children():
		c.free()
	var shown := 0
	for a: Variant in Profile.event_archive:
		if shown >= 6:
			break
		if not (a is Dictionary):
			continue
		var inst: Variant = (a as Dictionary).get("instance", null)
		if not (inst is Dictionary):
			continue
		var eid := str((inst as Dictionary).get("eventId", ""))
		var ev := SpecialEvents.by_id(eid)
		if ev.is_empty():
			continue
		var b := Button.new()
		b.text = "↺ %s" % str(ev["title"])
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 22)
		var id_c := eid
		b.pressed.connect(func() -> void: _on_archive_restart(id_c))
		_archive_box.add_child(b)
		shown += 1
	_archive_box.visible = shown > 0


func _on_archive_restart(event_id: String) -> void:
	var res: Dictionary = events.activate_from_archive(event_id, Profile.now())
	if bool(res.get("ok", false)):
		_msg = "Повтор из архива: «%s» — отдельная попытка (Y.5)." % str(SpecialEvents.by_id(event_id).get("title", event_id))
	else:
		_msg = "Повтор недоступен: текущая серия Registered/InProgress — завершите её."
	refresh()


func _add_event_button(text: String, visible_: bool, handler: Callable) -> void:
	if not visible_:
		return
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(handler)
	_event_buttons.add_child(b)


func _next_node_idx() -> int:
	var progress: Variant = Profile.event_state.get("progress", null)
	for i: int in EventService.NODES.size():
		if not (progress is Dictionary) or not (progress as Dictionary).has(str(EventService.NODES[i]["id"])):
			return i
	return -1


func _time_left(until_unix: int) -> String:
	var left := until_unix - Profile.now()
	if left <= 0:
		return "закрыто"
	return "%d дн %d ч" % [left / 86400, (left % 86400) / 3600]


# --- Действия ---------------------------------------------------------------

func _on_buy(car_id: String) -> void:
	var r: Dictionary = Profile.try_purchase_car(car_id)
	if bool(r.get("ok", false)):
		_msg = "Куплено: %s (оба списания в журнале, requestId %s)" % [
			car_id, str(r.get("requestId", ""))
		]
	else:
		_msg = "Покупка отклонена: %s" % str(r.get("reason", "—"))
	call_deferred("refresh")


func _on_select(car_id: String) -> void:
	var r: Dictionary = Profile.select_car(car_id)
	_msg = "Выбрана %s" % car_id if bool(r.get("ok", false)) else "Выбор отклонён: %s" % str(r.get("reason", ""))
	call_deferred("refresh")


func _on_register() -> void:
	var r: Dictionary = events.register(Profile.now())
	_msg = "Регистрация принята" if bool(r.get("ok", false)) else "Регистрация: %s" % str(r.get("reason", "—"))
	call_deferred("refresh")


func _on_start_node(node_idx: int) -> void:
	if node_idx < 0:
		_msg = "Все узлы выполнены"
		refresh()
		return
	var r: Dictionary = events.reserve_attempt(node_idx, Profile.now())
	if bool(r.get("ok", false)):
		_msg = "Билет зарезервирован (attempt %s) — старт!" % str(r.get("attemptId", ""))
		refresh()
		get_tree().change_scene_to_file(RACE_SCENE)
	else:
		_msg = "Старт невозможен: %s" % str(r.get("reason", "—"))
		refresh()


func _on_claim() -> void:
	var r: Dictionary = events.claim_rewards(Profile.now())
	if bool(r.get("ok", false)):
		if bool(r.get("car", false)):
			_msg = "Машина %s получена!" % CarCatalog.EVENT_CAR_ID
		else:
			_msg = "Компенсация +%d (машина уже была)" % int(r.get("compensation", 0))
	else:
		_msg = "Выдача: %s" % str(r.get("reason", "—"))
	call_deferred("refresh")


func _on_restart_event() -> void:
	var r: Dictionary = events.restart_from_archive(Profile.now())
	_msg = "Новая попытка события открыта (прошлая сохранена в журнале)" if bool(r.get("ok", false)) else "Повтор: %s" % str(r.get("reason", "—"))
	call_deferred("refresh")


func _on_quick_race() -> void:
	# Чистая быстрая гонка: без карьерного индекса и без pending события.
	if str(Profile.event_state.get("pendingAttempt", "")) != "":
		events.cancel_attempt(Profile.now())
	Profile.pending_career_idx = -1
	Profile.pending_mode = "quick"
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_drift_race() -> void:
	# Дрифт (Часть8): 60 секунд, очки, множитель, звёзды5k/15k/30k.
	if str(Profile.event_state.get("pendingAttempt", "")) != "":
		events.cancel_attempt(Profile.now())
	Profile.pending_career_idx = -1
	Profile.pending_mode = "drift"
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_timeattack_race() -> void:
	# Время на круг (Часть8): соло, призрак лучшего круга.
	if str(Profile.event_state.get("pendingAttempt", "")) != "":
		events.cancel_attempt(Profile.now())
	Profile.pending_career_idx = -1
	Profile.pending_mode = "timeattack"
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_sprint_race() -> void:
	# Спринт (Часть8.4): точечный заезд на1 круг,3 соперника.
	if str(Profile.event_state.get("pendingAttempt", "")) != "":
		events.cancel_attempt(Profile.now())
	Profile.pending_career_idx = -1
	Profile.pending_mode = "sprint"
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_circular_race() -> void:
	# Циркулярная (Часть8.5):3 круга,4 соперника.
	if str(Profile.event_state.get("pendingAttempt", "")) != "":
		events.cancel_attempt(Profile.now())
	Profile.pending_career_idx = -1
	Profile.pending_mode = "circular"
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_career_race() -> void:
	# Pending события не должен утащить карьерную гонку в event-режим (R3.1).
	if str(Profile.event_state.get("pendingAttempt", "")) != "":
		events.cancel_attempt(Profile.now())
	var next_c := CareerService.next_event_idx(Profile.career_progress)
	if next_c < 0:
		_msg = "Карьера пройдена — все 50 событий"
		return
	Profile.pending_career_idx = next_c
	get_tree().change_scene_to_file(RACE_SCENE)


# --- Навигация (spec-006 M1): Android back / ESC — на стартовый экран ---------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(BOOT_SCENE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().change_scene_to_file(BOOT_SCENE)
