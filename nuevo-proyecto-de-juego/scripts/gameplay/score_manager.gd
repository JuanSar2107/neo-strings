class_name ScoreManager
extends Node
## Puntuación, combo, multiplicador, barra de energía y estadísticas.

signal score_changed(score: int)
signal combo_changed(combo: int, multiplier: int)
signal energy_changed(energy: float)
signal multiplier_up(multiplier: int)
## Cambio del multiplicador bonus (1, 2 o 4). `gained` = true si subió.
signal bonus_changed(level: int, gained: bool)
signal failed

const MAX_MULTIPLIER := 4
## Niveles del multiplicador bonus: cada nota bonus sube un nivel.
const BONUS_LEVELS: Array[int] = [1, 2, 4]
## Segundos (de canción) que dura cada nivel bonus antes de bajar al anterior.
## Es mayor que la separación entre notas bonus (~10 s) para poder encadenarlas.
const BONUS_DURATION := 12.0
const NOTES_PER_MULTIPLIER := 10
## Puntos por pulso mantenido en una nota larga (antes del multiplicador).
const HOLD_POINTS_PER_BEAT := 25.0

const ENERGY_START := 0.5
const ENERGY_GAIN := {
	Judgement.Grade.PERFECT: 0.025,
	Judgement.Grade.GREAT: 0.02,
	Judgement.Grade.GOOD: 0.01,
}
const ENERGY_MISS := -0.065
const ENERGY_GHOST := -0.01

var score := 0
var combo := 0
var max_combo := 0
var multiplier := 1          ## multiplicador por combo (×1..×4)
var bonus_level := 1         ## multiplicador bonus (×1, ×2, ×4)
var bonus_until := 0.0       ## tiempo de canción en que baja el nivel bonus
var bonus_hits := 0
var bonus_total := 0
var max_total_multiplier := 1
var energy := ENERGY_START
var total_notes := 0
var counts := {
	Judgement.Grade.PERFECT: 0,
	Judgement.Grade.GREAT: 0,
	Judgement.Grade.GOOD: 0,
	Judgement.Grade.MISS: 0,
}
var ghost_presses := 0
var holds_completed := 0
var holds_dropped := 0
var hold_score := 0.0
## Registro de errores: [{time, lane, kind}] kind = "miss" | "ghost" | "drop"
var error_log: Array[Dictionary] = []
## Desfases de cada acierto (s), para calcular si el jugador va adelantado o tarde.
var _offsets: PackedFloat32Array = []
var bpm := 120.0
var no_fail := false
var has_failed := false


func setup(p_total_notes: int, p_bpm: float, p_no_fail: bool, p_bonus_total := 0) -> void:
	total_notes = p_total_notes
	bonus_total = p_bonus_total
	bpm = p_bpm
	no_fail = p_no_fail


func register_hit(grade: Judgement.Grade, offset: float, is_bonus := false, song_time := 0.0) -> void:
	if is_bonus:
		_raise_bonus(song_time)
	counts[grade] += 1
	_offsets.append(offset)
	combo += 1
	max_combo = maxi(max_combo, combo)
	var old_mult := multiplier
	multiplier = mini(1 + combo / NOTES_PER_MULTIPLIER, MAX_MULTIPLIER)
	max_total_multiplier = maxi(max_total_multiplier, total_multiplier())
	if multiplier > old_mult:
		multiplier_up.emit(multiplier)
	_add_score(Judgement.POINTS[grade] * total_multiplier())
	_change_energy(ENERGY_GAIN.get(grade, 0.0))
	combo_changed.emit(combo, multiplier)


func register_miss(note: NoteData) -> void:
	counts[Judgement.Grade.MISS] += 1
	error_log.append({"time": note.time, "lane": note.lane, "kind": "miss"})
	_break_combo()
	_change_energy(ENERGY_MISS)


## Pulsación sin nota: no rompe el combo pero resta un poco de energía.
func register_ghost(lane: int, time: float) -> void:
	ghost_presses += 1
	if error_log.size() < 500:
		error_log.append({"time": time, "lane": lane, "kind": "ghost"})
	_change_energy(ENERGY_GHOST)


func register_hold_tick(seconds: float) -> void:
	var pts := seconds * (bpm / 60.0) * HOLD_POINTS_PER_BEAT * total_multiplier()
	hold_score += pts
	var whole := int(hold_score)
	if whole > 0:
		hold_score -= whole
		_add_score(whole)


func register_hold_end(note: NoteData, dropped: bool) -> void:
	if dropped:
		holds_dropped += 1
		error_log.append({"time": note.end_time(), "lane": note.lane, "kind": "drop"})
	else:
		holds_completed += 1


## Multiplicador real de los puntos: combo × bonus (máximo ×16).
func total_multiplier() -> int:
	return multiplier * bonus_level


## Sube el bonus un nivel (×1 → ×2 → ×4) y reinicia su duración.
func _raise_bonus(song_time: float) -> void:
	bonus_hits += 1
	var i := BONUS_LEVELS.find(bonus_level)
	bonus_level = BONUS_LEVELS[mini(i + 1, BONUS_LEVELS.size() - 1)]
	bonus_until = song_time + BONUS_DURATION
	max_total_multiplier = maxi(max_total_multiplier, total_multiplier())
	bonus_changed.emit(bonus_level, true)


## Llamar cada frame: cuando se acaba el tiempo, el bonus baja un nivel
## (×4 → ×2 → ×1), y cada nivel dura de nuevo BONUS_DURATION.
func update_bonus(song_time: float) -> void:
	if bonus_level > 1 and song_time >= bonus_until:
		var i := BONUS_LEVELS.find(bonus_level)
		bonus_level = BONUS_LEVELS[maxi(i - 1, 0)]
		bonus_until = song_time + BONUS_DURATION
		bonus_changed.emit(bonus_level, false)


## Tiempo restante del nivel bonus actual (0..1), para la barra del HUD.
func bonus_time_ratio(song_time: float) -> float:
	if bonus_level <= 1:
		return 0.0
	return clampf((bonus_until - song_time) / BONUS_DURATION, 0.0, 1.0)


func _break_combo() -> void:
	combo = 0
	multiplier = 1
	combo_changed.emit(combo, multiplier)


func _add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func _change_energy(delta: float) -> void:
	energy = clampf(energy + delta, 0.0, 1.0)
	energy_changed.emit(energy)
	if energy <= 0.0 and not no_fail and not has_failed:
		has_failed = true
		failed.emit()


func judged_count() -> int:
	var c := 0
	for g in counts:
		c += counts[g]
	return c


func hits() -> int:
	return counts[Judgement.Grade.PERFECT] + counts[Judgement.Grade.GREAT] + counts[Judgement.Grade.GOOD]


## Precisión ponderada (0..100) sobre las notas juzgadas.
func accuracy() -> float:
	var judged := judged_count()
	if judged == 0:
		return 100.0
	var sum := 0.0
	for g in counts:
		sum += counts[g] * Judgement.ACCURACY_WEIGHT[g]
	return sum / judged * 100.0


## Porcentaje de notas acertadas sobre el total del chart.
func hit_percent() -> float:
	if total_notes == 0:
		return 0.0
	return float(hits()) / total_notes * 100.0


## Desfase medio en milisegundos (negativo = el jugador va adelantado).
func mean_offset_ms() -> float:
	if _offsets.is_empty():
		return 0.0
	var s := 0.0
	for o in _offsets:
		s += o
	return s / _offsets.size() * 1000.0


func build_result(song: SongData, difficulty: String) -> Dictionary:
	# Al fallar, las notas no jugadas cuentan como no acertadas.
	var acc_total := float(maxi(total_notes, 1))
	var weighted := 0.0
	for g in counts:
		weighted += counts[g] * Judgement.ACCURACY_WEIGHT[g]
	var accuracy_full := weighted / acc_total * 100.0
	var full_combo: bool = counts[Judgement.Grade.MISS] == 0 and hits() == total_notes and total_notes > 0
	var rank := "F" if has_failed else Judgement.rank_for(accuracy_full, full_combo)
	return {
		"song_id": song.id if song else "",
		"title": song.title if song else "",
		"artist": song.artist if song else "",
		"difficulty": difficulty,
		"score": score,
		"accuracy": accuracy_full,
		"hit_percent": hit_percent(),
		"max_combo": max_combo,
		"total_notes": total_notes,
		"hits": hits(),
		"misses": total_notes - hits(),
		"perfect": counts[Judgement.Grade.PERFECT],
		"great": counts[Judgement.Grade.GREAT],
		"good": counts[Judgement.Grade.GOOD],
		"ghost_presses": ghost_presses,
		"holds_completed": holds_completed,
		"holds_dropped": holds_dropped,
		"bonus_hits": bonus_hits,
		"bonus_total": bonus_total,
		"max_multiplier": max_total_multiplier,
		"mean_offset_ms": mean_offset_ms(),
		"full_combo": full_combo,
		"failed": has_failed,
		"rank": rank,
		"errors": error_log.duplicate(),
	}
