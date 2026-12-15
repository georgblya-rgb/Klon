class_name ThrustScale
extends Control
## Вертикальная сегментная шкала тяги (AB.1 HUD: «вертикальная сегментная шкала»).
## 12 сегментов снизу вверх; значение 0..1 = газ/нитро.

const SEGMENTS := 12

var value: float = 0.0
var nitro: bool = false


func set_value(v: float, is_nitro: bool) -> void:
	var nv := clampf(v, 0.0, 1.0)
	if absf(nv - value) < 0.001 and is_nitro == nitro:
		return
	value = nv
	nitro = is_nitro
	queue_redraw()


func _draw() -> void:
	var lit := int(round(value * SEGMENTS))
	var seg_h := (size.y - float(SEGMENTS - 1) * 4.0) / float(SEGMENTS)
	for i in SEGMENTS:
		var y := size.y - (float(i + 1) * seg_h + float(i) * 4.0)
		var on := i < lit
		var col: Color
		if on and nitro:
			col = Color(1.0, 0.55, 0.15)
		elif on:
			col = Color(0.25, 0.9, 0.75)
		else:
			col = Color(1, 1, 1, 0.12)
		draw_rect(Rect2(0, y, size.x, seg_h), col)
