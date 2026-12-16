class_name QualityManager
## Графика (spec-007 G1, Части 4–5 / AA.2):4 пресета + авто-разрешение под
## стабильные 90 FPS (Dimensity 8300-Ultra). Статическое хранилище
## user://graphics.json. Применяется к Environment (гонка) и к viewport
## (scaling_3d_scale — внутреннее разрешение 3D до апскейла).

const PATH := "user://graphics.json"
const PRESET_NAMES := ["Низкая", "Средняя", "Высокая", "Ультра"]
## Границы scaling_3d_scale по пресету (AA.3: Performance не ниже ~0.85).
const PRESET_SCALE_MIN := [0.55, 0.70, 0.85, 1.0]
const PRESET_SCALE_MAX := [0.75, 0.90, 1.0, 1.0]
## Целевой FPS авто-разрешения (90 = 11.1 мс).
const TARGET_FPS := 90.0

static var preset: int = 2  # 0..3 = Низкая..Ультра (по умолчанию Высокая)
static var auto_scale: bool = true
static var show_fps: bool = false
static var _loaded := false


static func _static_init() -> void:
	load_settings()


static func load_settings() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not (data is Dictionary):
		return
	var d := data as Dictionary
	preset = clampi(int(d.get("preset", preset)), 0, PRESET_NAMES.size() - 1)
	auto_scale = bool(d.get("autoScale", auto_scale))
	show_fps = bool(d.get("showFps", show_fps))


static func save_settings() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({
			"preset": preset, "autoScale": auto_scale, "showFps": show_fps,
		}))


static func reset_for_test() -> void:
	preset = 2
	auto_scale = true
	show_fps = false
	_loaded = false


static func scale_min() -> float:
	return float(PRESET_SCALE_MIN[clampi(preset, 0, 3)])


static func scale_max() -> float:
	return float(PRESET_SCALE_MAX[clampi(preset, 0, 3)])


static func glow_enabled() -> bool:
	return preset >= 1  # bloom для неона — со Средней


static func shadows_enabled() -> bool:
	return preset >= 2  # тени луны — с Высокой


static func reflection_enabled() -> bool:
	return preset >= 2


static func particle_scale() -> float:
	# Множитель бюджета частиц (дождь/искры) по пресету.
	return [0.3, 0.6, 1.0, 1.0][clampi(preset, 0, 3)]


## Применяет пресет к Environment гонки (тонмап/глоу/туман/контраст).
static func apply_environment(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.glow_enabled = glow_enabled()
	env.glow_intensity = 0.9
	env.glow_strength = 1.0
	env.glow_bloom = 0.10
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 2.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.045, 0.06, 0.10)
	env.fog_density = 0.0035 if preset >= 2 else 0.006  # пресет-туман рисует дальше
	env.fog_sky_affect = 0.3
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.12
	env.adjustment_brightness = 1.0


## Текущее целевое разрешение (центр окна пресета, если авто выкл).
static func current_scale() -> float:
	if auto_scale:
		return clampf((scale_min() + scale_max()) * 0.5, scale_min(), scale_max())
	return scale_max()


## Шаг авто-разрешения по измеренному FPS (EMA): держим цель90 в границах.
static func auto_step(ema_fps: float, cur: float) -> float:
	var lo := scale_min()
	var hi := scale_max()
	if ema_fps < TARGET_FPS - 5.0:
		cur -= 0.03
	elif ema_fps > TARGET_FPS + 3.0:
		cur += 0.02
	return clampf(cur, lo, hi)
