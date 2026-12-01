extends Control
## Pantalla de resultados estilo arcade: las cifras cuentan hacia arriba,
## luego aparece el rango con un "sello" y el registro de errores.

const COUNT_TIME := 0.5

@onready var header: Label = %Header
@onready var song_label: Label = %SongLabel
@onready var stats: GridContainer = %Stats
@onready var rank_label: Label = %RankLabel
@onready var badge_label: Label = %BadgeLabel
@onready var timeline: ErrorTimeline = %Timeline
@onready var info_label: Label = %InfoLabel
@onready var menu: ArcadeMenu = %Menu

var _r: Dictionary
var _value_labels: Array[Label] = []
var _skip := false


func _ready() -> void:
	_r = GameManager.last_result
	if _r.is_empty():
		_r = {"title": "-", "difficulty": "medium", "score": 0, "accuracy": 0.0, "rank": "F"}
	GameManager.play_menu_music()
	var failed: bool = _r.get("failed", false)
	header.text = "CANCIÓN FALLIDA" if failed else "RESULTADOS"
	header.add_theme_color_override("font_color", Color("ff4d6d") if failed else Color("ffd23f"))
	song_label.text = "%s - %s" % [str(_r.get("title", "")).to_upper(), SongData.difficulty_display(str(_r.get("difficulty", "")))]
	rank_label.text = ""
	badge_label.text = ""
	info_label.text = ""
	var duration := 0.0
	if GameManager.current_song:
		duration = GameManager.current_song.duration
	timeline.setup(_r.get("errors", []), maxf(duration, 1.0))
	timeline.modulate.a = 0.0
	menu.add_item("retry", "REINTENTAR")
	menu.add_item("select", "ELEGIR CANCIÓN")
	menu.add_item("menu", "MENÚ PRINCIPAL")
	menu.item_chosen.connect(_on_item)
	menu.modulate.a = 0.0
	_animate()


func _row(title: String, color := Color(0.6, 0.5, 0.85)) -> Label:
	var t := Label.new()
	t.text = title
	t.add_theme_color_override("font_color", color)
	t.custom_minimum_size = Vector2(130, 0)
	stats.add_child(t)
	var v := Label.new()
	v.text = "0"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.custom_minimum_size = Vector2(90, 0)
	stats.add_child(v)
	_value_labels.append(v)
	return v


func _animate() -> void:
	var total := int(_r.get("total_notes", 0))
	var offset_ms := float(_r.get("mean_offset_ms", 0.0))
	var rows := [
		["PUNTUACIÓN", float(_r.get("score", 0)), "%07d", Color("ffffff")],
		["PRECISIÓN", float(_r.get("accuracy", 0.0)), "%.2f%%", Color("ffffff")],
		["NOTAS ACERTADAS", float(_r.get("hits", 0)), "%d/" + str(total), Color("ffffff")],
		["NOTAS FALLADAS", float(_r.get("misses", 0)), "%d", Judgement.COLORS[Judgement.Grade.MISS]],
		["MEJOR COMBO", float(_r.get("max_combo", 0)), "%d", Color("5cf2ff")],
		["PERFECT", float(_r.get("perfect", 0)), "%d", Judgement.COLORS[Judgement.Grade.PERFECT]],
		["GREAT", float(_r.get("great", 0)), "%d", Judgement.COLORS[Judgement.Grade.GREAT]],
		["GOOD", float(_r.get("good", 0)), "%d", Judgement.COLORS[Judgement.Grade.GOOD]],
		["NOTAS LARGAS", float(_r.get("holds_completed", 0)), "%d", Color("ffffff")],
		["NOTAS BONUS ★", float(_r.get("bonus_hits", 0)), "%d/" + str(int(_r.get("bonus_total", 0))), Color("ffe25c")],
		["MULT. MÁXIMO", float(_r.get("max_multiplier", 1)), "×%d", Color("ffe25c")],
		["PULSACIONES EXTRA", float(_r.get("ghost_presses", 0)), "%d", Color("ffffff")],
	]
	for row in rows:
		var l := _row(row[0])
		l.add_theme_color_override("font_color", row[3])
		l.modulate.a = 0.0
	await get_tree().create_timer(0.35).timeout
	for i in rows.size():
		var row: Array = rows[i]
		var label := _value_labels[i]
		label.modulate.a = 1.0
		var target: float = row[1]
		var fmt: String = row[2]
		if _skip or i >= 2:
			label.text = fmt % target if fmt.contains("%.") else fmt % int(target)
			Sfx.play("score_tick", 1.0 + i * 0.05)
			await get_tree().create_timer(0.06 if not _skip else 0.0).timeout
			continue
		# Puntuación y precisión cuentan con sonido.
		var elapsed := 0.0
		while elapsed < COUNT_TIME and not _skip:
			elapsed += get_process_delta_time()
			var v := target * clampf(elapsed / COUNT_TIME, 0.0, 1.0)
			label.text = fmt % v if fmt.contains("%.") else fmt % int(v)
			if Engine.get_process_frames() % 3 == 0:
				Sfx.play("score_tick", 1.0 + elapsed)
			await get_tree().process_frame
		label.text = fmt % target if fmt.contains("%.") else fmt % int(target)
	# Desfase medio: ayuda a calibrar.
	var hint := "A TIEMPO"
	if offset_ms < -8.0:
		hint = "VAS ADELANTADO"
	elif offset_ms > 8.0:
		hint = "VAS ATRASADO"
	info_label.text = "DESFASE MEDIO: %+.0f MS (%s)" % [offset_ms, hint]
	if _r.has("recorded_path"):
		info_label.text = "CHART GRABADO (%d NOTAS):\n%s" % [int(_r.get("recorded_notes", 0)), str(_r["recorded_path"])]
	await get_tree().create_timer(0.25 if not _skip else 0.0).timeout
	_stamp_rank()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(timeline, "modulate:a", 1.0, 0.3)
	tw.tween_property(menu, "modulate:a", 1.0, 0.3)
	menu.focus_item(0)


func _stamp_rank() -> void:
	var rank := str(_r.get("rank", "F"))
	rank_label.text = rank
	rank_label.add_theme_color_override("font_color", Judgement.rank_color(rank))
	rank_label.scale = Vector2(3, 3)
	rank_label.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(rank_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(rank_label, "modulate:a", 1.0, 0.15)
	Sfx.play("rank")
	var badges: Array[String] = []
	if _r.get("full_combo", false):
		badges.append("★ FULL COMBO ★")
	if _r.get("new_record", false):
		badges.append("¡NUEVO RÉCORD!")
	badge_label.text = "\n".join(badges)


func _process(_delta: float) -> void:
	if badge_label.text != "":
		badge_label.modulate.a = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.01)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") and menu.modulate.a < 1.0:
		_skip = true
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and menu.modulate.a >= 1.0:
		_on_item("select")


func _on_item(id: String) -> void:
	match id:
		"retry":
			GameManager.stop_menu_music()
			GameManager.change_scene(GameManager.SCENE_GAMEPLAY)
		"select":
			GameManager.change_scene(GameManager.SCENE_SONG_SELECT)
		"menu":
			GameManager.change_scene(GameManager.SCENE_MAIN_MENU)
