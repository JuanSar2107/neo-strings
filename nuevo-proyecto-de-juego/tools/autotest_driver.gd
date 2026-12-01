extends Node
## Lógica de la prueba automática (ver tools/autotest.gd).

const SHOTS := "user://autotest"
## Falla a propósito 1 de cada N notas para probar MISS / combo / registro.
const MISS_EVERY := 23

var _song_id := "neon_pulse"
var _difficulty := "expert"
var _autoplay := false
var _next_note := 0
var _release_at: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
var _down: Array[bool] = [false, false, false, false, false]
var _skipped := 0
## Modo "pad": envía eventos de mando (botones + gatillo RT en el carril naranja).
var _use_pad := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2:
		_song_id = args[0]
		_difficulty = args[1]
	_use_pad = args.size() >= 3 and args[2] == "pad"
	DirAccess.make_dir_recursive_absolute(SHOTS)
	# Copia de seguridad de los récords: la prueba no debe dejar récords falsos.
	var had_records := FileAccess.file_exists(SaveManager.PATH)
	var backup := FileAccess.get_file_as_string(SaveManager.PATH) if had_records else ""
	var had_settings := FileAccess.file_exists(SettingsManager.PATH)
	var settings_backup := FileAccess.get_file_as_string(SettingsManager.PATH) if had_settings else ""
	_test_bindings()
	if _use_pad:
		InputManager.assign(&"lane_4", {"type": "axis", "axis": JOY_AXIS_TRIGGER_RIGHT, "sign": 1}, 1)
		print("modo mando: carril naranja = RT (eje)")
	await _run()
	if had_settings:
		var sf := FileAccess.open(SettingsManager.PATH, FileAccess.WRITE)
		sf.store_string(settings_backup)
		sf.close()
	else:
		DirAccess.remove_absolute(SettingsManager.PATH)
	if had_records:
		var f := FileAccess.open(SaveManager.PATH, FileAccess.WRITE)
		f.store_string(backup)
		f.close()
	else:
		DirAccess.remove_absolute(SaveManager.PATH)
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png("%s/%s.png" % [SHOTS, name])
		print("captura: ", name)


func _goto(path: String, wait := 1.2) -> void:
	GameManager.change_scene(path)
	await _wait(wait)


func _run() -> void:
	print("== AUTOTEST ==")
	print("canciones: ", SongManager.songs.size())
	get_tree().change_scene_to_file(GameManager.SCENE_MAIN_MENU)
	await _wait(1.5)
	await _shot("01_main_menu")
	await _goto(GameManager.SCENE_SONG_SELECT, 1.6)
	await _shot("02_song_select")
	await _goto(GameManager.SCENE_SETTINGS)
	await _shot("03_settings")
	await _goto(GameManager.SCENE_CONTROLS)
	await _shot("04_controls")
	# Editor: ir a "+ AÑADIR" del carril amarillo, pulsar ENTER y luego Q.
	for k in [KEY_RIGHT, KEY_RIGHT, KEY_ENTER]:
		_tap_key(k)
		await _wait(0.15)
	await _shot("04b_controls_capturing")
	_tap_key(KEY_Q)
	await _wait(0.3)
	print("editor: amarillo = ", _names(&"lane_0"))
	await _shot("04c_controls_added")
	await _goto(GameManager.SCENE_CREDITS, 3.0)
	await _shot("05_credits")
	await _goto("res://scenes/settings/calibration.tscn")
	await _shot("06_calibration")

	# --- Partida con autoplayer ---
	var song := SongManager.get_song(_song_id)
	if song == null:
		push_error("Canción no encontrada: " + _song_id)
		get_tree().quit(1)
		return
	GameManager.start_song(song, _difficulty)
	await _wait(0.6)
	_autoplay = true
	var t0 := Time.get_ticks_msec()
	var shot_times := [6.0, 22.0, 40.0]
	var shot_i := 0
	while get_tree().current_scene and get_tree().current_scene.name == "Gameplay":
		var gp := get_tree().current_scene
		var st: float = gp.rhythm.song_time
		if shot_i < shot_times.size() and st >= shot_times[shot_i]:
			await _shot("07_gameplay_%d" % shot_i)
			shot_i += 1
		if shot_i == 1 and st > 12.0 and st < 12.1:
			pass
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > 240000:
			push_error("Timeout de partida")
			break
	_autoplay = false
	for lane in 5:
		_send(lane, false)
	await _wait(5.0)
	await _shot("08_results")
	var r := GameManager.last_result
	print("RESULTADO: score=%d acc=%.2f%% hits=%d/%d misses=%d perfect=%d great=%d good=%d max_combo=%d rank=%s holds=%d/%d ghost=%d offset=%.1fms skipped=%d" % [
		r.get("score", 0), r.get("accuracy", 0.0), r.get("hits", 0), r.get("total_notes", 0),
		r.get("misses", 0), r.get("perfect", 0), r.get("great", 0), r.get("good", 0),
		r.get("max_combo", 0), r.get("rank", "?"), r.get("holds_completed", 0),
		r.get("holds_completed", 0) + r.get("holds_dropped", 0), r.get("ghost_presses", 0),
		r.get("mean_offset_ms", 0.0), _skipped])
	print("BONUS: %d/%d notas bonus, multiplicador máximo ×%d" % [r.get("bonus_hits", 0), r.get("bonus_total", 0), r.get("max_multiplier", 1)])
	print("capturas en: ", ProjectSettings.globalize_path(SHOTS))
	print("== FIN AUTOTEST ==")


func _process(_delta: float) -> void:
	if not _autoplay:
		return
	var gp := get_tree().current_scene
	if gp == null or gp.name != "Gameplay" or gp.get_tree().paused:
		return
	var nm: NoteManager = gp.note_manager
	var notes: Array[NoteData] = nm._notes
	var t: float = gp.rhythm.precise_time()
	for lane in 5:
		if _down[lane] and t >= _release_at[lane]:
			_send(lane, false)
	while _next_note < notes.size() and notes[_next_note].time <= t + 0.004:
		var n := notes[_next_note]
		_next_note += 1
		if _next_note % MISS_EVERY == 0:
			_skipped += 1
			continue
		if _down[n.lane]:
			_send(n.lane, false)
		_send(n.lane, true)
		_release_at[n.lane] = maxf(n.end_time(), n.time + 0.05)


func _send(lane: int, pressed: bool) -> void:
	if _down[lane] == pressed:
		return
	_down[lane] = pressed
	if _use_pad:
		_send_pad(lane, pressed)
		return
	var ev := InputEventKey.new()
	ev.physical_keycode = InputManager.get_key(lane) as Key
	ev.pressed = pressed
	Input.parse_input_event(ev)


## Simula el mando: botones, o un gatillo con varios valores intermedios
## (comprueba que los eventos repetidos del eje no generan pulsaciones extra).
func _send_pad(lane: int, pressed: bool) -> void:
	var b := InputManager.get_pad(lane)
	if b.get("type") == "axis":
		var values := [0.3, 0.7, 0.9, 1.0] if pressed else [0.8, 0.4, 0.0]
		for v in values:
			var m := InputEventJoypadMotion.new()
			m.device = 0
			m.axis = int(b["axis"]) as JoyAxis
			m.axis_value = v * float(b.get("sign", 1))
			Input.parse_input_event(m)
	else:
		var ev := InputEventJoypadButton.new()
		ev.device = 0
		ev.button_index = int(b["index"]) as JoyButton
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _tap_key(code: int) -> void:
	for pressed in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = code as Key
		ev.keycode = code as Key
		ev.pressed = pressed
		Input.parse_input_event(ev)


func _names(action: StringName) -> String:
	var out: Array[String] = []
	for b in InputManager.get_bindings(action):
		out.append(InputManager.binding_name(b))
	return " ".join(out)


## Comprueba la lógica de asignación (añadir, mover, borrar, reservados).
func _test_bindings() -> void:
	var fails: Array[String] = []  # las lambdas no pueden reasignar variables externas
	var check := func(cond: bool, what: String) -> void:
		print("  [%s] %s" % ["OK" if cond else "FALLO", what])
		if not cond:
			fails.append(what)
	print("== pruebas de asignación ==")
	var space := {"type": "key", "code": KEY_SPACE}
	var m := InputManager.assign(&"lane_0", space)
	check.call(InputManager.get_bindings(&"lane_0").has(space), "añadir ESPACIO a amarillo -> " + m)
	m = InputManager.assign(&"lane_1", {"type": "key", "code": KEY_D})
	check.call(not InputManager.get_bindings(&"lane_0").has({"type": "key", "code": KEY_D}) \
			and InputManager.get_bindings(&"lane_1").has({"type": "key", "code": KEY_D}), "mover D de amarillo a rojo -> " + m)
	m = InputManager.assign(&"lane_2", {"type": "key", "code": KEY_ESCAPE})
	check.call(m.contains("RESERVADA"), "ESC reservada -> " + m)
	m = InputManager.assign(&"lane_2", {"type": "button", "index": JOY_BUTTON_START})
	check.call(m.contains("NO SE PUEDE"), "START no válido en carril -> " + m)
	while InputManager.get_bindings(&"lane_3").size() > 1:
		InputManager.remove_binding(&"lane_3", 0)
	m = InputManager.remove_binding(&"lane_3", 0)
	check.call(InputManager.get_bindings(&"lane_3").size() == 1, "no borrar el último control -> " + m)
	for i in 5:
		InputManager.assign(&"pause", {"type": "key", "code": KEY_F1 + i})
	check.call(InputManager.get_bindings(&"pause").size() == InputManager.MAX_BINDINGS, "máximo de controles por acción")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	check.call(InputManager.lane_for_event(ev) == 0, "ESPACIO dispara el carril amarillo")
	InputManager.reset_defaults()
	check.call(_names(&"lane_0") == "D Y" and _names(&"pause") == "START", "restablecer valores por defecto")
	print("== asignación: %s ==" % ("TODO OK" if fails.is_empty() else "HAY FALLOS"))
