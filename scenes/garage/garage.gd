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

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 10)
	scroll.add_child(root)

	var title := Label.new()
	title.text = "ГАРАЖ · «Каскад: Ночные заезды» · ТЕХНИЧЕСКАЯ СБОРКА (не финальная игра)"
	title.add_theme_font_size_override("font_size", 18)
	root.add_child(title)

	_stats = Label.new()
	root.add_child(_stats)

	_energy = Label.new()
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
	cars_title.text = "— МАШИНЫ —"
	cars_title.add_theme_font_size_override("font_size", 16)
	root.add_child(cars_title)

	_cars_box = VBoxContainer.new()
	_cars_box.add_theme_constant_override("separation", 8)
	root.add_child(_cars_box)

	var ev_title := Label.new()
	ev_title.text = "— СПЕЦСОБЫТИЕ (Y.5) —"
	ev_title.add_theme_font_size_override("font_size", 16)
	root.add_child(ev_title)

	_event_info = Label.new()
	_event_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_event_info)

	_nodes_box = VBoxContainer.new()
	root.add_child(_nodes_box)

	_event_buttons = HBoxContainer.new()
	_event_buttons.add_theme_constant_override("separation", 8)
	root.add_child(_event_buttons)

	_status = Label.new()
	_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	root.add_child(_status)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	var race_btn := Button.new()
	race_btn.text = "КАРЬЕРА · СОБЫТИЕ 1/50"
	race_btn.pressed.connect(_on_career_race)
	_career_btn = race_btn
	nav.add_child(race_btn)
	var boot_btn := Button.new()
	boot_btn.text = "НАЗАД"
	boot_btn.pressed.connect(func() -> void: get_tree().change_scene_to_file(BOOT_SCENE))
	nav.add_child(boot_btn)
	root.add_child(nav)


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
	_rebuild_cars()
	_rebuild_event()


func _rebuild_cars() -> void:
	for c: Node in _cars_box.get_children():
		c.free()
	for id: Variant in CarCatalog.all_ids():
		var car_id := str(id)
		var car: Dictionary = CarCatalog.get_car(car_id)
		var panel := PanelContainer.new()
		var v := VBoxContainer.new()
		panel.add_child(v)
		var head := Label.new()
		var owned: bool = Profile.owned_cars.has(car_id)
		var selected: bool = Profile.selected_car_id == car_id
		head.text = "%s · класс %s%s" % [
			str(car.get("name", car_id)), str(car.get("class", "?")),
			" · ВЫБРАНА" if selected else (" · ВЛАДЕЮ" if owned else ""),
		]
		v.add_child(head)
		var grant := str(car.get("grant", ""))
		if grant == "purchase" and not owned:
			var price_c := int(car.get("priceCash", 0))
			var price_b := int(car.get("priceBlueprints", 0))
			var have_b := int(Profile.blueprints.get(car_id, 0))
			var sum := Label.new()
			sum.text = "Наличные: %d / %d · Чертежи: %d / %d" % [Profile.cash, price_c, have_b, price_b]
			v.add_child(sum)
			var src := Label.new()
			src.text = "Путь к чертежам: %s" % str(car.get("source", "—"))
			src.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(src)
			var buy := Button.new()
			var can: bool = Profile.cash >= price_c and have_b >= price_b
			buy.text = "КУПИТЬ" if can else "КУПИТЬ (не хватает ресурсов)"
			buy.disabled = not can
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
			sel.pressed.connect(func() -> void: _on_select(car_id))
			v.add_child(sel)
		if owned:
			var specs := Label.new()
			specs.text = "Скорость %s · Разгон %s" % [str(car.get("maxSpeed", "?")), str(car.get("accel", "?"))]
			v.add_child(specs)
		_cars_box.add_child(panel)


func _rebuild_event() -> void:
	for c: Node in _nodes_box.get_children():
		c.free()
	for c: Node in _event_buttons.get_children():
		c.free()
	var st := events.status()
	var tk: Dictionary = Profile.event_state.get("tickets", {})
	var tickets := int(tk.get("count", 0))
	var tnext := events.seconds_to_ticket()
	var inst: Dictionary = events.ensure_instance(Profile.now())
	var line := "Событие %s · состояние: %s · до: %s" % [
		str(inst.get("eventId", "")), st,
		_time_left(int(inst.get("closesAtUtc", 0))),
	]
	var progress: Variant = Profile.event_state.get("progress", null)
	var done := 0
	if progress is Dictionary:
		done = (progress as Dictionary).size()
	line += " · узлов %d/%d" % [done, EventService.NODES.size()]
	_event_info.text = line + "\nБилеты: %d/%d%s · машина-приз: %s (выдача за все узлы; ужеOwned — компенсация %d)" % [
		tickets, ProfileService.EVENT_TICKET_CAP,
		(" · +1 через %d:%02d" % [tnext / 60, tnext % 60]) if tnext > 0 else "",
		str(CarCatalog.get_car(CarCatalog.EVENT_CAR_ID).get("name", "")),
		CarCatalog.EVENT_COMPENSATION_CASH,
	]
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


func _add_event_button(text: String, visible_: bool, handler: Callable) -> void:
	if not visible_:
		return
	var b := Button.new()
	b.text = text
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
