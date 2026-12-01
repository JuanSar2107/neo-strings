extends Node
## Guion del tráiler (ver tools/record_trailer.gd).

const SONG_ID := "neon_pulse"
const DIFFICULTY := "expert"
## Hasta qué segundo de la canción se graba la partida.
const GAMEPLAY_UNTIL := 24.0
const SHOTS := "user://trailer_shots"

var _autoplay := false
var _next_note := 0
var _release_at: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
var _down: Array[bool] = [false, false, false, false, false]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(SHOTS)
	SettingsManager.show_fps = false  # solo en memoria: no se guarda
	# No tocar los récords ni la configuración del jugador.
	var records := FileAccess.get_file_as_string(SaveManager.PATH) if FileAccess.file_exists(SaveManager.PATH) else ""
	await _run()
	if records != "":
		var f := FileAccess.open(SaveManager.PATH, FileAccess.WRITE)
		f.store_string(records)
		f.close()
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _key(code: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code as Key
		ev.keycode = code as Key
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [SHOTS, name])


func _run() -> void:
	get_tree().change_scene_to_file(GameManager.SCENE_MAIN_MENU)
	await _wait(2.6)
	await _shot("menu")
	GameManager.change_scene(GameManager.SCENE_SONG_SELECT)
	await _wait(1.0)
	for i in 3:
		_key(KEY_DOWN)
		await _wait(0.45)
	await _wait(0.6)
	await _shot("song_select")
	var song := SongManager.get_song(SONG_ID)
	GameManager.start_song(song, DIFFICULTY)
	await _wait(0.5)
	_autoplay = true
	var shot_at := [9.0, 13.5, 21.0]
	var shot_i := 0
	while true:
		var gp := get_tree().current_scene
		if gp == null or gp.name != "Gameplay":
			await get_tree().process_frame
			continue
		var t: float = gp.rhythm.song_time
		if shot_i < shot_at.size() and t >= shot_at[shot_i]:
			await _shot("gameplay_%d" % shot_i)
			shot_i += 1
		if t >= GAMEPLAY_UNTIL:
			break
		await get_tree().process_frame
	_autoplay = false
	var sc = get_tree().current_scene.score
	print("TRAILER: perfect=%d great=%d good=%d miss=%d desfase=%.1fms" % [
		sc.counts[0], sc.counts[1], sc.counts[2], sc.counts[3], sc.mean_offset_ms()])


func _process(_delta: float) -> void:
	if not _autoplay:
		return
	var gp := get_tree().current_scene
	if gp == null or gp.name != "Gameplay":
		return
	var notes: Array[NoteData] = gp.note_manager._notes
	var t: float = gp.rhythm.precise_time()
	for lane in 5:
		if _down[lane] and t >= _release_at[lane]:
			_send(lane, false)
	# El evento se procesa un fotograma después: adelantar un fotograma (1/30 s).
	while _next_note < notes.size() and notes[_next_note].time <= t + 1.0 / 30.0 + 0.004:
		var n := notes[_next_note]
		_next_note += 1
		if _down[n.lane]:
			_send(n.lane, false)
		_send(n.lane, true)
		_release_at[n.lane] = maxf(n.end_time(), n.time + 0.05)


func _send(lane: int, pressed: bool) -> void:
	if _down[lane] == pressed:
		return
	_down[lane] = pressed
	var ev := InputEventKey.new()
	ev.physical_keycode = InputManager.get_key(lane) as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)
