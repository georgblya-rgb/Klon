extends Node3D
## Контроллер вертикального среза: одна полноценная гонка на тяжёлом ночном
## материале (мокрый асфальт, свет, трафик, нитро). Фазы RaceFlow:
## BLOCKED (нет энергии) → COUNTDOWN → RACING → FINISHED.
## Старт гонки резервирует энергию (Profile.begin/confirm/cancel — журнал AB.3),
## финиш выдаёт награды (Cash + гарантированные чертежи AA.4) и открывает экран результата.

enum Phase { BLOCKED, COUNTDOWN, RACING, FINISHED }

const LAPS := 3
const RIVAL_COUNT := 3
const TRAFFIC_COUNT := 5
const RACE_SCENE := "res://scenes/race/race.tscn"
const MENU_SCENE := "res://scenes/garage/garage.tscn"
## Режимы Части8: дрифт60с (пороги звёзд/награды), время на круг — соло.
const DRIFT_DURATION_S := 60.0
const DRIFT_STARS := [5000, 15000, 30000]
const DRIFT_CASH := [200, 600, 1200, 2000]

var phase: Phase = Phase.BLOCKED
var track: Track
var track_variant := 0  # индекс Track.VARIANTS (карьера задаёт)
var career_idx := -1  # событие карьеры (Часть 9), -1 = быстрая гонка
var prof: ProfileService
var player: PlayerCar
var rivals: Array[AiCar] = []
var traffic: Array[AiCar] = []
## Параметры режима (Часть8): круги/соперники зависят от _mode —
## спринт:1 круг, кольцо:4 соперника; дефолт (быстрая) — константы.
var _laps: int = LAPS
var _rival_count: int = RIVAL_COUNT
var cam: ChaseCam
var hud: RaceHud

var race_time_s: float = 0.0
var _lap_started_s: float = 0.0
var _best_lap_ms: int = 0
var _countdown_s: float = 0.0
var _cd_shown := -2  # последняя показанная цифра отсчёта (для бипов)
var _snd: Variant = null  # автолоад Sound (строковый поиск — без compile-зависимости)
var _mode := "quick"  # quick|drift|timeattack|sprint|circular (Часть8)
var _solo := false  # режим без соперников/трафика
var _drift_score := 0.0
var _drift_mult := 1
var _drift_time_left := 0.0
var _ghost_rec: Array[Transform3D] = []
var _ghost_best: Array[Transform3D] = []
var _ghost: Node3D = null
var _start_confirmed: bool = false
var _rank: int = 1
var _hud_tick: float = 0.0
var _energy_tick: float = 0.0
var _player_flags := {"drift": false, "nitro": false}


var events: EventService
var event_mode: bool = false
var event_node_idx: int = -1
var pause_overlay: PauseOverlay
var _paused: bool = false
## Авто-разрешение (spec-007 G1): EMA FPS и таймер шага + FPS-счётчик.
var _fps_ema: float = 90.0
var _res_timer_s: float = 0.0
var _fps_label: Label = null
## Линии скорости (spec-007 G2): полноэкранный квад со штриховым шейдером.
var _speed_fx_mat: ShaderMaterial = null
var _speed_fx_strength: float = 0.0  # отслеживаем сами: get_shader_parameter в headless отдаёт null


func _ready() -> void:
	# Автолоад Profile есть в обычном запуске; в --script-тестах может отсутствовать.
	prof = get_tree().root.get_node_or_null("Profile") as ProfileService
	if prof == null:
		prof = load("res://scripts/profile.gd").new() as ProfileService
		prof.name = "Profile"
		get_tree().root.add_child(prof)
	events = EventService.new(prof)
	# Режим события (Y.5): билет зарезервирован гаражем на controlled start —
	# гонка стартует без списания основной энергии.
	var pending_evt := str(prof.event_state.get("pendingAttempt", ""))
	event_mode = pending_evt != ""
	if event_mode:
		event_node_idx = int(prof.event_state.get("pendingNode", -1))
	# Карьера: одноразовый мост из гаража; трасса события — вариант из спеки.
	career_idx = prof.pending_career_idx
	prof.pending_career_idx = -1
	_mode = str(prof.pending_mode)
	prof.pending_mode = "quick"
	if _mode != "drift" and _mode != "timeattack" and _mode != "sprint" and _mode != "circular":
		_mode = "quick"
	# Параметры режимов (Часть8): спринт — точечный заезд на1 круг,
	# циркулярная —3 круга и4 соперника (8.4/8.5).
	if _mode == "sprint":
		_laps = 1
	elif _mode == "circular":
		_rival_count = 4
	_solo = _mode == "drift" or _mode == "timeattack"
	if career_idx >= 0:
		var cev: Dictionary = CareerService.event_at(career_idx)
		track_variant = int(cev.get("trackVariant", 0))
	elif event_mode:
		# Спецсобытие: своя трасса на серию и узел (Z: ротация маршрутов).
		var inst_v: Variant = prof.event_state.get("instance", null)
		var ev_id := ""
		if inst_v is Dictionary:
			ev_id = str((inst_v as Dictionary).get("eventId", ""))
		track_variant = SpecialEvents.track_variant_for(ev_id, maxi(event_node_idx, 0))
	_build_environment()
	track = Track.new()
	track.variant_idx = track_variant
	track.name = "Track"
	add_child(track)

	_spawn_cars()

	cam = ChaseCam.new()
	cam.name = "ChaseCam"
	add_child(cam)
	cam.set_target(player)

	var layer := CanvasLayer.new()
	layer.name = "HUDLayer"
	add_child(layer)
	hud = RaceHud.new()
	hud.name = "Hud"
	layer.add_child(hud)

	# Стартовое разрешение3D по пресету + FPS-счётчик (spec-007 G1).
	get_window().scaling_3d_scale = QualityManager.current_scale()
	_fps_label = Label.new()
	_fps_label.name = "FpsLabel"
	_fps_label.add_theme_font_size_override("font_size", 22)
	_fps_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.anchor_left = 1.0
	_fps_label.anchor_right = 1.0
	_fps_label.offset_left = -220.0
	_fps_label.offset_right = -12.0
	_fps_label.offset_top = 10.0
	_fps_label.offset_bottom = 42.0
	_fps_label.visible = QualityManager.show_fps
	layer.add_child(_fps_label)

	# Линии скорости/нитро: радиальные штрихи по краям (дешёвый пост-эффект).
	var fx := ColorRect.new()
	fx.name = "SpeedLines"
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.anchor_right = 1.0
	fx.anchor_bottom = 1.0
	var fx_shader := load("res://fx/speed_lines.gdshader") as Shader
	if fx_shader != null:
		_speed_fx_mat = ShaderMaterial.new()
		_speed_fx_mat.shader = fx_shader
		fx.material = _speed_fx_mat
		fx.color = Color(1, 1, 1, 0)
		layer.add_child(fx)
	hud.restart_requested.connect(_on_restart_requested)
	hud.retry_requested.connect(_on_retry)
	hud.menu_requested.connect(_on_menu)
	hud.shortage_close_requested.connect(_on_menu)
	hud.pause_requested.connect(_on_pause_open)
	_build_pause_overlay()

	player.lap_changed.connect(_on_player_lap)
	player.finished.connect(_on_player_finished)
	player.flags_changed.connect(_on_flags_changed)
	player.crashed.connect(_on_player_crashed)
	_snd = get_tree().root.get_node_or_null("Sound")
	if _snd != null:
		_snd.play_music("race")

	if event_mode:
		# Серия спецсобытия стартует без проверки основной энергии (Y.5).
		phase = Phase.COUNTDOWN
		_countdown_s = 3.4
		hud.show_countdown("3")
		hud.status_label.text = "СПЕЦСОБЫТИЕ · узел %d/%d" % [
			event_node_idx + 1, EventService.NODES.size()
		]
	else:
		# Гейт энергии: без зарезервированной стоимости — старт невозможен (AB.3/AA.5).
		var res: Dictionary = prof.begin_race_start()
		if bool(res.get("ok", false)):
			phase = Phase.COUNTDOWN
			_countdown_s = 3.4
			hud.show_countdown("3")
		else:
			phase = Phase.BLOCKED
			hud.show_shortage(
				int(res.get("have", 0)),
				prof.RACE_COST,
				prof.seconds_to_next()
			)
	_refresh_energy_label()


func _exit_tree() -> void:
	if _snd != null:
		_snd.engine_off()
		_snd.set_nitro(false)
		_snd.set_drift(0.0)
		_snd.stop_music()
	# Пауза не должна пережить сцену (get_tree().paused — глобальное состояние).
	if _paused:
		set_paused(false)
	# Отмена до подтверждения (выход в меню во время отсчёта) — возврат резерва.
	if not _start_confirmed and prof != null:
		if event_mode and events != null:
			events.cancel_attempt(prof.now())
		else:
			prof.cancel_race_start()


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	var env := Environment.new()
	# Ночное небо города: глубокий синий горизонт + городской тёплый подсвет.
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.010, 0.014, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.38, 0.56)
	env.ambient_light_energy = 0.60
	# Пресет-постобработка (spec-007 G1): ACES, glow/бум для неона, туман, контраст.
	QualityManager.apply_environment(env)
	we.environment = env
	add_child(we)

	# Луна: тени кузовов включаются с пресета High (бюджет mobile).
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.rotation_degrees = Vector3(-52, 40, 0)
	moon.light_color = Color(0.55, 0.66, 0.85)
	moon.light_energy = 0.45 if QualityManager.shadows_enabled() else 0.35
	moon.shadow_enabled = QualityManager.shadows_enabled()
	if moon.shadow_enabled:
		moon.directional_shadow_max_distance = 120.0
		moon.directional_shadow_split_1 = 0.12
		moon.directional_shadow_split_2 = 0.30
	add_child(moon)


func _spawn_cars() -> void:
	player = PlayerCar.new()
	player.name = "PlayerCar"
	add_child(player)
	# Выбранная машина (Y.3/R3.2); аренда спецсобытия (Z) заменяет её в серии.
	var pcid := str(prof.selected_car_id)
	if event_mode:
		var loaner := str(prof.event_state.get("loanerId", ""))
		if loaner != "" and CarCatalog.get_car(loaner).size() > 0:
			pcid = loaner
	var vis: Dictionary = Tuning.visuals(prof, pcid)
	var paint := Color(0.12, 0.55, 0.9)
	var col := str(vis.get("color", ""))
	if col != "" and Color.html_is_valid(col):
		paint = Color.html(col)
	player.setup_car(track, "player", paint, true, vis)
	var car_def: Dictionary = CarCatalog.get_car(pcid)
	if not car_def.is_empty():
		# Тюнинг (Часть13): апгрейды + setup-слайдеры к базе каталога.
		var st: Dictionary = Tuning.setup_vals(prof, pcid)
		var gearing := float(st["gearing"])
		var downforce := float(st["downforce"])
		var base_spd := float(car_def.get("maxSpeed", player.max_speed))
		var base_acc := float(car_def.get("baseAccel", player.base_accel))
		player.max_speed = base_spd * Tuning.speed_mult(prof, pcid) * (1.0 - 0.05 * gearing)
		player.base_accel = base_acc * Tuning.accel_mult(prof, pcid) * (1.0 + 0.10 * gearing)
		player.grip_scale = Tuning.grip_mult(prof, pcid) * (1.0 + 0.30 * downforce)
		player.brake_scale = Tuning.brake_mult(prof, pcid)
	var g: Dictionary = track.grid_transform(2, 0.0)
	player.reset_for_grid(g["pos"], g["yaw"], int(g["idx"]))

	var rival_paints: Array[Color] = [
		Color(0.85, 0.18, 0.22),
		Color(0.95, 0.65, 0.12),
		Color(0.2, 0.75, 0.6),
		Color(0.6, 0.35, 0.9),
	]
	var rival_lanes: Array[float] = [0.0, 2.4, -2.4, 4.4]
	var rival_speeds: Array[float] = [38.0, 40.0, 41.5, 39.5]
	var n := track.sample_count()
	for i in (0 if _solo else _rival_count):
		var car := AiCar.new()
		car.name = "Rival%d" % i
		add_child(car)
		car.setup_ai(track, "rival%d" % i, rival_paints[i], AiCar.Role.RIVAL, rival_speeds[i], rival_lanes[i])
		# Rubber-band (Часть6): соперники держат дистанцию к игроку.
		car.rubber_anchor = player
		var idx: int = (n - 6 - i * 5) % n
		var rg: Dictionary = track.grid_transform(idx, rival_lanes[i])
		car.reset_for_grid(rg["pos"], rg["yaw"], int(rg["idx"]))
		rivals.append(car)

	for i in (0 if _solo else TRAFFIC_COUNT):
		var tcar := AiCar.new()
		tcar.name = "Traffic%d" % i
		add_child(tcar)
		var shade := 0.35 + 0.12 * float(i % 4)
		tcar.setup_ai(
			track, "traffic%d" % i,
			Color(shade, shade, shade * 1.08),
			AiCar.Role.TRAFFIC, 14.0 + float(i % 3) * 2.0, 3.1
		)
		var tidx: int = (30 + i * 34) % n
		var tg: Dictionary = track.grid_transform(tidx, 3.1)
		tcar.reset_for_grid(tg["pos"], tg["yaw"], int(tg["idx"]))
		traffic.append(tcar)

	# Стартовая сетка: ИИ-машины стоят до «ПУСК!» — иначе соперники едут
	# уже на отсчёте и задевают стоящего игрока (бета-тест: v0≈5 м/с в
	# test_nitro_pushes_without_throttle). Снимаётся при переходе в RACING.
	_set_cars_held(true)


## Заморозка/разморозка ИИ-машин (соперники + трафик) на старте.
func _set_cars_held(held: bool) -> void:
	for c in rivals:
		c.set_physics_process(not held)
	for c in traffic:
		c.set_physics_process(not held)


func _process(dt: float) -> void:
	# Динамическое разрешение под90 FPS (AA.2): EMA FPS → scaling_3d_scale
	# в границах пресета, шаг каждые0.5с. Без авто — фикс верхней границы.
	if dt <= 0.0:
		return
	_fps_ema = lerpf(_fps_ema, 1.0 / dt, 0.04)
	if _speed_fx_mat != null and player != null:
		var sp: float = player.speed_ms()
		var want: float = clampf((sp - 26.0) / 24.0, 0.0, 1.0) * 0.5
		if player.nitro_active:
			want = maxf(want, 0.85)
		_speed_fx_strength = lerpf(_speed_fx_strength, want, clampf(dt * 6.0, 0.0, 1.0))
		_speed_fx_mat.set_shader_parameter("strength", _speed_fx_strength)
	if _fps_label != null and _fps_label.visible:
		_fps_label.text = "%d FPS · x%.2f" % [int(_fps_ema + 0.5), get_window().scaling_3d_scale]
	_res_timer_s += dt
	if _res_timer_s < 0.5:
		return
	_res_timer_s = 0.0
	var vp := get_window()
	if QualityManager.auto_scale:
		vp.scaling_3d_scale = QualityManager.auto_step(_fps_ema, vp.scaling_3d_scale)
	else:
		vp.scaling_3d_scale = QualityManager.scale_max()


func _physics_process(dt: float) -> void:
	match phase:
		Phase.BLOCKED:
			return
		Phase.COUNTDOWN:
			_countdown_s -= dt
			var shown := int(ceil(_countdown_s - 0.4))
			if shown >= 1:
				hud.show_countdown(str(shown))
			else:
				hud.show_countdown("ПУСК!")
			var cd_key := maxi(shown, 0)
			if shown < 1:
				cd_key = -1  # «ПУСК!»
			if cd_key != _cd_shown:
				_cd_shown = cd_key
				if _snd != null:
					if cd_key >= 1 and cd_key <= 3:
						_snd.countdown_beep()
					elif cd_key == -1:
						_snd.start_horn()
			if _countdown_s <= 0.0:
				_start_confirmed = true
				if event_mode:
					events.confirm_attempt(prof.now())
				else:
					prof.confirm_race_start()
				hud.hide_countdown()
				phase = Phase.RACING
				_set_cars_held(false)  # «ПУСК!» — ИИ стартует вместе с игроком.
				race_time_s = 0.0
				if _mode == "drift":
					_drift_time_left = DRIFT_DURATION_S
				_lap_started_s = 0.0
		Phase.RACING:
			race_time_s += dt
			_check_finish()
			if _snd != null:
				# Мотор/скрип/ветер по скорости и газу (16.2).
				var s01 := clampf(player.speed_ms() / 60.0, 0.0, 1.0)
				var th := 1.0 if Input.is_action_pressed("throttle") else 0.0
				_snd.set_engine(s01, th)
				_snd.set_drift(1.0 if player.drift_active else 0.0)
			if _mode == "drift":
				_drift_tick(dt)
			elif _mode == "timeattack":
				_ta_tick(dt)
			_update_positions()
			_check_lap_times()
		Phase.FINISHED:
			pass

	_update_hud(dt)


func _check_finish() -> void:
	if player.lap >= _laps and not player.finished_flag:
		player.mark_finished()


func _on_player_finished() -> void:
	if phase != Phase.RACING:
		return
	phase = Phase.FINISHED
	_update_positions()
	var win := _rank == 1
	if event_mode:
		win = _rank <= int(EventService.NODES[clampi(event_node_idx, 0, EventService.NODES.size() - 1)]["targetPlace"])
	elif career_idx >= 0:
		win = _rank <= int(CareerService.event_at(career_idx).get("targetPlace", 1))
	if _snd != null:
		_snd.engine_off()
		_snd.set_nitro(false)
		_snd.set_drift(0.0)
		if win:
			_snd.jingle_win()
		else:
			_snd.jingle_lose()
	var time_ms := int(race_time_s * 1000.0)
	var reward: Dictionary
	if event_mode:
		# Награда узла события (R3.1): без основной награды гонки — без двойного дипа.
		var eres: Dictionary = events.complete_node(_rank, prof.now())
		reward = {
			"cash": int(eres.get("cash", 0)),
			"blueprints": int(eres.get("blueprints", 0)),
			"event": true,
			"completed": bool(eres.get("completed", false)),
			"stars": int(eres.get("stars", 0)),
		}
	elif career_idx >= 0:
		# Карьера (Часть 9): условие по позиции → звёзды, награда события,
		# машина-веха; повтор без дубля денег (max звёзд в профиле).
		var cev: Dictionary = CareerService.event_at(career_idx)
		var stars := CareerService.stars_for(_rank, int(cev.get("targetPlace", 0)))
		var cres: Dictionary = prof.complete_career_event(
			career_idx, stars, int(cev.get("cash", 0)), str(cev.get("carReward", "")),
		)
		reward = {
			"cash": int(cres.get("cash", 0)),
			"blueprints": int(cres.get("blueprints", 0)),
			"career": true,
			"stars": stars,
			"completed": bool(cres.get("ok", false)),
		}
	else:
		reward = prof.grant_race_rewards(_rank, _best_lap_ms)
	var headline := ""
	if _mode == "timeattack":
		headline = "ВРЕМЯ НА КУГ · кругов %d" % _laps
	hud.show_result(_rank, _rival_count + 1, time_ms, _best_lap_ms, reward, headline)
	hud.set_energy(prof.energy, prof.ENERGY_CAP, prof.seconds_to_next())


func _on_player_lap(lap: int) -> void:
	if phase != Phase.RACING:
		return
	var lap_ms := int((race_time_s - _lap_started_s) * 1000.0)
	_lap_started_s = race_time_s
	var was_best := lap_ms > 0 and (_best_lap_ms == 0 or lap_ms < _best_lap_ms)
	if was_best:
		_best_lap_ms = lap_ms
	if _mode == "timeattack":
		# Призрак (Часть8): записанный лучший круг играет следующим кругом.
		if was_best and _ghost_rec.size() > 0:
			_ghost_best = _ghost_rec.duplicate()
		_ghost_rec = []
		_respawn_ghost()
	if lap >= _laps:
		player.mark_finished()


func _check_lap_times() -> void:
	pass  # время круга обновляется в _on_player_lap


func _on_flags_changed(drift: bool, nitro: bool) -> void:
	var prev_nitro := bool(_player_flags["nitro"])
	var prev_drift := bool(_player_flags["drift"])
	_player_flags["drift"] = drift
	_player_flags["nitro"] = nitro
	hud.set_flags(drift, nitro)
	if _snd != null:
		_snd.set_nitro(nitro)  # шипение + утюнка музыки (16.3)
	# Вибрация (16.4): нитро50мс, старт дрифта30мс.
	if nitro and not prev_nitro:
		ControlSettings.vibrate(50)
	if drift and not prev_drift:
		ControlSettings.vibrate(30)


func _on_player_crashed(intensity: float) -> void:
	if _snd != null:
		_snd.crash(intensity)
		_snd.duck(0.75, 0.4)
	ControlSettings.vibrate(100)  # столкновение — сильная (16.4)


func _unhandled_input(event: InputEvent) -> void:
	# Пауза с геймпада (Start) и клавиши P — Часть7/8.
	if event.is_action_pressed("pause"):
		_on_pause_open()


# --- Режимы Части8: дрифт и время на круг ----------------------------------


func _drift_tick(dt: float) -> void:
	_drift_time_left = maxf(_drift_time_left - dt, 0.0)
	if player.drift_active:
		_drift_mult = mini(1 + int(_drift_score / 10000.0), 5)
		_drift_score += player.speed_ms() * dt * 12.0 * float(_drift_mult)
	hud.status_label.text = "ДРИФТ · %.1f с · %d очков · ×%d" % [
		_drift_time_left, int(_drift_score), _drift_mult,
	]
	if _drift_time_left <= 0.0:
		_finish_drift()


func _finish_drift() -> void:
	if phase != Phase.RACING:
		return
	phase = Phase.FINISHED
	hud.hide_countdown()
	var stars := 0
	if _drift_score >= float(DRIFT_STARS[2]):
		stars = 3
	elif _drift_score >= float(DRIFT_STARS[1]):
		stars = 2
	elif _drift_score >= float(DRIFT_STARS[0]):
		stars = 1
	var cash := int(DRIFT_CASH[stars])
	prof.cash += cash
	prof.races_played += 1
	var reward := {"cash": cash, "blueprints": 1 if stars > 0 else 0}
	if stars > 0:
		var cid := str(prof.selected_car_id)
		prof.blueprints[cid] = int(prof.blueprints.get(cid, 0)) + 1
	prof.save_now()
	prof.profile_changed.emit()
	if _snd != null:
		_snd.engine_off()
		_snd.set_nitro(false)
		_snd.set_drift(0.0)
		if stars > 0:
			_snd.jingle_win()
		else:
			_snd.jingle_lose()
	var stars_txt := "★".repeat(stars) + "☆".repeat(3 - stars)
	hud.show_result(0, 0, int(race_time_s * 1000.0), 0, reward,
		"ДРИФТ · %d очков · %s" % [int(_drift_score), stars_txt])


func _ta_tick(_dt: float) -> void:
	# Запись траектории для призрака + строка состояния круга (Часть8).
	_ghost_rec.append(player.global_transform)
	var lap_no := clampi(player.lap + 1, 1, _laps)
	var cur_ms := int((race_time_s - _lap_started_s) * 1000.0)
	var show_best := _best_lap_ms
	if show_best <= 0:
		show_best = int(prof.best_lap_ms)
	hud.status_label.text = "КРУГ %d/%d · %s · лучший: %s" % [
		lap_no, _laps, _fmt_lap(cur_ms), _fmt_lap(show_best),
	]
	if _ghost != null and _ghost_best.size() > 0:
		var gi := clampi(int((race_time_s - _lap_started_s) * 60.0), 0, _ghost_best.size() - 1)
		_ghost.global_transform = _ghost_best[gi]


func _fmt_lap(ms: int) -> String:
	if ms <= 0:
		return "—"
	var total_s := ms / 1000
	return "%d:%02d.%d" % [total_s / 60, total_s % 60, (ms % 1000) / 100]


func _respawn_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	if _mode != "timeattack" or _ghost_best.is_empty():
		return
	_ghost = Node3D.new()
	_ghost.name = "Ghost"
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(CarBody.BODY_W, 1.05, CarBody.BODY_L)
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.4, 0.9, 1.0, 0.35)
	mi.material_override = mat
	_ghost.add_child(mi)
	add_child(_ghost)


func _update_positions() -> void:
	var best := player.race_progress()
	_rank = 1
	for r in rivals:
		if r.race_progress() > best:
			_rank += 1


func _update_hud(dt: float) -> void:
	if hud == null:
		return
	hud.set_speed(player.speed_kmh())
	var throttle: float = player.last_throttle
	if player.nitro_active:
		throttle = 1.0
	hud.set_thrust(throttle, player.nitro_active)

	_hud_tick -= dt
	if _hud_tick <= 0.0:
		_hud_tick = 0.2
		var info: Dictionary = track.next_sector_info(player.sample_idx)
		hud.set_sector(int(info["sector"]), str(info["turn"]))
		hud.set_lap(player.lap + 1, _laps)
		hud.set_place(_rank, _rival_count + 1)
		hud.set_time_ms(int(race_time_s * 1000.0))

	_energy_tick -= dt
	if _energy_tick <= 0.0:
		_energy_tick = 1.0
		_refresh_energy_label()


func _refresh_energy_label() -> void:
	var before := prof.energy
	prof.catch_up_regen(prof.now())
	if prof.energy != before:
		prof.save_now()
	hud.set_energy(prof.energy, prof.ENERGY_CAP, prof.seconds_to_next())


# --- Действия UI ------------------------------------------------------------

func _on_restart_requested() -> void:
	# Mid-track restart: последний якорь, без засчёта промежуточного финиша.
	player.respawn_at_anchor()
	cam.hard_cut()


func _on_retry() -> void:
	if event_mode:
		# Билет уже потрачен: новая попытка резервируется из гаража (Y.5).
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	if prof != null:
		prof.pending_mode = _mode
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


# --- Пауза (Часть 7.1, spec-006 M1) ------------------------------------


func _build_pause_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PauseLayer"
	layer.layer = 6
	# Узел-родитель ALWAYS: оверлей живёт, пока дерево сцены приостановлено.
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)
	pause_overlay = PauseOverlay.new()
	pause_overlay.name = "PauseOverlay"
	layer.add_child(pause_overlay)
	pause_overlay.open_requested.connect(_on_pause_open)
	pause_overlay.resume_requested.connect(func() -> void: set_paused(false))
	pause_overlay.restart_requested.connect(_on_pause_restart)
	pause_overlay.menu_requested.connect(_on_pause_menu)


func _on_pause_open() -> void:
	# Android back может прийти дважды (GO_BACK ×2) — «только открыть».
	if phase == Phase.COUNTDOWN or phase == Phase.RACING:
		set_paused(true)


func set_paused(p: bool) -> void:
	_paused = p
	get_tree().paused = p
	if pause_overlay != null:
		pause_overlay.visible = p
	if _snd != null:
		if p:
			_snd.engine_off()
			_snd.set_drift(0.0)
			_snd.set_nitro(false)


func _on_pause_restart() -> void:
	set_paused(false)
	if event_mode:
		# Билет потрачен: повтор только из гаража (Y.5).
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	if career_idx >= 0 and prof != null:
		prof.pending_career_idx = career_idx
	if prof != null:
		prof.pending_mode = _mode
	get_tree().change_scene_to_file(RACE_SCENE)


func _on_pause_menu() -> void:
	set_paused(false)
	get_tree().change_scene_to_file(MENU_SCENE)


# --- Тестовые хуки (headless CI) -------------------------------------------

## Достраивает гонку до финиша тем же кодом, что и обычный проход.
func debug_finish_race() -> void:
	if phase == Phase.COUNTDOWN:
		_start_confirmed = true
		if event_mode:
			events.confirm_attempt(prof.now())
		else:
			prof.confirm_race_start()
		hud.hide_countdown()
		phase = Phase.RACING
		_set_cars_held(false)
	if phase != Phase.RACING:
		return
	player.lap = _laps
	_check_finish()


func get_state() -> Dictionary:
	return {
		"phase": phase,
		"rank": _rank,
		"raceTime": race_time_s,
		"playerLap": player.lap,
		"playerProgress": player.race_progress(),
		"energy": prof.energy,
	}
