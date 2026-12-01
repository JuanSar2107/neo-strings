class_name SongData
extends RefCounted
## Metadatos de una canción, leídos de `song.json` dentro de su carpeta.

const DIFFICULTY_ORDER := ["easy", "medium", "hard", "expert"]
const DIFFICULTY_NAMES := {
	"easy": "FÁCIL", "medium": "MEDIO", "hard": "DIFÍCIL", "expert": "EXPERTO",
}

var id := ""             ## Nombre de la carpeta; clave para récords.
var folder := ""         ## Ruta de la carpeta (res:// o user://).
var title := "Sin título"
var artist := "Desconocido"
var charter := ""
var genre := ""
var bpm := 120.0
var duration := 0.0      ## Duración en segundos (informativa; se usa la del audio si existe).
var offset := 0.0        ## Tiempo (s) del pulso 0, para charts en pulsos.
var preview_start := 0.0
var audio_file := ""
## difficulty -> {"chart": "archivo.json", "level": int}
var difficulties := {}


static func from_dict(data: Dictionary, p_folder: String, p_id: String) -> SongData:
	var s := SongData.new()
	s.id = p_id
	s.folder = p_folder
	s.title = str(data.get("title", s.title))
	s.artist = str(data.get("artist", s.artist))
	s.charter = str(data.get("charter", ""))
	s.genre = str(data.get("genre", ""))
	s.bpm = float(data.get("bpm", 120.0))
	s.duration = float(data.get("duration", 0.0))
	s.offset = float(data.get("offset", 0.0))
	s.preview_start = float(data.get("preview_start", 0.0))
	s.audio_file = str(data.get("audio", ""))
	var diffs: Dictionary = data.get("difficulties", {})
	for key in diffs:
		var entry = diffs[key]
		if typeof(entry) == TYPE_STRING:
			entry = {"chart": entry, "level": 1}
		s.difficulties[str(key)] = entry
	return s


func audio_path() -> String:
	return folder.path_join(audio_file)


func chart_path(difficulty: String) -> String:
	if not difficulties.has(difficulty):
		return ""
	return folder.path_join(str(difficulties[difficulty].get("chart", "")))


func difficulty_level(difficulty: String) -> int:
	return int(difficulties.get(difficulty, {}).get("level", 0))


## Dificultades disponibles en orden fácil → experto.
func sorted_difficulties() -> Array[String]:
	var out: Array[String] = []
	for d in DIFFICULTY_ORDER:
		if difficulties.has(d):
			out.append(d)
	for d in difficulties.keys():
		if not out.has(d):
			out.append(d)
	return out


static func difficulty_display(difficulty: String) -> String:
	return DIFFICULTY_NAMES.get(difficulty, difficulty.to_upper())


static func format_time(seconds: float) -> String:
	var s := int(round(seconds))
	return "%d:%02d" % [s / 60, s % 60]
