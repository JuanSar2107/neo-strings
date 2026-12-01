extends Node2D
## Escena principal de juego. Orquesta los sistemas:
##   RhythmManager  → reloj musical
##   NoteManager    → notas, aparición y juicio
##   ScoreManager   → puntos, combo, energía
##   Highway / Frets / StageBackground / HUD → presentación
## Cada frame: reloj → notas → visuales (orden explícito, sin depender
## del orden de _process de cada nodo).

const LANE_WIDTH := 40.0
const CENTER_X := 320.0
const HIT_Y := 318.0
const MIN_LEAD_IN := 3.0
## Duración mínima (s) de una pulsación para grabarla como nota larga.
const RECORD_HOLD_MIN := 0.25

@export var fret_scene: PackedScene

@onready var background: StageBackground = $StageBackground
@onready var highway: Highway = $Highway
@onready var frets_root: Node2D = $Frets
@onready var note_manager: NoteManager = $NoteManager
@onready var rhythm: RhythmManager = $RhythmManager
@onready var score: ScoreManager = $ScoreManager
@onready var hud: GameplayHUD = $HUD
@onready var pause_menu: PauseMenu = $PauseMenu

var song: SongData
var difficulty := ""
var record_mode := false

var _frets: Array[Fret] = []
var _ending := false
var _paused := false
var _last_count := 99
var _record_notes: Array[NoteData] = []
var _record_press: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]


func _ready() -> void:
	song = GameManager.current_song
	difficulty = GameManager.current_difficulty
	record_mode = GameManager.record_mode
	# Permite ejecutar esta escena directamente (F6) para probar.
	if song == null and not SongManager.songs.is_empty():
		song = SongManager.songs[0]
	if song == null:
		_abort("No hay canciones en res://songs ni user://songs")
		return
	if not song.difficulties.has(difficulty):
		difficulty = song.sorted_difficulties()[0]

	var chart: ChartData
	if record_mode:
		chart = ChartData.new()
	else:
		chart = SongManager.load_chart(song, difficulty)
	var stream := SongManager.load_audio(song)
	if chart == null or stream == null:
		_abort("No se pudo cargar la canción")
		return

	InputManager.reset_lane_state()
	var speed := SettingsManager.scroll_speed_px()
	highway.setup(CENTER_X, LANE_WIDTH, HIT_Y, speed, song.bpm, song.offset)
	var lane_x := highway.lane_positions()
	note_manager.setup(chart, lane_x, HIT_Y, speed)
	_create_frets(lane_x)

	rhythm.setup(stream, song.bpm, song.offset, note_manager.last_note_end())
	score.setup(note_manager.total_notes(), song.bpm, SettingsManager.no_fail or record_mode, chart.bonus_count())
	hud.setup(song, difficulty, record_mode)

	note_manager.note_hit.connect(_on_note_hit)
	note_manager.note_missed.connect(_on_note_missed)
	note_manager.hold_tick.connect(_on_hold_tick)
	note_manager.hold_completed.connect(_on_hold_end.bind(false))
	note_manager.hold_dropped.connect(_on_hold_end.bind(true))
	score.score_changed.connect(hud.set_score)
	score.combo_changed.connect(_on_combo_changed)
	score.energy_changed.connect(hud.set_energy)
	score.multiplier_up.connect(hud.multiplier_up)
	score.failed.connect(_on_failed)
	score.bonus_changed.connect(_on_bonus_changed)
	rhythm.beat.connect(_on_beat)
	pause_menu.resume_requested.connect(_resume)
	pause_menu.restart_requested.connect(_restart)
	pause_menu.quit_requested.connect(_quit)
	# Si se desconecta el mando en plena canción, pausar.
	InputManager.joypad_changed.connect(func(_d: int, connected: bool, _n: String) -> void:
		if not connected and not _ending:
			_pause())

	# La cuenta atrás debe dar tiempo a que la primera nota baje desde arriba.
	var first_note := chart.notes[0].time if not chart.notes.is_empty() else 0.0
	var lead := maxf(MIN_LEAD_IN, note_manager.lookahead() - first_note + 0.5)
	rhythm.start(lead)


func _create_frets(lane_x: Array[float]) -> void:
	for lane in 5:
		var f: Fret = fret_scene.instantiate()
		frets_root.add_child(f)
		f.position = Vector2(lane_x[lane], HIT_Y)
		f.setup(lane)
		_frets.append(f)


func _process(delta: float) -> void:
	if song == null:
		return
	rhythm.update(delta)
	var t := rhythm.song_time
	note_manager.update(t)
	score.update_bonus(t)
	hud.update_bonus(score.bonus_time_ratio(t))
	highway.update_view(t, delta)
	background.update_view(rhythm.current_beat(), delta)
	hud.update_view(delta, rhythm.progress())
	for lane in 5:
		_frets[lane].set_holding(note_manager.is_holding(lane))
	_update_countdown(t)
	if rhythm.is_finished() and not _ending:
		_finish_song()


func _update_countdown(t: float) -> void:
	if t >= 0.0:
		if _last_count > 0 and _last_count != 99:
			_last_count = 0
			hud.show_center("¡YA!", Color("ffd23f"), 0.3)
			Sfx.play("start")
		return
	var n := ceili(-t)
	if n <= 3 and n != _last_count:
		_last_count = n
		hud.show_center(str(n), Color.WHITE, 0.4)
		Sfx.play("count")


func _input(event: InputEvent) -> void:
	if song == null or _ending:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_pause()
		return
	if InputManager.lane_for_event(event) == -1:
		return
	get_viewport().set_input_as_handled()
	# Teclado, botones de mando y gatillos/ejes: solo cambios de estado.
	var changes := InputManager.parse_lane_event(event)
	if changes.is_empty():
		return
	var t := rhythm.precise_time()
	for change in changes:
		var lane: int = change[0]
		if change[1]:
			_on_lane_pressed(lane, t)
		else:
			_on_lane_released(lane, t)


func _on_lane_pressed(lane: int, t: float) -> void:
	_frets[lane].set_pressed(true)
	if record_mode:
		_record_press[lane] = t
	elif not note_manager.try_hit(lane, t):
		score.register_ghost(lane, t)


func _on_lane_released(lane: int, t: float) -> void:
	_frets[lane].set_pressed(false)
	if record_mode:
		_record_release(lane, t)
	else:
		note_manager.release(lane, t)


# --- Señales de notas y puntuación -------------------------------------------

func _on_note_hit(note: NoteData, grade: Judgement.Grade, offset: float) -> void:
	score.register_hit(grade, offset, note.bonus, rhythm.song_time)
	_frets[note.lane].hit(grade)
	if note.bonus:
		_frets[note.lane].hit(Judgement.Grade.PERFECT)  # destello doble
	hud.show_judgement(grade, offset)
	hud.set_accuracy(score.accuracy())


func _on_note_missed(note: NoteData) -> void:
	score.register_miss(note)
	_frets[note.lane].miss()
	highway.on_miss()
	hud.show_judgement(Judgement.Grade.MISS)
	hud.set_accuracy(score.accuracy())
	Sfx.play("miss", 1.0, -10.0)


func _on_hold_tick(_note: NoteData, seconds: float) -> void:
	score.register_hold_tick(seconds)


func _on_hold_end(note: NoteData, dropped: bool) -> void:
	score.register_hold_end(note, dropped)


func _on_bonus_changed(level: int, gained: bool) -> void:
	hud.set_bonus(level, gained)
	highway.set_bonus(level, gained)
	if gained:
		Sfx.play("start", 1.25)
		background.on_beat(0)  # destello del escenario
	else:
		Sfx.play("back", 0.8, -6.0)


func _on_combo_changed(combo: int, mult: int) -> void:
	hud.set_combo(combo, mult)
	highway.set_multiplier(mult)


func _on_beat(beat_index: int) -> void:
	if rhythm.song_time < 0.0:
		return
	highway.on_beat(beat_index)
	background.on_beat(beat_index)
	hud.on_beat(beat_index)


# --- Pausa ---------------------------------------------------------------------

func _pause() -> void:
	if _paused:
		return
	_paused = true
	rhythm.pause()
	get_tree().paused = true
	pause_menu.open()


func _resume() -> void:
	_paused = false
	get_tree().paused = false
	rhythm.resume()
	# Las teclas soltadas durante la pausa no generan evento: sincronizar.
	var t := rhythm.precise_time()
	InputManager.reset_lane_state()
	for lane in 5:
		var down := InputManager.is_lane_pressed(lane)
		_frets[lane].set_pressed(down)
		if not down:
			note_manager.release(lane, t)


func _restart() -> void:
	rhythm.stop()
	GameManager.change_scene(GameManager.SCENE_GAMEPLAY)


func _quit() -> void:
	rhythm.stop()
	GameManager.change_scene(GameManager.SCENE_SONG_SELECT)


# --- Fin de canción --------------------------------------------------------------

func _on_failed() -> void:
	if _ending:
		return
	_ending = true
	Sfx.play("fail")
	hud.show_center("¡FALLASTE!", Color("ff4d6d"), -1.0)
	var player := rhythm.get_player()
	var t := create_tween().set_parallel(true)
	t.tween_property(player, "pitch_scale", 0.4, 1.6)
	t.tween_property(player, "volume_db", -40.0, 1.8)
	await get_tree().create_timer(2.4).timeout
	rhythm.stop()
	GameManager.show_results(score.build_result(song, difficulty))


func _finish_song() -> void:
	_ending = true
	rhythm.stop()
	var result := score.build_result(song, difficulty)
	if record_mode:
		result["recorded_path"] = _save_recording()
		result["recorded_notes"] = _record_notes.size()
	else:
		result["new_record"] = SaveManager.submit(song.id, difficulty, result)
	GameManager.show_results(result)


func _abort(message: String) -> void:
	push_error(message)
	song = null
	GameManager.change_scene(GameManager.SCENE_SONG_SELECT)


# --- Modo grabación de charts ------------------------------------------------------

func _record_release(lane: int, t: float) -> void:
	var start := _record_press[lane]
	if start < 0.0:
		return
	_record_press[lane] = -1.0
	var step := 60.0 / song.bpm / 4.0  # semicorchea
	var snapped_t := song.offset + roundf((start - song.offset) / step) * step
	var length := t - start
	length = roundf(length / step) * step if length >= RECORD_HOLD_MIN else 0.0
	if snapped_t < 0.0:
		return
	_record_notes.append(NoteData.new(snapped_t, lane, length))
	_frets[lane].hit(Judgement.Grade.PERFECT)


func _save_recording() -> String:
	var chart := ChartData.new()
	chart.difficulty = difficulty
	# Eliminar duplicados (misma posición y carril).
	var seen := {}
	for n in _record_notes:
		var key := "%d_%d" % [int(round(n.time * 1000)), n.lane]
		if not seen.has(key):
			seen[key] = true
			chart.notes.append(n)
	chart.sort_notes()
	DirAccess.make_dir_recursive_absolute("user://charts")
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := "user://charts/%s_%s_%s.json" % [song.id, difficulty, stamp]
	SongManager.save_chart(chart, path)
	return ProjectSettings.globalize_path(path)
