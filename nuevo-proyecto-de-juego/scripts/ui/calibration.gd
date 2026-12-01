extends Control
## Calibración del desfase de audio.
## Suena un metrónomo; el jugador pulsa cualquier tecla de carril (o ESPACIO)
## en cada clic. Se mide la diferencia media entre la pulsación y el pulso
## real según el reloj de audio, y se propone como desfase.

const BPM := 120.0
const FIRST_BEAT := 1.0   ## El primer clic del WAV está en t = 1 s.
const MIN_SAMPLES := 8

@onready var info: Label = %Info
@onready var result_label: Label = %Result
@onready var pulse: ColorRect = %Pulse

var _player: AudioStreamPlayer
var _offsets: Array[float] = []
var _latency := 0.0


func _ready() -> void:
	GameManager.stop_menu_music()
	_latency = AudioServer.get_output_latency()
	InputManager.reset_lane_state()
	_player = AudioStreamPlayer.new()
	_player.bus = SettingsManager.MUSIC_BUS
	_player.stream = load("res://assets/audio/metronome.wav")
	add_child(_player)
	_player.finished.connect(_player.play)
	_player.play()
	_update_text()


func _audio_time() -> float:
	return _player.get_playback_position() + AudioServer.get_time_since_last_mix() - _latency


func _process(_delta: float) -> void:
	var spb := 60.0 / BPM
	var t := _audio_time() - FIRST_BEAT
	var phase := fposmod(t, spb) / spb
	pulse.color = Color(1.0, 0.82, 0.25, clampf(1.0 - phase * 3.0, 0.0, 1.0))


func _unhandled_input(event: InputEvent) -> void:
	var is_key: bool = event is InputEventKey and event.pressed and not event.echo
	# Pausa (ESC, START o lo asignado en Controles): cancelar.
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Sfx.play("back")
		GameManager.change_scene(GameManager.SCENE_SETTINGS)
		return
	# ENTER o SELECT del mando: guardar.
	if (is_key and (event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_KP_ENTER)) or \
			(event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_BACK):
		get_viewport().set_input_as_handled()
		if _offsets.size() >= MIN_SAMPLES:
			SettingsManager.audio_offset_ms = _suggested_ms()
			SettingsManager.save_settings()
			Sfx.play("select")
			GameManager.change_scene(GameManager.SCENE_SETTINGS)
		return
	# Pulsación de ritmo: cualquier carril (teclado o mando) o ESPACIO.
	var tapped: bool = is_key and event.physical_keycode == KEY_SPACE
	for change in InputManager.parse_lane_event(event):
		if change[1]:
			tapped = true
	if not tapped:
		return
	get_viewport().set_input_as_handled()
	var spb := 60.0 / BPM
	var t := _audio_time() - FIRST_BEAT
	if t < -spb * 0.5:
		return
	var nearest := roundf(t / spb) * spb
	var off := t - nearest
	if absf(off) < spb * 0.4:
		_offsets.append(off)
		if _offsets.size() > 24:
			_offsets.pop_front()
	_update_text()


## Mediana de los desfases (más robusta que la media), en ms.
func _suggested_ms() -> int:
	var sorted := _offsets.duplicate()
	sorted.sort()
	return roundi(sorted[sorted.size() / 2] * 1000.0)


func _update_text() -> void:
	info.text = "PULSA CUALQUIER CARRIL (TECLADO O MANDO) O ESPACIO\nAL RITMO DE CADA CLIC.\n\nMUESTRAS: %d / %d" % [_offsets.size(), MIN_SAMPLES]
	if _offsets.size() >= MIN_SAMPLES:
		result_label.text = "DESFASE MEDIDO: %+d MS\nENTER/SELECT = GUARDAR   ESC/START = CANCELAR" % _suggested_ms()
	else:
		result_label.text = "ACTUAL: %+d MS   -   ESC/START = CANCELAR" % SettingsManager.audio_offset_ms
