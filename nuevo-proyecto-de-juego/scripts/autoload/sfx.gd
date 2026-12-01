extends Node
## Efectos de sonido de interfaz y gameplay con un pequeño pool de reproductores.
## Uso: Sfx.play("move")

const SOUNDS := {
	"move": "res://assets/audio/sfx/move.wav",
	"select": "res://assets/audio/sfx/select.wav",
	"back": "res://assets/audio/sfx/back.wav",
	"start": "res://assets/audio/sfx/start.wav",
	"miss": "res://assets/audio/sfx/miss.wav",
	"count": "res://assets/audio/sfx/count.wav",
	"score_tick": "res://assets/audio/sfx/score_tick.wav",
	"rank": "res://assets/audio/sfx/rank.wav",
	"fail": "res://assets/audio/sfx/fail.wav",
}
const POOL_SIZE := 8

var _streams := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SOUNDS:
		var path: String = SOUNDS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = SettingsManager.SFX_BUS
		add_child(p)
		_players.append(p)


func play(sound: String, pitch := 1.0, volume_db := 0.0) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()
