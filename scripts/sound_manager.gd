extends Node
## Процедурный звук (Часть 16 спеки) — без единого ассета: PCM генерируется
## в рантайме (AudioStreamWAV), шины Music/SFX, петли мотора/нитро/скрипа/ветра,
## SFX-набор, джинглы, ducking музыки, настройки громкости с сохранением.
##
## Подключение из игры: узел ищется строкой `/root/Sound` (автолоад "Sound"),
## чтобы скрипты не зависели от идентификатора автолоада при компиляции в
## headless-тестах (--script).

const SR := 22050
const SETTINGS_PATH := "user://audio_settings.json"

var music_pct := 70.0  # 0..100 (Часть16: меню70% / гонка60% — держим общий фейдер)
var sfx_pct := 80.0

var _streams: Dictionary = {}
var _loops: Dictionary = {}  # name -> AudioStreamPlayer (engine/nitro/drift/wind/siren)
var _pool: Array[AudioStreamPlayer] = []
var _pool_i := 0
var _music: AudioStreamPlayer
var _cur_music := ""
var _duck_t := 0.0
var _duck_lvl := 1.0
var _engine_on := false


func _ready() -> void:
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_music = AudioStreamPlayer.new()
	_music.name = "MusicPlayer"
	_music.bus = "Music"
	add_child(_music)
	for i: int in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.name = "Sfx%d" % i
		add_child(p)
		_pool.append(p)
	_load_settings()
	# Петли SFX: готовы к работе с первого кадра гонки.
	_make_loop("engine", _gen_engine(), true)
	_make_loop("exhaust", _gen_exhaust(), true)
	_make_loop("turbo", _gen_turbo(), true)
	_make_loop("nitro", _gen_nitro(), true)
	_make_loop("drift", _gen_drift(), true)
	_make_loop("wind", _gen_wind(), true)
	_make_loop("siren", _gen_siren(), true)
	for k: String in _loops:
		(_loops[k] as AudioStreamPlayer).playing = true
		(_loops[k] as AudioStreamPlayer).volume_db = -60.0
	# Глобальные клики кнопок (UI, Часть16.2).
	get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	if _duck_t > 0.0:
		_duck_t -= delta
		if _duck_t <= 0.0:
			_duck_lvl = 1.0
			_apply_music_gain()


# --- Микширование и настройки (16.3) ---------------------------------------

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")


func bus_idx(bus_name: String) -> int:
	return AudioServer.get_bus_index(bus_name)


func set_music_volume(pct: float) -> void:
	music_pct = clampf(pct, 0.0, 100.0)
	_apply_music_gain()
	_save_settings()


func set_sfx_volume(pct: float) -> void:
	sfx_pct = clampf(pct, 0.0, 100.0)
	var i := bus_idx("SFX")
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(sfx_pct, 0.01) / 100.0))
	_save_settings()


func _apply_music_gain() -> void:
	var i := bus_idx("Music")
	if i >= 0:
		var lin := maxf(music_pct, 0.01) / 100.0 * _duck_lvl
		AudioServer.set_bus_volume_db(i, linear_to_db(lin))


## Утюнка: музыка тише на level (0..1) на dur секунд (16.3 Ducking).
func duck(level: float, dur: float) -> void:
	_duck_lvl = clampf(level, 0.1, 1.0)
	_duck_t = maxf(_duck_t, dur)
	_apply_music_gain()


func _save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"music": music_pct, "sfx": sfx_pct}))


func _load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		set_music_volume(music_pct)
		set_sfx_volume(sfx_pct)
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS_PATH))
	if data is Dictionary:
		music_pct = clampf(float((data as Dictionary).get("music", music_pct)), 0.0, 100.0)
		sfx_pct = clampf(float((data as Dictionary).get("sfx", sfx_pct)), 0.0, 100.0)
	_apply_music_gain()
	var i := bus_idx("SFX")
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(sfx_pct, 0.01) / 100.0))


# --- Генерация PCM ----------------------------------------------------------

static func _s16_buf(n: int) -> PackedByteArray:
	var a := PackedByteArray()
	a.resize(n * 2)
	return a


## Тональный SFX: wave 0=синус, 1=пила, 2=квадрат; экспоненциальный спад.
static func _gen_tone(freq: float, dur: float, vol: float, wave: int, decay: float = 8.0) -> PackedByteArray:
	var n := int(dur * SR)
	var a := _s16_buf(n)
	for i: int in n:
		var t := float(i) / SR
		var ph := fmod(t * freq, 1.0)
		var v := 0.0
		match wave:
			0:
				v = sin(TAU * ph)
			1:
				v = 2.0 * ph - 1.0
			_:
				v = 1.0 if ph < 0.5 else -1.0
		var env := exp(-decay * t) * minf(t * SR / 64.0, 1.0)
		a.encode_s16(i * 2, int(clampf(v * vol * env, -1.0, 1.0) * 32767.0))
	return a


## Шумовой блок: однополюсный ФНЧ (cutoff01 0..1) + спад.
static func _gen_noise(dur: float, cutoff01: float, vol: float, decay: float = 0.0) -> PackedByteArray:
	var n := int(dur * SR)
	var a := _s16_buf(n)
	var lp := 0.0
	var coef := clampf(cutoff01, 0.01, 0.99)
	for i: int in n:
		var t := float(i) / SR
		var white := randf() * 2.0 - 1.0
		lp += coef * (white - lp)
		var env := 1.0
		if decay > 0.0:
			env = exp(-decay * t)
		a.encode_s16(i * 2, int(clampf(lp * vol * env, -1.0, 1.0) * 32767.0))
	return a


static func _stream_from_pcm(pcm: PackedByteArray, looped: bool) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = SR
	s.stereo = false
	s.data = pcm
	if looped:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = pcm.size() / 2
	return s


func _make_loop(key: String, pcm: PackedByteArray, hidden: bool) -> void:
	var p := AudioStreamPlayer.new()
	p.name = "Loop_%s" % key
	p.bus = "SFX"
	p.stream = _stream_from_pcm(pcm, true)
	p.volume_db = -60.0
	add_child(p)
	_streams[key] = p.stream
	_loops[key] = p


# --- Петли: мотор (3 слоя), нитро, скрип, ветер, сирена (16.2) --------------

func _gen_engine() -> PackedByteArray:
	# Низкий слой: пила на ~70Гц с гармониками, лёгкая модуляция — «громк».
	var dur := 0.5
	var n := int(dur * SR)
	var a := _s16_buf(n)
	for i: int in n:
		var t := float(i) / SR
		var ph := fmod(t * 70.0, 1.0)
		var v := (2.0 * ph - 1.0) * 0.5
		v += sin(TAU * ph * 2.0) * 0.25
		v += sin(TAU * (fmod(t * 141.0, 1.0))) * 0.12
		v *= 0.85 + 0.15 * sin(TAU * t * 6.0)
		a.encode_s16(i * 2, int(clampf(v * 0.7, -1.0, 1.0) * 32767.0))
	return a


func _gen_exhaust() -> PackedByteArray:
	# Средний слой: резонансный шум (выхлоп).
	var dur := 0.4
	var n := int(dur * SR)
	var a := _s16_buf(n)
	var lp := 0.0
	var bp := 0.0
	for i: int in n:
		var white := randf() * 2.0 - 1.0
		lp += 0.18 * (white - lp)
		bp += 0.35 * (lp - bp)
		var t := float(i) / SR
		var v := (lp - bp) * (0.8 + 0.2 * sin(TAU * t * 9.0))
		a.encode_s16(i * 2, int(clampf(v * 0.8, -1.0, 1.0) * 32767.0))
	return a


func _gen_turbo() -> PackedByteArray:
	# Высокий слой: свист турбины (тон ~2.4кГц + шум).
	var dur := 0.35
	var n := int(dur * SR)
	var a := _s16_buf(n)
	for i: int in n:
		var t := float(i) / SR
		var v := sin(TAU * 2400.0 * t) * 0.18
		v += (randf() * 2.0 - 1.0) * 0.05
		v *= 0.8 + 0.2 * sin(TAU * t * 11.0)
		a.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return a


func _gen_nitro() -> PackedByteArray:
	# Шипение + свист (16.2 Нитро).
	return _gen_noise(0.6, 0.75, 0.55, 0.0)


func _gen_drift() -> PackedByteArray:
	# Скрип шин: узкий полосовой шум ~2.5кГц (асфальт).
	var dur := 0.5
	var n := int(dur * SR)
	var a := _s16_buf(n)
	var lp1 := 0.0
	var lp2 := 0.0
	for i: int in n:
		var white := randf() * 2.0 - 1.0
		lp1 += 0.55 * (white - lp1)
		lp2 += 0.045 * (lp1 - lp2)
		var band := lp1 - lp2
		var t := float(i) / SR
		band *= 0.75 + 0.25 * sin(TAU * t * 17.0)
		a.encode_s16(i * 2, int(clampf(band * 1.4, -1.0, 1.0) * 32767.0))
	return a


func _gen_wind() -> PackedByteArray:
	# Ветер: низкочастотный шум.
	return _gen_noise(0.7, 0.12, 0.7, 0.0)


func _gen_siren() -> PackedByteArray:
	# Сирена:2 тона, зацикливание.
	var dur := 1.2
	var n := int(dur * SR)
	var a := _s16_buf(n)
	for i: int in n:
		var t := float(i) / SR
		var f := 700.0 if fmod(t, 1.0) < 0.5 else 950.0
		var v := sin(TAU * f * t) * 0.5
		a.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return a


# --- SFX одноразовые (16.2) -------------------------------------------------

func _play_pcm(pcm: PackedByteArray, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if _pool.is_empty():
		return  # вызов до _ready
	var p := _pool[_pool_i]
	if p == null:
		return
	_pool_i = (_pool_i + 1) % _pool.size()
	p.stream = _stream_from_pcm(pcm, false)
	p.volume_db = vol_db
	p.pitch_scale = pitch
	p.play()


func ui_click() -> void:
	_play_pcm(_gen_tone(1100.0 + randf() * 500.0, 0.07, 0.5, 2, 22.0), -6.0)
	ControlSettings.vibrate(10)  # UI (16.4)


func ui_error() -> void:
	_play_pcm(_gen_tone(180.0, 0.3, 0.6, 2, 9.0), -4.0)


func ui_purchase() -> void:
	# Звон покупки: арпеджио вверх.
	var parts: Array[PackedByteArray] = []
	var seq: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for f: float in seq:
		parts.append(_gen_tone(f, 0.16, 0.5, 0, 10.0))
	_play_pcm(_concat(parts), -4.0)


func ui_pickup() -> void:
	# «пшш» + звон (пикап нитро).
	var hiss := _gen_noise(0.18, 0.8, 0.5, 10.0)
	var chime := _gen_tone(1567.98, 0.3, 0.45, 0, 7.0)
	_play_pcm(_concat([hiss, chime]), -4.0)


func countdown_beep() -> void:
	_play_pcm(_gen_tone(800.0, 0.2, 0.7, 0, 6.0), -4.0)


func start_horn() -> void:
	_play_pcm(_gen_tone(1200.0, 0.5, 0.7, 1, 3.5), -2.0)


func jingle_win() -> void:
	# Мажорный джингл ~2с.
	var seq: Array[float] = [523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5, 1318.5]
	var parts: Array[PackedByteArray] = []
	for f: float in seq:
		parts.append(_gen_tone(f, 0.26, 0.55, 0, 4.0))
	_play_pcm(_concat(parts), -2.0)


func jingle_lose() -> void:
	# Минорный джингл ~1.5с.
	var seq: Array[float] = [392.0, 349.23, 311.13, 261.63]
	var parts: Array[PackedByteArray] = []
	for f: float in seq:
		parts.append(_gen_tone(f, 0.36, 0.5, 0, 3.0))
	_play_pcm(_concat(parts), -3.0)


func crash(intensity: float) -> void:
	# Металл: удар + звон, громкость от силы (0..1).
	var k := clampf(intensity, 0.1, 1.0)
	var hit := _gen_noise(0.12, 0.6, 0.9 * k, 22.0)
	var ring_n := 5
	var parts: Array[PackedByteArray] = [hit]
	for i: int in ring_n:
		parts.append(_gen_tone(700.0 + randf() * 1500.0, 0.1, 0.35 * k, 0, 26.0))
	_play_pcm(_concat(parts), linear_to_db(k))


static func _concat(parts: Array[PackedByteArray]) -> PackedByteArray:
	var out := PackedByteArray()
	for p: PackedByteArray in parts:
		out.append_array(p)
	return out


# --- Управление петлями из гонки --------------------------------------------

## Скорость/газ: питч1.0→2.0 по скорости (16.2), слои мотора по газу.
func set_engine(speed01: float, throttle: float) -> void:
	var s := clampf(speed01, 0.0, 1.0)
	var th := clampf(throttle, 0.0, 1.0)
	_engine_on = true
	var pitch := 1.0 + s
	var vol := -26.0 + 16.0 * maxf(th, s * 0.6)
	_set_loop("engine", vol, pitch)
	_set_loop("exhaust", vol - 5.0, pitch * 1.01)
	_set_loop("turbo", -34.0 + 26.0 * s, pitch * 2.0)
	_set_loop("wind", -50.0 + 34.0 * s, 1.0)


func engine_off() -> void:
	_engine_on = false
	for k: String in ["engine", "exhaust", "turbo", "wind"]:
		_set_loop(k, -60.0, 1.0)


func set_nitro(active: bool) -> void:
	if active:
		_set_loop("nitro", -8.0, 1.0)
		duck(0.8, 0.6)
	else:
		_set_loop("nitro", -60.0, 1.0)


func set_drift(intensity: float) -> void:
	var v := -60.0 + 46.0 * clampf(intensity, 0.0, 1.0)
	_set_loop("drift", v, 1.0)


func set_siren(active: bool) -> void:
	_set_loop("siren", -10.0 if active else -60.0, 1.0)


func _set_loop(key: String, vol_db: float, pitch: float) -> void:
	var p: Variant = _loops.get(key, null)
	if p == null:
		return
	p.volume_db = vol_db
	p.pitch_scale = pitch
	if not p.playing:
		p.play()


# --- Музыка (16.1): процедурные лупы + джинглы победы/поражения --------------

func play_music(kind: String) -> void:
	if _music == null:
		return  # вызов до _ready
	if _cur_music == kind and _music.playing:
		return
	_cur_music = kind
	_music.stream = _stream_from_pcm(_gen_music(kind), true)
	_music.volume_db = 0.0
	_music.play()


func stop_music() -> void:
	_cur_music = ""
	_music.stop()


## Процедурный трек: бас-паттерн + кик + хэт + лид, темп/характер по kind.
func _gen_music(kind: String) -> PackedByteArray:
	var bpm := 120.0
	var bars := 4
	var scale: Array[float] = [0, 3, 5, 7, 10]  # минорный пентатоник
	match kind:
		"race":
			bpm = 130.0
		"drift":
			bpm = 125.0
	var beat := 60.0 / bpm
	var total_t := beat * 4.0 * float(bars)
	var n := int(total_t * SR)
	var a := _s16_buf(n)
	var seed_base := hash(kind) % 97
	for i: int in n:
		var t := float(i) / SR
		var beat_f := t / beat
		var v := 0.0
		# Кик: на каждую долю.
		var beat_pos := fmod(t, beat)
		if beat_pos < 0.12:
			var kf := 140.0 * exp(-beat_pos * 28.0) + 45.0
			v += sin(TAU * kf * beat_pos) * exp(-beat_pos * 22.0) * 0.8
		# Хэт: восьмые, шум.
		var eighth := fmod(t, beat * 0.5)
		if eighth < 0.04:
			v += (randf() * 2.0 - 1.0) * exp(-eighth * 90.0) * 0.22
		# Бас: нота паттерна (2 удара).
		var bar_i := int(t / (beat * 4.0))
		var bass_note := scale[(bar_i * 2 + seed_base) % scale.size()]
		var bass_f := 55.0 * pow(2.0, float(bass_note) / 12.0)
		var bp := fmod(t, beat * 2.0)
		if bp < beat * 1.8:
			var bph := fmod(t * bass_f, 1.0)
			v += (2.0 * bph - 1.0) * 0.32 * (1.0 - bp / (beat * 2.0) * 0.5)
		# Лид: арпеджио по восьмым (для race/drift плотнее).
		var li := int(beat_f * 2.0)
		if kind != "menu" or li % 2 == 0:
			var ln := scale[(li + seed_base) % scale.size()]
			var lf := 220.0 * pow(2.0, float(ln) / 12.0)
			var lph := fmod(t * lf, 1.0)
			var env := exp(-fmod(t, beat * 0.5) * 9.0)
			v += sin(TAU * lph) * 0.16 * env
		# Мягкая общая спад-набегающая (без щелчка лупа).
		var edge := minf(minf(t * 8.0, 1.0), (total_t - t) * 8.0)
		v *= maxf(edge, 0.0)
		a.encode_s16(i * 2, int(clampf(v * 0.8, -1.0, 1.0) * 32767.0))
	return a


# --- Глобальные клики кнопок -------------------------------------------------

func _on_node_added(n: Node) -> void:
	if n is Button and not (n as Button).has_meta("sfx_wired"):
		(n as Button).set_meta("sfx_wired", true)
		(n as Button).pressed.connect(ui_click)
