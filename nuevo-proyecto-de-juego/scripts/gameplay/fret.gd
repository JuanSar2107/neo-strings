class_name Fret
extends Node2D
## Botón de golpeo de un carril: animación de pulsación, destello al
## acertar, chispas al mantener notas largas y la tecla asignada.

const SIZE := Vector2i(32, 20)

@onready var button: Sprite2D = $Button
@onready var glow: Sprite2D = $Glow
@onready var beam: Sprite2D = $Beam
@onready var burst: CPUParticles2D = $Burst
@onready var hold_sparks: CPUParticles2D = $HoldSparks
@onready var key_label: Label = $KeyLabel

var lane := 0
var _pressed := false
var _color := Color.WHITE
var _flash_tween: Tween
var _press_tween: Tween


func setup(p_lane: int) -> void:
	lane = p_lane
	_color = LaneColors.get_color(lane)
	button.region_enabled = true
	_update_frame()
	glow.modulate = Color(_color.lightened(0.3), 0.0)
	beam.modulate = Color(_color.lightened(0.2), 0.0)
	burst.color = _color.lightened(0.5)
	hold_sparks.color = _color.lightened(0.6)
	hold_sparks.emitting = false
	key_label.add_theme_color_override("font_color", _color.lightened(0.3))
	refresh_key()


## Muestra la tecla o el botón de mando según el último dispositivo usado.
func refresh_key() -> void:
	var text := InputManager.lane_label(lane)
	if key_label.text != text:
		key_label.text = text


func _process(_delta: float) -> void:
	refresh_key()


func set_pressed(p: bool) -> void:
	if p == _pressed:
		return
	_pressed = p
	_update_frame()
	if _press_tween:
		_press_tween.kill()
	_press_tween = create_tween()
	if p:
		button.scale = Vector2(1.12, 0.82)
		_press_tween.tween_property(button, "scale", Vector2.ONE, 0.08)
	else:
		_press_tween.tween_property(button, "scale", Vector2.ONE, 0.05)


## Destello al acertar una nota.
func hit(grade: Judgement.Grade) -> void:
	var strength := 1.0 if grade == Judgement.Grade.PERFECT else 0.75
	burst.amount = 18 if grade == Judgement.Grade.PERFECT else 10
	burst.restart()
	burst.emitting = true
	if _flash_tween:
		_flash_tween.kill()
	glow.modulate.a = strength
	glow.scale = Vector2(2.6, 1.6)
	beam.modulate.a = 0.85 * strength
	beam.scale = Vector2(1.0, 1.0)
	_flash_tween = create_tween().set_parallel(true)
	_flash_tween.tween_property(glow, "modulate:a", 0.0, 0.22)
	_flash_tween.tween_property(glow, "scale", Vector2(1.6, 1.0), 0.22)
	_flash_tween.tween_property(beam, "modulate:a", 0.0, 0.28)
	_flash_tween.tween_property(beam, "scale", Vector2(0.4, 1.3), 0.28)


func miss() -> void:
	button.modulate = Color(1.0, 0.35, 0.4)
	var t := create_tween()
	t.tween_property(button, "modulate", Color.WHITE, 0.25)


func set_holding(h: bool) -> void:
	if hold_sparks.emitting != h:
		hold_sparks.emitting = h
	if h:
		glow.modulate.a = maxf(glow.modulate.a, 0.45 + 0.15 * sin(Time.get_ticks_msec() * 0.03))


func _update_frame() -> void:
	var row := 1 if _pressed else 0
	button.region_rect = Rect2(lane * SIZE.x, row * SIZE.y, SIZE.x, SIZE.y)
