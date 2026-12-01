extends Node
## Récords personales por canción y dificultad (user://records.json).

const PATH := "user://records.json"

## "song_id|difficulty" -> {score, accuracy, rank, max_combo, full_combo}
var _records := {}


func _ready() -> void:
	_load()


func _key(song_id: String, difficulty: String) -> String:
	return "%s|%s" % [song_id, difficulty]


func get_record(song_id: String, difficulty: String) -> Dictionary:
	return _records.get(_key(song_id, difficulty), {})


## Guarda el resultado si supera el récord. Devuelve true si es nuevo récord.
func submit(song_id: String, difficulty: String, result: Dictionary) -> bool:
	if result.get("failed", false):
		return false
	var key := _key(song_id, difficulty)
	var old: Dictionary = _records.get(key, {})
	if not old.is_empty() and int(old.get("score", 0)) >= int(result.get("score", 0)):
		# Aun sin récord de puntos, conservar un full combo conseguido.
		if result.get("full_combo", false) and not old.get("full_combo", false):
			old["full_combo"] = true
			_save()
		return false
	_records[key] = {
		"score": int(result.get("score", 0)),
		"accuracy": float(result.get("accuracy", 0.0)),
		"rank": str(result.get("rank", "F")),
		"max_combo": int(result.get("max_combo", 0)),
		"full_combo": bool(result.get("full_combo", false)) or bool(old.get("full_combo", false)),
	}
	_save()
	return true


func _load() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var text := FileAccess.get_file_as_string(PATH)
	var data = JSON.parse_string(text)
	if typeof(data) == TYPE_DICTIONARY:
		_records = data


func _save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_records, "\t"))
