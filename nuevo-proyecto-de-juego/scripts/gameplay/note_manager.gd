class_name NoteManager
extends Node2D
## Aparición, movimiento, pool y juicio de las notas.
##
## No usa temporizadores: en cada frame coloca cada nota según
##   y = hit_y - (nota.time - song_time) * velocidad
## de modo que la posición depende solo del reloj musical.

signal note_hit(note: NoteData, grade: Judgement.Grade, offset: float)
signal note_missed(note: NoteData)
signal hold_tick(note: NoteData, seconds: float)
signal hold_completed(note: NoteData)
signal hold_dropped(note: NoteData)

## Margen para soltar una nota larga sin penalización antes del final.
const HOLD_RELEASE_GRACE := 0.12
const POOL_PREWARM := 48

@export var note_scene: PackedScene

var lane_x: Array[float] = []
var hit_y := 318.0
var spawn_y := -20.0
var scroll_speed := 300.0

var _notes: Array[NoteData] = []
var _spawn_index := 0
var _active: Array[NoteData] = []
## Cola de notas por carril (ordenadas) e índice de la primera sin juzgar.
var _lane_notes: Array = [[], [], [], [], []]
var _lane_head: Array[int] = [0, 0, 0, 0, 0]
var _holding: Array = [null, null, null, null, null]
var _pool: Array[Note] = []


func setup(chart: ChartData, p_lane_x: Array[float], p_hit_y: float, speed: float) -> void:
	lane_x = p_lane_x
	hit_y = p_hit_y
	scroll_speed = speed
	_notes = chart.notes if chart else ([] as Array[NoteData])
	for n in _notes:
		n.reset_state()
	_spawn_index = 0
	_active.clear()
	_lane_notes = [[], [], [], [], []]
	_lane_head = [0, 0, 0, 0, 0]
	_holding = [null, null, null, null, null]
	for n in _notes:
		_lane_notes[n.lane].append(n)
	for i in POOL_PREWARM:
		_pool.append(_create_node())


## Tiempo (s) que una nota tarda en cruzar la pantalla hasta la línea.
func lookahead() -> float:
	return (hit_y - spawn_y) / scroll_speed


func update(song_time: float) -> void:
	_spawn(song_time)
	_check_misses(song_time)
	_update_holds(song_time)
	_place(song_time)


func _spawn(song_time: float) -> void:
	var limit := song_time + lookahead()
	while _spawn_index < _notes.size() and _notes[_spawn_index].time <= limit:
		var n := _notes[_spawn_index]
		_spawn_index += 1
		if n.judged:
			continue
		var node := _acquire()
		node.setup(n)
		n.node = node
		_active.append(n)


func _check_misses(song_time: float) -> void:
	for lane in 5:
		var q: Array = _lane_notes[lane]
		while _lane_head[lane] < q.size():
			var n: NoteData = q[_lane_head[lane]]
			if n.judged:
				_lane_head[lane] += 1
				continue
			if song_time - n.time > Judgement.WINDOW_GOOD:
				n.judged = true
				n.was_hit = false
				_lane_head[lane] += 1
				note_missed.emit(n)
				continue
			break


func _update_holds(song_time: float) -> void:
	for lane in 5:
		var n: NoteData = _holding[lane]
		if n == null:
			continue
		var until := minf(song_time, n.end_time())
		if until > n.hold_scored_until:
			hold_tick.emit(n, until - n.hold_scored_until)
			n.hold_scored_until = until
		if song_time >= n.end_time():
			_finish_hold(n, false)


func _place(song_time: float) -> void:
	var i := 0
	while i < _active.size():
		var n := _active[i]
		var node := n.node as Note
		var y := hit_y - (n.time - song_time) * scroll_speed
		var keep := true
		if n.is_hold():
			var end_y := hit_y - (n.end_time() - song_time) * scroll_speed
			if n.holding:
				node.position = Vector2(lane_x[n.lane], hit_y)
				node.gem.visible = false
				node.set_tail(maxf(hit_y - end_y, 0.0))
			else:
				node.position = Vector2(lane_x[n.lane], y)
				node.set_tail(maxf(y - end_y, 0.0))
				if n.was_hit:
					node.gem.visible = false
			if end_y > 380.0 or (n.hold_finished and not n.hold_dropped):
				keep = false
		else:
			node.position = Vector2(lane_x[n.lane], y)
			if n.was_hit or y > 380.0:
				keep = false
		if n.judged and not n.was_hit and node:
			node.gem.modulate = Color(0.45, 0.4, 0.55, 0.85)
			node.halo.visible = false  # una nota bonus fallada pierde su brillo
		if keep:
			i += 1
		else:
			_release_node(n)
			_active.remove_at(i)


## Intenta acertar una nota en `lane` en el tiempo `t`.
## Devuelve true si golpeó una nota.
func try_hit(lane: int, t: float) -> bool:
	var q: Array = _lane_notes[lane]
	var idx := _lane_head[lane]
	while idx < q.size():
		var n: NoteData = q[idx]
		if n.judged:
			idx += 1
			continue
		var offset := t - n.time  # negativo = temprano
		if offset < -Judgement.WINDOW_GOOD:
			return false  # demasiado pronto para la siguiente nota
		var grade := Judgement.grade_for_offset(offset)
		if grade == Judgement.Grade.MISS:
			return false
		n.judged = true
		n.was_hit = true
		if n.is_hold():
			n.holding = true
			n.hold_scored_until = maxf(t, n.time)
			_holding[lane] = n
		note_hit.emit(n, grade, offset)
		return true
	return false


## Notifica que se soltó el botón de un carril.
func release(lane: int, t: float) -> void:
	var n: NoteData = _holding[lane]
	if n == null:
		return
	if t < n.end_time() - HOLD_RELEASE_GRACE:
		_finish_hold(n, true)
	else:
		_finish_hold(n, false)


func is_holding(lane: int) -> bool:
	return _holding[lane] != null


func _finish_hold(n: NoteData, dropped: bool) -> void:
	n.holding = false
	n.hold_finished = true
	n.hold_dropped = dropped
	_holding[n.lane] = null
	if n.node:
		(n.node as Note).queue_redraw()
	if dropped:
		hold_dropped.emit(n)
	else:
		hold_completed.emit(n)


func total_notes() -> int:
	return _notes.size()


func last_note_end() -> float:
	var t := 0.0
	for n in _notes:
		t = maxf(t, n.end_time())
	return t


# --- Pool de nodos -----------------------------------------------------------

func _create_node() -> Note:
	var node: Note = note_scene.instantiate()
	add_child(node)
	node.visible = false
	return node


func _acquire() -> Note:
	if _pool.is_empty():
		return _create_node()
	return _pool.pop_back()


func _release_node(n: NoteData) -> void:
	if n.node:
		var node := n.node as Note
		node.recycle()
		_pool.append(node)
		n.node = null
