extends Node
## Configuración persistente del jugador (user://settings.cfg).
## Volúmenes, desfase de audio, velocidad de notas, pantalla completa, etc.

signal settings_changed

const PATH := "user://settings.cfg"
const MUSIC_BUS := "Music"
const SFX_BUS := "SFX"

var master_volume := 0.9
var music_volume := 0.9
var sfx_volume := 0.7
## Desfase de audio en milisegundos. Positivo = las notas llegan más tarde.
var audio_offset_ms := 0
## Velocidad de desplazamiento de las notas (1..10).
var note_speed := 5
var no_fail := false
var fullscreen := false
var show_fps := false
## Tamaño de ventana como múltiplo de 640x360 (0 = automático según el monitor).
var window_scale := 0
## Escalado: "auto", "integer" (píxel perfecto) o "fit" (ajustar). Ver DisplayManager.
var scale_mode := "auto"
## Controles por acción ("lane_0" -> [ {type, ...}, ... ]). Los gestiona InputManager.
var bindings := {}
## Formato antiguo (solo se lee para migrar configuraciones previas).
var lane_keys: Array[int] = []
var lane_pad: Array[Dictionary] = []

var _config := ConfigFile.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	load_settings()
	apply()


func _unhandled_input(event: InputEvent) -> void:
	# F11 alterna pantalla completa desde cualquier pantalla.
	if event is InputEventKey and event.pressed and not event.echo \
			and event.physical_keycode == KEY_F11:
		fullscreen = not fullscreen
		apply()
		save_settings()


## Crea los buses Music y SFX si el proyecto no los define.
func _ensure_audio_buses() -> void:
	for bus_name in [MUSIC_BUS, SFX_BUS]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx := AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")
	# Analizador de espectro en el bus de música: lo usan las luces del escenario.
	var music_idx := AudioServer.get_bus_index(MUSIC_BUS)
	var has_analyzer := false
	for i in AudioServer.get_bus_effect_count(music_idx):
		if AudioServer.get_bus_effect(music_idx, i) is AudioEffectSpectrumAnalyzer:
			has_analyzer = true
	if not has_analyzer:
		var analyzer := AudioEffectSpectrumAnalyzer.new()
		analyzer.buffer_length = 0.1
		AudioServer.add_bus_effect(music_idx, analyzer)


## Instancia del analizador de espectro del bus de música (o null).
func get_spectrum() -> AudioEffectSpectrumAnalyzerInstance:
	var idx := AudioServer.get_bus_index(MUSIC_BUS)
	for i in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx, i) is AudioEffectSpectrumAnalyzer:
			return AudioServer.get_bus_effect_instance(idx, i) as AudioEffectSpectrumAnalyzerInstance
	return null


func load_settings() -> void:
	if _config.load(PATH) != OK:
		return
	master_volume = _config.get_value("audio", "master", master_volume)
	music_volume = _config.get_value("audio", "music", music_volume)
	sfx_volume = _config.get_value("audio", "sfx", sfx_volume)
	audio_offset_ms = _config.get_value("audio", "offset_ms", audio_offset_ms)
	note_speed = _config.get_value("game", "note_speed", note_speed)
	no_fail = _config.get_value("game", "no_fail", no_fail)
	fullscreen = _config.get_value("video", "fullscreen", fullscreen)
	show_fps = _config.get_value("video", "show_fps", show_fps)
	window_scale = int(_config.get_value("video", "window_scale", window_scale))
	scale_mode = str(_config.get_value("video", "scale_mode", scale_mode))
	if scale_mode not in ["auto", "integer", "fit"]:
		scale_mode = "auto"
	var keys = _config.get_value("input", "lane_keys", [])
	lane_keys.clear()
	for k in keys:
		lane_keys.append(int(k))
	var pads = _config.get_value("input", "lane_pad", [])
	lane_pad.clear()
	for p in pads:
		if typeof(p) == TYPE_DICTIONARY:
			lane_pad.append(p)
	var b = _config.get_value("input", "bindings", {})
	bindings = b if typeof(b) == TYPE_DICTIONARY else {}


func save_settings() -> void:
	_config.set_value("audio", "master", master_volume)
	_config.set_value("audio", "music", music_volume)
	_config.set_value("audio", "sfx", sfx_volume)
	_config.set_value("audio", "offset_ms", audio_offset_ms)
	_config.set_value("game", "note_speed", note_speed)
	_config.set_value("game", "no_fail", no_fail)
	_config.set_value("video", "fullscreen", fullscreen)
	_config.set_value("video", "show_fps", show_fps)
	_config.set_value("video", "window_scale", window_scale)
	_config.set_value("video", "scale_mode", scale_mode)
	if _config.has_section_key("input", "lane_keys"):
		_config.erase_section_key("input", "lane_keys")
	if _config.has_section_key("input", "lane_pad"):
		_config.erase_section_key("input", "lane_pad")
	_config.set_value("input", "bindings", bindings)
	_config.save(PATH)


## Aplica los volúmenes y avisa del cambio (DisplayManager aplica la pantalla).
func apply() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume(MUSIC_BUS, music_volume)
	_set_bus_volume(SFX_BUS, sfx_volume)
	# El modo de ventana y el escalado los aplica DisplayManager al recibir esta señal.
	settings_changed.emit()


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))
	AudioServer.set_bus_mute(idx, linear <= 0.001)


## Velocidad de scroll en píxeles por segundo según `note_speed`.
func scroll_speed_px() -> float:
	return 150.0 + 30.0 * note_speed


func audio_offset_sec() -> float:
	return audio_offset_ms / 1000.0
