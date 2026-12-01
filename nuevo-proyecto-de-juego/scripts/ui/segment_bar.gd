@tool
class_name SegmentBar
extends Control
## Barra segmentada estilo arcade (energía, progreso...).

@export_range(0.0, 1.0) var value := 0.5:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
@export var segments := 20
@export var gap := 1
## Si true, el color depende del valor (rojo → amarillo → verde).
@export var traffic_light := true
@export var fill_color := Color("ff3bd4")
@export var back_color := Color(0.06, 0.03, 0.12, 1.0)
@export var border_color := Color(0.35, 0.18, 0.6, 1.0)

var _blink := 0.0


func _process(delta: float) -> void:
	if traffic_light and value < 0.25 and not Engine.is_editor_hint():
		_blink += delta * 8.0
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, back_color)
	draw_rect(r, border_color, false, 1.0)
	var inner := r.grow(-2)
	var seg_w := (inner.size.x - gap * (segments - 1)) / segments
	var lit := int(round(value * segments))
	for i in segments:
		var x := inner.position.x + i * (seg_w + gap)
		var col := _color_for(float(i) / segments)
		if i >= lit:
			col = Color(col, 0.13)
		elif traffic_light and value < 0.25 and int(_blink) % 2 == 0:
			col = col.lightened(0.4)
		draw_rect(Rect2(floorf(x), inner.position.y, maxf(floorf(seg_w), 1.0), inner.size.y), col)


func _color_for(t: float) -> Color:
	if not traffic_light:
		return fill_color
	if t < 0.25:
		return Color("ff3b5c")
	if t < 0.55:
		return Color("ffd23f")
	return Color("3bdc5a")
