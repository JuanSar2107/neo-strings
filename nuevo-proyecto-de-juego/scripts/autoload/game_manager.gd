extends Node
## Estado global de la partida y transiciones entre escenas.

const SCENE_MAIN_MENU := "res://scenes/main_menu/main_menu.tscn"
const SCENE_SONG_SELECT := "res://scenes/song_select/song_select.tscn"
const SCENE_GAMEPLAY := "res://scenes/gameplay/gameplay.tscn"
const SCENE_RESULTS := "res://scenes/results/results.tscn"
const SCENE_SETTINGS := "res://scenes/settings/settings_menu.tscn"
const SCENE_CONTROLS := "res://scenes/settings/controls_menu.tscn"
const SCENE_CREDITS := "res://scenes/main_menu/credits.tscn"

const FADE_TIME := 0.22

## Canción y dificultad elegidas en la selección.
var current_song: SongData = null
var current_difficulty := "medium"
## Si true, el gameplay graba las pulsaciones como nuevo chart.
var record_mode := false
## Resultado de la última partida (lo lee la pantalla de resultados).
var last_result: Dictionary = {}
## Índice de canción seleccionado (para volver al mismo sitio).
var song_select_index := 0

var _fade_layer: CanvasLayer
var _fade_rect: ColorRect
var _transitioning := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.02, 0.01, 0.05, 0.0)
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)
	_build_toast()
	InputManager.joypad_changed.connect(_on_joypad_changed)


# --- Avisos breves (p. ej. mando conectado) -------------------------------------

var _toast: PanelContainer
var _toast_label: Label
var _toast_tween: Tween


func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_child(_toast_label)
	_fade_layer.add_child(_toast)


## Muestra un aviso abajo en el centro durante unos segundos.
func toast(text: String, color := Color.WHITE) -> void:
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast.reset_size()
	_toast.position = Vector2((640.0 - _toast.size.x) / 2.0, 300.0)
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(2.5)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _on_joypad_changed(_device: int, connected: bool, joy_name: String) -> void:
	if connected:
		toast("MANDO CONECTADO: %s" % joy_name.to_upper(), Color("7dff7a"))
		Sfx.play("select")
	else:
		toast("MANDO DESCONECTADO", Color("ff4d6d"))
		Sfx.play("back")


## Cambia de escena con fundido a negro.
func change_scene(path: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade_rect, "color:a", 1.0, FADE_TIME)
	await t.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var t2 := create_tween()
	t2.tween_property(_fade_rect, "color:a", 0.0, FADE_TIME)
	await t2.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false


func is_transitioning() -> bool:
	return _transitioning


# --- Música de menú ------------------------------------------------------------
# Reproduce en bucle un fragmento de una canción mientras se navega por los
# menús, para que el fondo (focos y ecualizador) tenga algo a lo que reaccionar.

const MENU_LOOP_LENGTH := 20.0

var _menu_player: AudioStreamPlayer
var _menu_song: SongData
var _menu_tween: Tween


func play_menu_music() -> void:
	if _menu_player == null:
		_menu_player = AudioStreamPlayer.new()
		_menu_player.bus = SettingsManager.MUSIC_BUS
		add_child(_menu_player)
	if _menu_player.playing:
		return
	if SongManager.songs.is_empty():
		return
	_menu_song = SongManager.songs.pick_random()
	var stream := SongManager.load_audio(_menu_song)
	if stream == null:
		return
	_menu_player.stream = stream
	_menu_player.volume_db = -30.0
	_menu_player.play(_menu_song.preview_start)
	if _menu_tween:
		_menu_tween.kill()
	_menu_tween = create_tween()
	_menu_tween.tween_property(_menu_player, "volume_db", -6.0, 1.0)


func stop_menu_music(fade := 0.3) -> void:
	if _menu_player == null or not _menu_player.playing:
		return
	if _menu_tween:
		_menu_tween.kill()
	_menu_tween = create_tween()
	_menu_tween.tween_property(_menu_player, "volume_db", -40.0, fade)
	_menu_tween.tween_callback(_menu_player.stop)


## Pulso (fraccionario) de la música de menú, para animar al ritmo.
func menu_beat() -> float:
	if _menu_player and _menu_player.playing and _menu_song:
		var t := _menu_player.get_playback_position() - _menu_song.offset
		return t / (60.0 / _menu_song.bpm)
	return Time.get_ticks_msec() / 500.0


func _process(_delta: float) -> void:
	# Bucle del fragmento de música de menú.
	if _menu_player and _menu_player.playing and _menu_song:
		if _menu_player.get_playback_position() > _menu_song.preview_start + MENU_LOOP_LENGTH:
			_menu_player.seek(_menu_song.preview_start)


func start_song(song: SongData, difficulty: String, record := false) -> void:
	current_song = song
	current_difficulty = difficulty
	record_mode = record
	change_scene(SCENE_GAMEPLAY)


func show_results(result: Dictionary) -> void:
	last_result = result
	change_scene(SCENE_RESULTS)


func quit_game() -> void:
	SettingsManager.save_settings()
	get_tree().quit()
