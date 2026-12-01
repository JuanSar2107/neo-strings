class_name NoteData
extends RefCounted
## Una nota del chart: datos estáticos (tiempo, carril, duración, tipo)
## y estado en tiempo de ejecución que usa el gameplay para juzgarla.

enum Type { NORMAL, HOLD }

## Duración mínima (s) para que una nota se trate como nota larga.
const MIN_HOLD_LENGTH := 0.15

# --- Datos del chart ---------------------------------------------------------
var time: float = 0.0        ## Momento (s) en que la nota debe tocar la línea de golpeo.
var lane: int = 0            ## Carril 0..4 (Amarillo, Rojo, Azul, Verde, Naranja).
var duration: float = 0.0    ## Duración (s) de la cola si es nota larga.
var type: Type = Type.NORMAL
## Nota bonus: al acertarla sube el multiplicador bonus (×1 → ×2 → ×4).
var bonus := false

# --- Estado de juego ---------------------------------------------------------
var judged := false          ## Ya fue acertada o fallada.
var was_hit := false         ## La cabeza fue acertada.
var holding := false         ## Se está manteniendo la nota larga.
var hold_finished := false   ## La cola terminó (completa o soltada).
var hold_dropped := false    ## Se soltó antes de tiempo.
var hold_scored_until := 0.0 ## Último instante de la cola que ya sumó puntos.
var node: Node2D = null      ## Nodo visual asignado (pool), o null.


func _init(p_time := 0.0, p_lane := 0, p_duration := 0.0) -> void:
	time = p_time
	lane = p_lane
	duration = maxf(p_duration, 0.0)
	type = Type.HOLD if duration >= MIN_HOLD_LENGTH else Type.NORMAL
	if type == Type.NORMAL:
		duration = 0.0


func is_hold() -> bool:
	return type == Type.HOLD


func end_time() -> float:
	return time + duration


## Restablece el estado de juego (para reiniciar la canción).
func reset_state() -> void:
	judged = false
	was_hit = false
	holding = false
	hold_finished = false
	hold_dropped = false
	hold_scored_until = time
	node = null


func to_dict() -> Dictionary:
	var d := {"time": snappedf(time, 0.001), "lane": lane}
	if is_hold():
		d["length"] = snappedf(duration, 0.001)
	if bonus:
		d["bonus"] = true
	return d
