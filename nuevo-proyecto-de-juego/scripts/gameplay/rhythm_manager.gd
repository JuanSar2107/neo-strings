class_name RhythmManager
extends Node
## Reloj musical ("conductor").
##
## Todo el gameplay lee el tiempo de aquí. El tiempo se deriva de la posición
## real de reproducción del audio (no de temporizadores), corregida con la
## latencia de salida y el tiempo transcurrido desde la última mezcla:
##
##   t = playback_position + time_since_last_mix - output_latency - offset_usuario
##
## Ese valor "crudo" avanza a saltos (cada bloque de mezcla), así que para la
## parte visual se suaviza con el reloj del sistema y se mantiene monótono.
## Para juzgar pulsaciones se usa `precise_time()`, que recalcula el valor
## en el instante exacto de la pulsación.
##
## Antes de que empiece la música hay una cuenta atrás (`lead_in`) en la que
## el tiempo es negativo y se mide con Time.get_ticks_usec().

signal beat(beat_index: int)

## Corrección máxima antes de "saltar" directamente al tiempo del audio.
const RESYNC_THRESHOLD := 0.035
const SMOOTHING := 0.12

var bpm := 120.0
var beat_offset := 0.0       ## Tiempo (s) del pulso 0.
var user_offset := 0.0       ## Calibración del jugador (s).
var lead_in := 2.0           ## Segundos de cuenta atrás antes del audio.
var end_time := 0.0          ## Tiempo en el que se considera terminada la canción.

## Tiempo de canción suavizado (s). Negativo durante la cuenta atrás.
var song_time := 0.0

var _player: AudioStreamPlayer
var _running := false
var _audio_started := false
var _finished := false
var _paused := false
var _start_usec := 0
var _pause_usec := 0
var _output_latency := 0.0
var _last_beat := -999


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = SettingsManager.MUSIC_BUS
	add_child(_player)
	_output_latency = AudioServer.get_output_latency()


func setup(stream: AudioStream, p_bpm: float, p_beat_offset: float, chart_end: float) -> void:
	_player.stream = stream
	bpm = maxf(p_bpm, 1.0)
	beat_offset = p_beat_offset
	user_offset = SettingsManager.audio_offset_sec()
	var audio_len := stream.get_length() if stream else 0.0
	end_time = maxf(audio_len, chart_end + 1.5)


## Inicia la cuenta atrás; la música arranca cuando el tiempo llega a 0.
func start(p_lead_in: float) -> void:
	lead_in = p_lead_in
	song_time = -lead_in
	_start_usec = Time.get_ticks_usec()
	_running = true
	_audio_started = false
	_finished = false
	_last_beat = -999


func stop() -> void:
	_running = false
	_player.stop()


func pause() -> void:
	if _paused or not _running:
		return
	_paused = true
	_pause_usec = Time.get_ticks_usec()
	_player.stream_paused = true


func resume() -> void:
	if not _paused:
		return
	_paused = false
	_start_usec += Time.get_ticks_usec() - _pause_usec
	_player.stream_paused = false


func is_finished() -> bool:
	return _finished


func get_player() -> AudioStreamPlayer:
	return _player


## Avanza el reloj. Lo llama el gameplay una vez por frame, antes que nada.
func update(delta: float) -> void:
	if not _running or _paused:
		return
	if not _audio_started:
		var t := _lead_in_time()
		if t >= 0.0:
			# Arranca el audio exactamente en el punto que corresponde.
			_player.play(maxf(t, 0.0))
			_audio_started = true
		song_time = t
	else:
		var raw := _audio_time()
		var predicted := song_time + delta * _player.pitch_scale
		if absf(raw - predicted) > RESYNC_THRESHOLD:
			song_time = raw
		else:
			song_time = lerpf(predicted, raw, SMOOTHING)
		# Nunca retroceder (evita notas que "tiemblan").
		song_time = maxf(song_time, predicted - delta * 0.5)
	_emit_beats()
	if song_time >= end_time:
		_finished = true


## Tiempo exacto para juzgar una pulsación en este instante.
func precise_time() -> float:
	if not _audio_started:
		return _lead_in_time()
	return _audio_time()


func _lead_in_time() -> float:
	return -lead_in + (Time.get_ticks_usec() - _start_usec) / 1_000_000.0


func _audio_time() -> float:
	if not _player.playing:
		# El audio terminó: seguir con el reloj suavizado.
		return song_time
	# Grabando con Movie Maker (--write-movie) el audio se mezcla al ritmo de los
	# fotogramas, no en tiempo real: la posición de reproducción ya es exacta.
	if OS.has_feature("movie"):
		return _player.get_playback_position()
	var t := _player.get_playback_position() + AudioServer.get_time_since_last_mix() - _output_latency
	return t - user_offset


func _emit_beats() -> void:
	var b := current_beat_index()
	if b != _last_beat:
		_last_beat = b
		beat.emit(b)


func seconds_per_beat() -> float:
	return 60.0 / bpm


## Pulso actual (fraccionario).
func current_beat() -> float:
	return (song_time - beat_offset) / seconds_per_beat()


func current_beat_index() -> int:
	return floori(current_beat())


## Fase dentro del pulso actual (0..1). Útil para animaciones.
func beat_phase() -> float:
	var b := current_beat()
	return b - floorf(b)


## Progreso de la canción 0..1.
func progress() -> float:
	if end_time <= 0.0:
		return 0.0
	return clampf(song_time / end_time, 0.0, 1.0)
