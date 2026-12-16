extends SceneTree
## AC-2 (specs/005-nitro-scroll-fixes): гараж — refresh() НЕ перестраивает
## карточки без изменения профиля (иначе free() каждую секунду обрывает drag —
## дефект «список не листается»), перестраивает после profile_changed,
## mouse_filter (IGNORE у карточек, STOP у кнопок), ScrollContainer с контентом
## выше вьюпорта, позиция скролла сохраняется через пересборку.
## Запуск: godot --headless --path . --script res://tests/test_garage_scroll.gd

var passed: int = 0
var failed: int = 0
var prof: Node = null


func _initialize() -> void:
	prof = await _ensure_profile()
	for t: String in [
		"test_refresh_is_stable_without_changes",
		"test_rebuild_on_profile_change",
		"test_scroll_input_filters_and_preserves_position",
	]:
		var result: Variant = await call(t)
		if result == true:
			passed += 1
			print("PASS ", t)
		else:
			failed += 1
			push_error("FAIL " + t)
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _ensure_profile() -> Node:
	var p := root.get_node_or_null("Profile")
	if p == null:
		var script := load("res://scripts/profile.gd") as Script
		p = script.new()
		p.name = "Profile"
		p.save_path = "user://t_garage_scroll_profile.json"
		p.delete_save_files()
		root.add_child(p)
	await process_frame
	return p


func _spawn_garage() -> Node:
	var packed := load("res://scenes/garage/garage.tscn") as PackedScene
	if packed == null:
		return null
	var g := packed.instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	return g


func _child_ids(box: Node) -> Array:
	var out: Array = []
	for c: Node in box.get_children():
		out.append(c.get_instance_id())
	return out


func test_refresh_is_stable_without_changes() -> bool:
	prof.reset_profile()
	var g := await _spawn_garage()
	if g == null:
		return false
	var cars_box := g.get_node_or_null("CarScroll/Root/CarsBox")
	if cars_box == null:
		print("  CarsBox not found")
		g.free()
		return false
	var ids1 := _child_ids(cars_box)
	# Два явных refresh + секундный тик _process — пересборки быть не должно.
	g.refresh()
	var ids2 := _child_ids(cars_box)
	await process_frame
	await process_frame
	g.refresh()
	var ids3 := _child_ids(cars_box)
	var ok := ids1.size() == 36 and ids2 == ids1 and ids3 == ids1
	if not ok:
		print("  unstable rebuild: sizes=", ids1.size(), "/", ids2.size(), "/", ids3.size(),
			" same12=", ids2 == ids1, " same13=", ids3 == ids1)
	g.free()
	return ok


func test_rebuild_on_profile_change() -> bool:
	prof.reset_profile()
	var g := await _spawn_garage()
	if g == null:
		return false
	var cars_box := g.get_node_or_null("CarScroll/Root/CarsBox")
	if cars_box == null:
		g.free()
		return false
	var ids1 := _child_ids(cars_box)
	# Изменение профиля (сигнатуры cash/blueprints/owned/selected) → пересборка.
	prof.cash = int(prof.cash) + 100
	prof.emit_signal("profile_changed")
	await process_frame
	await process_frame
	var ids2 := _child_ids(cars_box)
	var ok := ids1 != ids2
	# После пересборки refresh() снова стабилен.
	g.refresh()
	ok = ok and _child_ids(cars_box) == ids2
	if not ok:
		print("  rebuild-on-change failed: same=", ids1 == ids2)
	g.free()
	return ok


func test_scroll_input_filters_and_preserves_position() -> bool:
	prof.reset_profile()
	var g := await _spawn_garage()
	if g == null:
		return false
	var scroll := g.get_node_or_null("CarScroll")
	var cars_box := g.get_node_or_null("CarScroll/Root/CarsBox")
	if scroll == null or cars_box == null:
		print("  scroll/cars box not found")
		g.free()
		return false
	var ok: bool = (scroll as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED
	# Контент выше вьюпорта (36 карточек): ждём layout, затем проверяем extent.
	var bar := (scroll as ScrollContainer).get_v_scroll_bar()
	var waited := 0
	while waited < 40 and bar.max_value <= bar.page + 100.0:
		await process_frame
		waited += 1
	ok = ok and bar.max_value > bar.page + 100.0
	# Карточка/лейблы прозрачны для тача (drag доходит до ScrollContainer),
	# кнопки карточек остаются кликабельными (STOP).
	var panel := cars_box.get_child(0) as Control
	ok = ok and panel != null and panel.mouse_filter == Control.MOUSE_FILTER_IGNORE
	var buttons := cars_box.find_children("*", "Button", true, false)
	ok = ok and buttons.size() > 0
	for b: Node in buttons:
		ok = ok and (b as Control).mouse_filter == Control.MOUSE_FILTER_STOP
	# Позиция скролла сохраняется через пересборку (покупка/смена профиля).
	if bar.max_value > 700.0:
		(scroll as ScrollContainer).scroll_vertical = 500
		prof.cash = int(prof.cash) + 100
		prof.emit_signal("profile_changed")
		await process_frame
		await process_frame
		await process_frame
		ok = ok and (scroll as ScrollContainer).scroll_vertical >= 480
	else:
		ok = false
	if not ok:
		print("  filters/extent/preserve failed: max=", bar.max_value, " page=", bar.page,
			" mode=", (scroll as ScrollContainer).vertical_scroll_mode,
			" panel_filter=", panel.mouse_filter if panel != null else -1,
			" buttons=", buttons.size(),
			" keep=", (scroll as ScrollContainer).scroll_vertical)
	g.free()
	return ok
