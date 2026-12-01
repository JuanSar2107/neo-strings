class_name ChartData
extends RefCounted
## Conjunto de notas de una dificultad. Se carga desde JSON.
##
## Formato del archivo (ver README):
## {
##   "notes": [
##     {"time": 1.50, "lane": 0},                 # nota simple (segundos)
##     {"beat": 4,    "lane": 2, "length_beats": 2}, # nota larga (en pulsos)
##     {"time": 3.00, "lane": 1, "length": 0.75}   # nota larga (segundos)
##   ]
## }
## Varias notas con el mismo tiempo forman un acorde.

var difficulty := ""
var notes: Array[NoteData] = []


## Crea un chart desde un diccionario JSON. `bpm` y `offset` permiten
## convertir posiciones en pulsos ("beat") a segundos.
static func from_dict(data: Dictionary, bpm: float, offset: float) -> ChartData:
	var chart := ChartData.new()
	var spb := 60.0 / maxf(bpm, 1.0)  # segundos por pulso
	var raw_notes: Array = data.get("notes", [])
	for raw in raw_notes:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var lane := int(raw.get("lane", -1))
		if lane < 0 or lane > 4:
			push_warning("Nota ignorada: carril inválido %s" % str(raw))
			continue
		var t: float
		if raw.has("beat"):
			t = offset + float(raw["beat"]) * spb
		else:
			t = float(raw.get("time", 0.0))
		var length := 0.0
		if raw.has("length_beats"):
			length = float(raw["length_beats"]) * spb
		elif raw.has("length"):
			length = float(raw["length"])
		var note := NoteData.new(t, lane, length)
		note.bonus = bool(raw.get("bonus", false))
		chart.notes.append(note)
	chart.sort_notes()
	# Si el chart no marca notas bonus, se colocan automáticamente
	# (se puede desactivar con "auto_bonus": false).
	if bool(data.get("auto_bonus", true)) and not chart.has_bonus_notes():
		chart.auto_mark_bonus(float(data.get("bonus_interval", AUTO_BONUS_INTERVAL)))
	return chart


## Segundos aproximados entre notas bonus colocadas automáticamente.
const AUTO_BONUS_INTERVAL := 10.0
## La primera nota bonus aparece como pronto a estos segundos de la primera nota.
const AUTO_BONUS_FIRST := 6.0


func has_bonus_notes() -> bool:
	for n in notes:
		if n.bonus:
			return true
	return false


## Marca como bonus aproximadamente una nota cada `interval` segundos.
## Solo elige notas sueltas (no acordes), para que se distingan bien.
## Es determinista: el mismo chart siempre da las mismas notas bonus.
func auto_mark_bonus(interval: float) -> void:
	if notes.is_empty():
		return
	var next_t := notes[0].time + AUTO_BONUS_FIRST
	for i in notes.size():
		var n := notes[i]
		if n.time < next_t:
			continue
		var in_chord := (i > 0 and is_equal_approx(notes[i - 1].time, n.time)) \
				or (i + 1 < notes.size() and is_equal_approx(notes[i + 1].time, n.time))
		if in_chord:
			continue
		n.bonus = true
		next_t = n.time + interval


func bonus_count() -> int:
	var c := 0
	for n in notes:
		if n.bonus:
			c += 1
	return c


func sort_notes() -> void:
	notes.sort_custom(func(a: NoteData, b: NoteData) -> bool:
		if is_equal_approx(a.time, b.time):
			return a.lane < b.lane
		return a.time < b.time)


func reset_state() -> void:
	for n in notes:
		n.reset_state()


func to_dict() -> Dictionary:
	var arr: Array = []
	for n in notes:
		arr.append(n.to_dict())
	return {"difficulty": difficulty, "notes": arr}
