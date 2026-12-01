class_name StageBackground
extends Node2D
## Fondo del escenario: imagen pixel art, focos que barren al ritmo y
## ecualizador que reacciona al espectro real de la música.

const BAR_COUNT := 14
const BAR_W := 8
const BAR_GAP := 3
const BASE_Y := 231.0
const MAX_BAR_H := 54.0
const MIN_FREQ := 60.0
const MAX_FREQ := 9000.0

@onready var bg: Sprite2D = $Background
@onready var spots: Array[Sprite2D] = [$Spot0, $Spot1, $Spot2, $Spot3]
@onready var flash: ColorRect = $Flash

## Si es false, no se dibuja el ecualizador (p. ej. en menús).
@export var show_equalizer := true

var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _levels: PackedFloat32Array = []
var _beat_phase := 0.0
var _beat_index := 0
var _pulse := 0.0
var _color_shift := 0


func _ready() -> void:
	_spectrum = SettingsManager.get_spectrum()
	_levels.resize(BAR_COUNT)
	for i in spots.size():
		spots[i].modulate = Color(LaneColors.get_color(i), 0.25)


## Llamar cada frame con la fase de pulso (0..1) y el índice de pulso.
func update_view(beat_float: float, delta: float) -> void:
	_beat_phase = beat_float
	_pulse = maxf(_pulse - delta * 3.0, 0.0)
	# Los focos barren sincronizados con el pulso (un vaivén cada 2 compases).
	for i in spots.size():
		var dir := 1.0 if i % 2 == 0 else -1.0
		spots[i].rotation = dir * sin(beat_float * PI / 4.0 + i * 0.8) * 0.45
		var c := LaneColors.get_color((i + _color_shift) % 5)
		spots[i].modulate = Color(c, 0.16 + 0.22 * _pulse)
	flash.color.a = 0.07 * _pulse
	_update_spectrum(delta)
	queue_redraw()


func on_beat(beat_index: int) -> void:
	_beat_index = beat_index
	_pulse = 1.0 if beat_index % 4 == 0 else 0.55
	if beat_index % 4 == 0:
		_color_shift = (_color_shift + 1) % 5


func _update_spectrum(delta: float) -> void:
	if _spectrum == null or not show_equalizer:
		return
	for i in BAR_COUNT:
		var f0 := MIN_FREQ * pow(MAX_FREQ / MIN_FREQ, float(i) / BAR_COUNT)
		var f1 := MIN_FREQ * pow(MAX_FREQ / MIN_FREQ, float(i + 1) / BAR_COUNT)
		var mag := _spectrum.get_magnitude_for_frequency_range(f0, f1).length()
		var db := linear_to_db(maxf(mag, 0.00001))
		var target := clampf((db + 62.0) / 50.0, 0.0, 1.0)
		# Sube rápido, baja despacio (como un vúmetro).
		if target > _levels[i]:
			_levels[i] = target
		else:
			_levels[i] = maxf(_levels[i] - delta * 1.6, target)


func _draw() -> void:
	if not show_equalizer:
		return
	var total_w := BAR_COUNT * (BAR_W + BAR_GAP)
	for side in 2:
		var x0 := 16.0 if side == 0 else 640.0 - 16.0 - total_w
		for i in BAR_COUNT:
			var idx := i if side == 0 else BAR_COUNT - 1 - i
			var h := snappedf(_levels[idx] * MAX_BAR_H, 4.0)
			var x := x0 + i * (BAR_W + BAR_GAP)
			var col := LaneColors.get_color((idx / 3 + _color_shift) % 5)
			var y := BASE_Y - 4.0
			var seg := 0.0
			while seg < h:
				draw_rect(Rect2(x, y - 3, BAR_W, 3), Color(col, 0.55))
				y -= 4.0
				seg += 4.0
