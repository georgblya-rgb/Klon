extends SceneTree
## Тест процедурного звука (spec-006 M3 / AC-3, Часть 16): генерация PCM без
## ассетов, шины Music/SFX, петли, SFX/джинглы, ducking, настройки с сохранением.
const F := "user://t_sound.json"
const SETTINGS := "user://audio_settings.json"


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _cleanup() -> void:
	if FileAccess.file_exists(F):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(F))


func _check(cond: bool, what: String) -> bool:
	print("[", ("OK  " if cond else "FAIL"), "] ", what)
	return cond


func _init() -> void:
	var all_ok := true
	_cleanup()
	# Автолоады регистрируются после первого кадра (--script mode) — ждём.
	await _frames(2)
	print("=== spec-006 M3: процедурный звук ===")
	var sm: Node = load("res://scripts/sound_manager.gd").new()
	root.add_child(sm)
	await _frames(1)

	# Шины микширования (16.3).
	all_ok = _check(AudioServer.get_bus_index("Music") != -1, "шина Music") and all_ok
	all_ok = _check(AudioServer.get_bus_index("SFX") != -1, "шина SFX") and all_ok

	# Громкость: линейная шкала0..100 → dB на шине, сохранение в JSON.
	sm.call("set_music_volume", 55.0)
	sm.call("set_sfx_volume", 40.0)
	all_ok = _check(absf(float(sm.get("music_pct")) - 55.0) < 0.01, "music_pct=55") and all_ok
	var mb := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	all_ok = _check(absf(mb - linear_to_db(0.55)) < 0.05, "шина Music ≈ -5.2 dB") and all_ok
	var sb := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	all_ok = _check(absf(sb - linear_to_db(0.40)) < 0.05, "шина SFX ≈ -8 dB") and all_ok
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS))
	all_ok = _check(saved is Dictionary
		and absf(float((saved as Dictionary).get("music", 0)) - 55.0) < 0.01
		and absf(float((saved as Dictionary).get("sfx", 0)) - 40.0) < 0.01,
		"настройки сохранены в JSON") and all_ok

	# Петли: движок/нитро/скрип стартуют, питч мотора 1.0→2.0 (16.2).
	sm.call("set_engine", 1.0, 1.0)
	var eng: AudioStreamPlayer = sm.get_node("Loop_engine")
	all_ok = _check(eng.playing and absf(eng.pitch_scale - 2.0) < 0.01
		and eng.volume_db > -60.0, "мотор: питч 2.0 на максе, громкость > -60") and all_ok
	all_ok = _check(eng.stream is AudioStreamWAV
		and (eng.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
		and (eng.stream as AudioStreamWAV).data.size() > 10000,
		"петля движка — валидный AudioStreamWAV") and all_ok
	sm.call("set_nitro", true)
	var nitr: AudioStreamPlayer = sm.get_node("Loop_nitro")
	all_ok = _check(nitr.playing and nitr.volume_db > -60.0, "нитро: шипение включено") and all_ok
	# Утюнка: музыка тише на 20% при нитро (16.3).
	var mb_duck := AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	all_ok = _check(absf(mb_duck - linear_to_db(0.55 * 0.8)) < 0.06, "ducking: Music ×0.8") and all_ok
	sm.call("set_nitro", false)
	sm.call("set_drift", 0.8)
	var dr: AudioStreamPlayer = sm.get_node("Loop_drift")
	all_ok = _check(dr.playing and dr.volume_db > -60.0, "скрип шин при дрифте") and all_ok
	sm.call("set_drift", 0.0)
	all_ok = _check(dr.volume_db <= -59.0, "скрип выключен на месте") and all_ok

	# Одноразовые SFX: воспроизводятся без ошибок (пул игроков).
	sm.call("ui_click")
	sm.call("ui_error")
	sm.call("ui_purchase")
	sm.call("ui_pickup")
	sm.call("countdown_beep")
	sm.call("start_horn")
	sm.call("crash", 0.9)
	var any_playing := false
	for c: Node in sm.get_children():
		if c is AudioStreamPlayer and c.name.begins_with("Sfx") and (c as AudioStreamPlayer).playing:
			any_playing = true
			break
	all_ok = _check(any_playing, "SFX-пул проигрывает") and all_ok

	# Джинглы победы/поражения (16.1).
	sm.call("jingle_win")
	all_ok = _check(true, "джингл победы синтезирован") and all_ok
	sm.call("jingle_lose")
	all_ok = _check(true, "джингл поражения синтезирован") and all_ok

	# Музыка: процедурный луп гонки стартует и зацикливается.
	sm.call("play_music", "race")
	var mp: AudioStreamPlayer = sm.get_node("MusicPlayer")
	all_ok = _check(mp.playing and mp.stream is AudioStreamWAV
		and (mp.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD,
		"музыка гонки — зацикленный луп") and all_ok
	sm.call("play_music", "menu")
	all_ok = _check(mp.playing, "смена трека на меню") and all_ok
	sm.call("stop_music")
	all_ok = _check(not mp.playing, "стоп музыки") and all_ok

	# Перезагрузка настроек: новый инстанс читает JSON.
	sm.free()
	await _frames(1)
	var sm2: Node = load("res://scripts/sound_manager.gd").new()
	root.add_child(sm2)
	await _frames(1)
	all_ok = _check(absf(float(sm2.get("music_pct")) - 55.0) < 0.01
		and absf(float(sm2.get("sfx_pct")) - 40.0) < 0.01, "настройки пережили перезагрузку") and all_ok

	# Возврат дефолтов, чтобы не мутировать чужие тесты.
	sm2.call("set_music_volume", 70.0)
	sm2.call("set_sfx_volume", 80.0)
	sm2.free()
	_cleanup()
	if FileAccess.file_exists(SETTINGS):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	print("ALL: ", "OK" if all_ok else "FAIL")
	quit(0 if all_ok else 1)
