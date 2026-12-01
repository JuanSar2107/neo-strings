class_name Note
extends Node2D
## Representación visual de una nota (gema + cola si es larga).
## La posición la controla NoteManager; este nodo solo dibuja.

const GEM_SIZE := Vector2i(28, 16)
const TAIL_WIDTH := 6

@onready var gem: Sprite2D = $Gem
@onready var halo: Sprite2D = $Halo

var data: NoteData
var lane := 0
## Longitud visible de la cola en píxeles (hacia arriba desde la cabeza).
var tail_px := 0.0
var _color := Color.WHITE
var _wobble := 0.0


func setup(p_data: NoteData) -> void:
	data = p_data
	lane = p_data.lane
	_color = LaneColors.get_color(lane)
	gem.region_enabled = true
	gem.region_rect = Rect2(lane * GEM_SIZE.x, 0, GEM_SIZE.x, GEM_SIZE.y)
	gem.visible = true
	gem.modulate = Color.WHITE
	halo.visible = p_data.bonus
	tail_px = 0.0
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if data and data.holding:
		_wobble += delta * 40.0
		queue_redraw()
	elif data and data.bonus and gem.visible:
		# Nota bonus: halo que late y chispas que giran alrededor.
		var t := Time.get_ticks_msec() * 0.001
		halo.modulate = Color.from_hsv(fposmod(t * 0.6, 1.0), 0.35, 1.0, 0.55 + 0.35 * sin(t * 12.0))
		queue_redraw()


func _draw() -> void:
	if data and data.bonus and gem.visible and not (data.judged and not data.was_hit):
		_draw_sparkles()
	if data == null or not data.is_hold() or tail_px <= 0.5:
		return
	var col := _color
	if data.hold_dropped or (data.judged and not data.was_hit):
		col = Color(0.35, 0.3, 0.45, 0.8)
	elif data.holding:
		col = _color.lightened(0.35)
	var h := tail_px
	# Cola con borde oscuro; vibra mientras se mantiene.
	var x := -TAIL_WIDTH / 2.0
	if data.holding:
		var seg := 6.0
		var y := 0.0
		while y < h:
			var sh := minf(seg, h - y)
			var off := roundf(sin(_wobble + y * 0.35) * 1.5)
			draw_rect(Rect2(x - 1 + off, -y - sh, TAIL_WIDTH + 2, sh), Color(0.04, 0.02, 0.08))
			draw_rect(Rect2(x + off, -y - sh, TAIL_WIDTH, sh), col)
			draw_rect(Rect2(x + off + 1, -y - sh, 1, sh), Color.WHITE)
			y += seg
	else:
		draw_rect(Rect2(x - 1, -h, TAIL_WIDTH + 2, h), Color(0.04, 0.02, 0.08))
		draw_rect(Rect2(x, -h, TAIL_WIDTH, h), col)
		draw_rect(Rect2(x + 1, -h, 1, h), col.lightened(0.4))


## Cuatro destellos en cruz que orbitan la gema bonus.
func _draw_sparkles() -> void:
	var t := Time.get_ticks_msec() * 0.004
	for i in 4:
		var a := t + i * TAU / 4.0
		var p := Vector2(roundf(cos(a) * 19.0), roundf(sin(a) * 10.0) - 1.0)
		var c := Color.WHITE if i % 2 == 0 else Color("ffe25c")
		draw_rect(Rect2(p.x - 1, p.y, 3, 1), c)
		draw_rect(Rect2(p.x, p.y - 1, 1, 3), c)


func set_tail(px: float) -> void:
	if absf(px - tail_px) >= 0.5:
		tail_px = px
		queue_redraw()


func recycle() -> void:
	data = null
	halo.visible = false
	visible = false
	tail_px = 0.0
