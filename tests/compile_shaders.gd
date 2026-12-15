extends SceneTree
## Компиляция всех .gdshader headless (скилл godot-shaders, Pattern 4):
## dummy-рендерер выполняет шейдерный компилятор Godot — синтаксис/бUILTIN'ы
## проверяются без GPU. Вывод «SHADER ERROR» ищет CI (grep), код выхода = 0
## при успешной компиляции, 1 — если ресурс не загрузился.
## Запуск: godot --headless --path . --script res://tests/compile_shaders.gd

var failed: int = 0


func _initialize() -> void:
	var paths := _find("res://", "gdshader")
	for path in paths:
		print("compiling ", path)
		var shader := load(path) as Shader
		if shader == null:
			push_error("BROKEN " + path)
			failed += 1
			continue
		shader.get_shader_uniform_list()  # форсирует компиляцию
	print("Compiled %d shaders" % paths.size())
	quit(1 if failed > 0 else 0)


func _find(dir: String, ext: String) -> PackedStringArray:
	var found := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == ext:
			found.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			found.append_array(_find(dir.path_join(sub), ext))
	return found
