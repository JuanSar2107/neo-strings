extends Node
## Descubre y carga canciones sin tocar código.
##
## Cada canción vive en su propia carpeta con un `song.json`:
##   res://songs/<id>/song.json   (canciones incluidas en el juego)
##   user://songs/<id>/song.json  (canciones añadidas por el jugador)
## Ver README para el formato completo.

signal songs_reloaded

const SONG_DIRS: Array[String] = ["res://songs", "user://songs"]
const SONG_FILE := "song.json"

var songs: Array[SongData] = []


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("user://songs")
	reload()


## Vuelve a escanear las carpetas de canciones.
func reload() -> void:
	songs.clear()
	for base in SONG_DIRS:
		_scan(base)
	songs.sort_custom(func(a: SongData, b: SongData) -> bool:
		return a.title.naturalnocasecmp_to(b.title) < 0)
	songs_reloaded.emit()


func _scan(base: String) -> void:
	var dir := DirAccess.open(base)
	if dir == null:
		return
	for sub in dir.get_directories():
		var folder := base.path_join(sub)
		var json_path := folder.path_join(SONG_FILE)
		if not FileAccess.file_exists(json_path):
			continue
		var data := _read_json(json_path)
		if data.is_empty():
			push_warning("song.json inválido: %s" % json_path)
			continue
		var song := SongData.from_dict(data, folder, sub)
		if song.difficulties.is_empty():
			push_warning("Canción sin dificultades: %s" % json_path)
			continue
		songs.append(song)


func get_song(id: String) -> SongData:
	for s in songs:
		if s.id == id:
			return s
	return null


## Carga el chart de una dificultad. Devuelve null si falla.
func load_chart(song: SongData, difficulty: String) -> ChartData:
	var path := song.chart_path(difficulty)
	if path == "" or not FileAccess.file_exists(path):
		push_error("Chart no encontrado: %s" % path)
		return null
	var data := _read_json(path)
	if data.is_empty():
		push_error("Chart inválido: %s" % path)
		return null
	var chart := ChartData.from_dict(data, song.bpm, song.offset)
	chart.difficulty = difficulty
	return chart


## Guarda un chart en JSON (usado por el grabador de charts).
func save_chart(chart: ChartData, path: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify(chart.to_dict(), "\t"))
	return OK


## Carga el audio de una canción. Soporta OGG, WAV y MP3, tanto
## importados (res://) como sueltos en disco (user://).
func load_audio(song: SongData) -> AudioStream:
	var path := song.audio_path()
	if path.begins_with("res://") and ResourceLoader.exists(path):
		return ResourceLoader.load(path) as AudioStream
	if not FileAccess.file_exists(path):
		push_error("Audio no encontrado: %s" % path)
		return null
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	push_error("Formato de audio no soportado: %s" % path)
	return null


static func _read_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return {}
	var data = JSON.parse_string(text)
	return data if typeof(data) == TYPE_DICTIONARY else {}
