class_name Highway
extends Node2D
## Dibuja la autopista de notas: carriles, separadores, bordes luminosos,
## líneas de pulso/compás que se desplazan con la música y la línea de golpeo.

const RAIL_COLORS := {
	1: Color("8a4dff"),
	2: Color("3bd6ff"),
	3: Color("3bdc5a"),
	4: Color("ffd23f"),
}

var center_x := 320.0
var lane_width := 40.0
var lane_count := 5
var hit_y := 318.0
var scroll_speed := 300.0

var _song_time := 0.0
var _spb := 0.5
var _beat_offset := 0.0
var _pulse := 0.0
var _miss_flash := 0.0
var _rail_color: Color = RAIL_COLORS[1]
var _rail_target: Color = RAIL_COLORS[1]
var _bonus := 1          ## nivel bonus actual (1, 2, 4)
var _bonus_flash := 0.0
var _hue := 0.0


func setup(p_center: float, p_lane_w: float, p_hit_y: float, speed: float, bpm: float, beat_offset: float) -> void:
	center_x = p_center
	lane_width = p_lane_w
	hit_y = p_hit_y
	scroll_speed = speed
	_spb = 60.0 / maxf(bpm, 1.0)
	_beat_offset = beat_offset


func lane_positions() -> Array[float]:
	var out: Array[float] = []
	var left := center_x - lane_width * lane_count / 2.0
	for i in lane_count:
		out.append(left + lane_width * (i + 0.5))
	return out


func update_view(song_time: float, delta: float) -> void:
	_song_time = song_time
	_pulse = maxf(_pulse - delta * 4.0, 0.0)
	_miss_flash = maxf(_miss_flash - delta * 3.0, 0.0)
	_rail_color = _rail_color.lerp(_rail_target, minf(delta * 8.0, 1.0))
	_bonus_flash = maxf(_bonus_flash - delta * 2.5, 0.0)
	_hue = fposmod(_hue + delta * (0.25 if _bonus < 4 else 0.6), 1.0)
	queue_redraw()


func on_beat(beat_index: int) -> void:
	_pulse = 1.0 if beat_index % 4 == 0 else 0.6


func on_miss() -> void:
	_miss_flash = 1.0


func set_multiplier(mult: int) -> void:
	_rail_target = RAIL_COLORS.get(mult, RAIL_COLORS[1])


## Con bonus activo los bordes pasan a arcoíris (más rápido en ×4).
func set_bonus(level: int, gained: bool) -> void:
	_bonus = level
	if gained:
		_bonus_flash = 1.0


func _draw() -> void:
	var w := lane_width * lane_count
	var left := roundf(center_x - w / 2.0)
	var right := left + w
	var h := 360.0
	# Fondo semitransparente y carriles alternos.
	draw_rect(Rect2(left - 6, 0, w + 12, h), Color(0.02, 0.01, 0.05, 0.86))
	for i in lane_count:
		var lx := left + i * lane_width
		var c := LaneColors.get_color(i)
		draw_rect(Rect2(lx, 0, lane_width, h), Color(c, 0.035 if i % 2 == 0 else 0.055))
	# Líneas de pulso / compás.
	var top_t := _song_time + (hit_y + 20.0) / scroll_speed
	var bottom_t := _song_time - (h - hit_y) / scroll_speed
	var first_beat := ceili((bottom_t - _beat_offset) / _spb)
	var last_beat := floori((top_t - _beat_offset) / _spb)
	for b in range(first_beat, last_beat + 1):
		var bt := _beat_offset + b * _spb
		var y := roundf(hit_y - (bt - _song_time) * scroll_speed)
		if b % 4 == 0:
			draw_rect(Rect2(left, y - 1, w, 2), Color(0.6, 0.45, 1.0, 0.35))
		else:
			draw_rect(Rect2(left, y, w, 1), Color(0.5, 0.4, 0.9, 0.14))
	# Separadores de carril.
	for i in range(1, lane_count):
		var x := left + i * lane_width
		draw_rect(Rect2(x, 0, 1, h), Color(0.3, 0.2, 0.5, 0.45))
	# Bordes luminosos (color según multiplicador, laten con el pulso).
	var rail := _rail_color.lerp(Color("ff3b5c"), _miss_flash * 0.8)
	var glow_a := 0.25 + 0.35 * _pulse
	for side in [left - 4, right + 2]:
		draw_rect(Rect2(side - 2, 0, 6, h), Color(rail, glow_a * 0.35))
		draw_rect(Rect2(side, 0, 2, h), rail.lightened(0.2 * _pulse))
	if _bonus > 1:
		_draw_bonus_rails(left, right, w, h)
	# Zona de golpeo.
	draw_rect(Rect2(left, hit_y - 12, w, 24), Color(1, 1, 1, 0.04 + 0.04 * _pulse))
	draw_rect(Rect2(left, hit_y, w, 1), Color(1, 1, 1, 0.35))
	# Niebla superior (las notas aparecen desde la oscuridad).
	for i in 8:
		draw_rect(Rect2(left - 6, i * 5, w + 12, 5), Color(0.02, 0.01, 0.05, 0.9 - i * 0.11))


## Bordes arcoíris del modo bonus: segmentos de color que suben por la
## autopista, un tinte suave sobre los carriles y un destello al subir de nivel.
func _draw_bonus_rails(left: float, right: float, w: float, h: float) -> void:
	var seg := 8.0
	var scroll := fposmod(_song_time * scroll_speed, seg * 6.0)
	var y := -seg * 6.0 + scroll
	var i := 0
	while y < h:
		var c := Color.from_hsv(fposmod(_hue + i * 0.07, 1.0), 0.75, 1.0)
		for side in [left - 4, right + 2]:
			draw_rect(Rect2(side, y, 2, seg), c)
			draw_rect(Rect2(side - 2, y, 6, seg), Color(c, 0.25 + 0.15 * _pulse))
		y += seg
		i += 1
	var tint := Color.from_hsv(_hue, 0.6, 1.0, 0.025 * _bonus + 0.15 * _bonus_flash)
	draw_rect(Rect2(left, 0, w, h), tint)
