class_name ErrorTimeline
extends Control
## Registro visual de errores: línea de tiempo de la canción con una marca
## por cada nota fallada (color del carril) y cada nota larga soltada.

var _errors: Array = []
var _duration := 1.0


func setup(errors: Array, duration: float) -> void:
	_errors = errors
	_duration = maxf(duration, 1.0)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.05, 0.02, 0.1, 0.9))
	draw_rect(r, Color(0.35, 0.18, 0.6), false, 1.0)
	var lane_h := (size.y - 4.0) / 5.0
	for lane in 5:
		draw_rect(Rect2(2, 2 + lane * lane_h, size.x - 4, 1), Color(LaneColors.get_color(lane), 0.15))
	var misses := 0
	for e in _errors:
		var kind := str(e.get("kind", ""))
		if kind == "ghost":
			continue
		misses += 1
		var x := 2.0 + clampf(float(e.get("time", 0.0)) / _duration, 0.0, 1.0) * (size.x - 5.0)
		var lane := int(e.get("lane", 0))
		var y := 2.0 + lane * lane_h
		var col := LaneColors.get_color(lane)
		if kind == "drop":
			col = col.darkened(0.4)
		draw_rect(Rect2(floorf(x), floorf(y), 2, maxf(floorf(lane_h), 2.0)), col)
	if misses == 0:
		var font := get_theme_default_font()
		draw_string(font, Vector2(6, size.y / 2 + 4), "SIN ERRORES", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("7dff7a"))
