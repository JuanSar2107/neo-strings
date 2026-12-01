class_name GameplayHUD
extends CanvasLayer
## Interfaz durante la partida: puntuación, combo, multiplicador, energía,
## precisión, progreso, calificaciones emergentes y cuenta atrás.

@onready var score_label: Label = %ScoreLabel
@onready var mult_label: Label = %MultLabel
@onready var combo_label: Label = %ComboLabel
@onready var title_label: Label = %TitleLabel
@onready var artist_label: Label = %ArtistLabel
@onready var diff_label: Label = %DiffLabel
@onready var energy_bar: SegmentBar = %EnergyBar
@onready var accuracy_label: Label = %AccuracyLabel
@onready var progress_bar: SegmentBar = %ProgressBar
@onready var judge_label: Label = %JudgeLabel
@onready var offset_label: Label = %OffsetLabel
@onready var center_label: Label = %CenterLabel
@onready var combo_pop: Label = %ComboPop
@onready var record_label: Label = %RecordLabel
@onready var fps_label: Label = %FpsLabel
@onready var bonus_label: Label = %BonusLabel
@onready var bonus_bar: SegmentBar = %BonusBar
@onready var bonus_hint: Label = %BonusHint

var _shown_score := 0.0
var _target_score := 0
var _judge_tween: Tween
var _center_tween: Tween
var _pop_tween: Tween
var _combo_mult := 1
var _bonus := 1


func setup(song: SongData, difficulty: String, record_mode: bool) -> void:
	title_label.text = song.title.to_upper()
	artist_label.text = song.artist.to_upper()
	diff_label.text = "%s  ★%d" % [SongData.difficulty_display(difficulty), song.difficulty_level(difficulty)]
	record_label.visible = record_mode
	fps_label.visible = SettingsManager.show_fps
	judge_label.modulate.a = 0.0
	offset_label.modulate.a = 0.0
	combo_pop.modulate.a = 0.0
	center_label.text = ""
	set_combo(0, 1)
	set_bonus(1, false)
	set_energy(0.5)
	accuracy_label.text = "100.0%"


func update_view(delta: float, progress: float) -> void:
	# La puntuación "cuenta" hacia el valor real.
	if _shown_score < _target_score:
		_shown_score = minf(_target_score, _shown_score + maxf((_target_score - _shown_score) * delta * 10.0, 30.0 * delta * 10.0))
		score_label.text = "%07d" % int(_shown_score)
	progress_bar.value = progress
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()


func set_score(score: int) -> void:
	_target_score = score


func set_combo(combo: int, mult: int) -> void:
	combo_label.text = str(combo)
	_combo_mult = mult
	_update_mult_label()
	if combo > 0 and combo % 50 == 0:
		_pop("%d COMBO!" % combo, Color("ffd23f"))


func multiplier_up(mult: int) -> void:
	_pop("MULTIPLICADOR ×%d" % (mult * _bonus), Highway.RAIL_COLORS.get(mult, Color.WHITE))
	var t := create_tween()
	mult_label.scale = Vector2(1.6, 1.6)
	t.tween_property(mult_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_energy(e: float) -> void:
	energy_bar.value = e


func set_accuracy(acc: float) -> void:
	accuracy_label.text = "%.1f%%" % acc


## Muestra PERFECT / GREAT / GOOD / MISS sobre la autopista.
func show_judgement(grade: Judgement.Grade, offset := 0.0) -> void:
	judge_label.text = Judgement.NAMES[grade]
	judge_label.add_theme_color_override("font_color", Judgement.COLORS[grade])
	if _judge_tween:
		_judge_tween.kill()
	judge_label.modulate.a = 1.0
	judge_label.scale = Vector2(1.3, 1.3)
	_judge_tween = create_tween().set_parallel(true)
	_judge_tween.tween_property(judge_label, "scale", Vector2.ONE, 0.12)
	_judge_tween.tween_property(judge_label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	# Indicador de temprano / tarde.
	if grade != Judgement.Grade.MISS and grade != Judgement.Grade.PERFECT:
		offset_label.text = "TEMPRANO" if offset < 0.0 else "TARDE"
		offset_label.modulate.a = 1.0
		_judge_tween.tween_property(offset_label, "modulate:a", 0.0, 0.25).set_delay(0.3)
	else:
		offset_label.modulate.a = 0.0


## Texto grande central (cuenta atrás, mensajes).
func show_center(text: String, color := Color.WHITE, hold := 0.5) -> void:
	center_label.text = text
	center_label.add_theme_color_override("font_color", color)
	if _center_tween:
		_center_tween.kill()
	center_label.modulate.a = 1.0
	center_label.scale = Vector2(1.5, 1.5)
	_center_tween = create_tween()
	_center_tween.tween_property(center_label, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if hold >= 0.0:
		_center_tween.tween_interval(hold)
		_center_tween.tween_property(center_label, "modulate:a", 0.0, 0.2)


func on_beat(beat_index: int) -> void:
	if beat_index % 2 == 0:
		mult_label.modulate = Color(1.3, 1.3, 1.3)
		create_tween().tween_property(mult_label, "modulate", Color.WHITE, 0.2)


func _pop(text: String, color: Color) -> void:
	combo_pop.text = text
	combo_pop.add_theme_color_override("font_color", color)
	if _pop_tween:
		_pop_tween.kill()
	combo_pop.modulate.a = 1.0
	combo_pop.position.y = 150
	_pop_tween = create_tween().set_parallel(true)
	_pop_tween.tween_property(combo_pop, "position:y", 136.0, 0.6)
	_pop_tween.tween_property(combo_pop, "modulate:a", 0.0, 0.4).set_delay(0.6)


# --- Multiplicador bonus --------------------------------------------------------------

## Multiplicador total = combo × bonus. Con bonus activo el número es arcoíris.
func _update_mult_label() -> void:
	mult_label.text = "×%d" % (_combo_mult * _bonus)
	if _bonus <= 1:
		mult_label.add_theme_color_override("font_color", Highway.RAIL_COLORS.get(_combo_mult, Color.WHITE).lightened(0.2))


func set_bonus(level: int, gained: bool) -> void:
	_bonus = level
	bonus_label.text = "×%d" % level
	bonus_hint.visible = level <= 1
	bonus_bar.visible = level > 1
	_update_mult_label()
	if gained:
		_pop("¡BONUS ×%d!  TOTAL ×%d" % [level, _combo_mult * level], Color("ffe25c"))
		for l in [bonus_label, mult_label]:
			l.scale = Vector2(1.8, 1.8)
			create_tween().tween_property(l, "scale", Vector2.ONE, 0.3) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		bonus_label.add_theme_color_override("font_color", Color(0.9, 0.88, 1.0))


## Llamar cada frame: barra de tiempo restante y colores arcoíris.
func update_bonus(ratio: float) -> void:
	bonus_bar.value = ratio
	if _bonus > 1:
		var hue := fposmod(Time.get_ticks_msec() * 0.0006, 1.0)
		var c := Color.from_hsv(hue, 0.55, 1.0)
		mult_label.add_theme_color_override("font_color", c)
		bonus_label.add_theme_color_override("font_color", c)
		# Parpadea cuando está a punto de bajar de nivel.
		bonus_bar.modulate.a = 1.0 if ratio > 0.25 or int(Time.get_ticks_msec() / 120) % 2 == 0 else 0.3
