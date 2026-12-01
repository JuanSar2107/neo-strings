extends Control
## Editor de controles: cada acción (carriles, pausa, grabar chart) puede
## tener varias teclas y botones de mando. Se pueden añadir, reemplazar y
## borrar.
##
##   ▲▼          elegir acción
##   ◄►          elegir control dentro de la fila (o "+ AÑADIR")
##   ENTER / A   reemplazar el control elegido o añadir uno nuevo
##   SUPR / X    borrar el control elegido
##   ESC / B     volver
## Ratón: clic izquierdo = elegir/editar, clic derecho = borrar.

const CAPTURE_TIME := 5.0
const FRETS_TEX := preload("res://assets/sprites/frets.png")

const COL_KEY := Color(0.92, 0.9, 1.0)
const COL_PAD := Color("7dff7a")
const COL_DIM := Color(0.6, 0.5, 0.85)
const COL_SEL := Color("ffd23f")

@onready var rows_root: VBoxContainer = %Rows
@onready var help_label: Label = %Help
@onready var message_label: Label = %Message
@onready var pads_label: Label = %PadsLabel
@onready var test_frets: Node2D = %TestFrets

var _row := 0
var _col := 0
var _capturing := false
var _capture_left := 0.0
var _test: Array[Sprite2D] = []
var _msg_tween: Tween
## Filas: acciones editables y luego las opciones "RESTABLECER" y "VOLVER".
var _row_ids: Array = []


func _ready() -> void:
	GameManager.play_menu_music()
	_row_ids = InputManager.EDITABLE_ACTIONS.duplicate()
	_row_ids.append("reset")
	_row_ids.append("back")
	for lane in 5:
		var s := Sprite2D.new()
		s.texture = FRETS_TEX
		s.region_enabled = true
		s.region_rect = Rect2(lane * 32, 0, 32, 20)
		s.position = Vector2(lane * 40, 0)
		test_frets.add_child(s)
		_test.append(s)
	message_label.modulate.a = 0.0
	InputManager.joypad_changed.connect(func(_d, _c, _n): _refresh())
	_refresh()


# --- Construcción de la lista ------------------------------------------------------

func _is_action_row(r: int) -> bool:
	return r < InputManager.EDITABLE_ACTIONS.size()


func _bindings_of(r: int) -> Array:
	return InputManager.get_bindings(_row_ids[r]) if _is_action_row(r) else []


## Número de columnas seleccionables de una fila (controles + "AÑADIR").
func _col_count(r: int) -> int:
	if not _is_action_row(r):
		return 1
	var n := _bindings_of(r).size()
	return n + (1 if n < InputManager.MAX_BINDINGS else 0)


func _refresh() -> void:
	for c in rows_root.get_children():
		c.queue_free()
	_col = clampi(_col, 0, _col_count(_row) - 1)
	for r in _row_ids.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.custom_minimum_size = Vector2(0, 15)
		rows_root.add_child(row)
		var selected_row := r == _row
		var name_l := Label.new()
		name_l.custom_minimum_size = Vector2(118, 0)
		row.add_child(name_l)
		if not _is_action_row(r):
			var t := "RESTABLECER TODO" if _row_ids[r] == "reset" else "VOLVER"
			name_l.text = ("► " if selected_row else "  ") + t
			name_l.add_theme_color_override("font_color", COL_SEL if selected_row else COL_DIM)
			continue
		var action: StringName = _row_ids[r]
		name_l.text = ("► " if selected_row else "  ") + InputManager.action_name(action)
		var lane := InputManager.LANE_ACTIONS.find(action)
		var name_col := LaneColors.get_color(lane) if lane >= 0 else Color("5cf2ff")
		name_l.add_theme_color_override("font_color", name_col.lightened(0.25) if selected_row else name_col)
		# Controles fijos (no editables).
		for b in InputManager.get_fixed(action):
			row.add_child(_chip(InputManager.binding_name(b) + "*", COL_DIM, false, false, -1, -1))
		var list := _bindings_of(r)
		for i in list.size():
			var b: Dictionary = list[i]
			var sel := selected_row and _col == i
			var text := InputManager.binding_name(b)
			if sel and _capturing:
				text = "...%d" % ceili(_capture_left)
			var col := COL_PAD if InputManager.is_pad_binding(b) else COL_KEY
			row.add_child(_chip(text, col, sel, true, r, i))
		if list.size() < InputManager.MAX_BINDINGS:
			var sel := selected_row and _col == list.size()
			var text := "+ AÑADIR"
			if sel and _capturing:
				text = "...%d" % ceili(_capture_left)
			row.add_child(_chip(text, COL_DIM if not sel else COL_SEL, sel, true, r, list.size()))
	_update_help()
	_update_pads()


func _chip(text: String, color: Color, selected: bool, clickable: bool, r: int, c: int) -> Control:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	sb.set_border_width_all(1)
	sb.bg_color = Color(0.25, 0.08, 0.35, 0.95) if selected else Color(0.08, 0.04, 0.16, 0.9)
	sb.border_color = COL_SEL if selected else Color(color, 0.45)
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", COL_SEL if selected else color)
	p.add_child(l)
	if clickable:
		p.mouse_filter = Control.MOUSE_FILTER_STOP
		p.gui_input.connect(_on_chip_input.bind(r, c))
	return p


func _update_help() -> void:
	if _capturing:
		var action: StringName = _row_ids[_row]
		help_label.text = "PULSA UNA TECLA, BOTÓN, GATILLO O STICK PARA %s  (%d)\nESC CANCELA" % [
			InputManager.action_name(action), ceili(_capture_left)]
	elif _is_action_row(_row):
		var on_add := _col >= _bindings_of(_row).size()
		if on_add:
			help_label.text = "ENTER / A: AÑADIR UN CONTROL NUEVO\n◄► ELEGIR   ESC / B VOLVER"
		else:
			help_label.text = "ENTER / A: REEMPLAZAR   SUPR / X: BORRAR\n◄► ELEGIR   ESC / B VOLVER"
	else:
		help_label.text = "ENTER / A: ACEPTAR"


func _update_pads() -> void:
	var pads := InputManager.joypad_names()
	if pads.is_empty():
		pads_label.text = "SIN MANDOS CONECTADOS (CONECTA UNO POR USB)"
		pads_label.add_theme_color_override("font_color", COL_DIM)
	else:
		pads_label.text = "MANDO: " + ", ".join(pads).to_upper()
		pads_label.add_theme_color_override("font_color", COL_PAD)


func _show_message(text: String, ok := true) -> void:
	if text == "":
		return
	message_label.text = text
	message_label.add_theme_color_override("font_color", COL_PAD if ok else Color("ff4d6d"))
	if _msg_tween:
		_msg_tween.kill()
	message_label.modulate.a = 1.0
	_msg_tween = create_tween()
	_msg_tween.tween_interval(2.5)
	_msg_tween.tween_property(message_label, "modulate:a", 0.0, 0.4)


# --- Bucle y entrada ---------------------------------------------------------------

func _process(delta: float) -> void:
	for lane in 5:
		var down := InputManager.is_lane_pressed(lane)
		_test[lane].region_rect = Rect2(lane * 32, 20 if down else 0, 32, 20)
	if _capturing:
		var before := ceili(_capture_left)
		_capture_left -= delta
		if _capture_left <= 0.0:
			_capturing = false
			Sfx.play("back")
			_show_message("TIEMPO AGOTADO", false)
			_refresh()
		elif ceili(_capture_left) != before:
			_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_transitioning():
		return
	if _capturing:
		_capture(event)
		return
	if event.is_action_pressed("ui_cancel"):
		_back()
	elif InputManager.nav_pressed(event, &"ui_up", true):
		_move_row(-1)
	elif InputManager.nav_pressed(event, &"ui_down", true):
		_move_row(1)
	elif InputManager.nav_pressed(event, &"ui_left", true):
		_move_col(-1)
	elif InputManager.nav_pressed(event, &"ui_right", true):
		_move_col(1)
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_activate()
	elif _is_delete(event):
		get_viewport().set_input_as_handled()
		_delete()


func _is_delete(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		return event.physical_keycode in [KEY_DELETE, KEY_BACKSPACE]
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_X
	return false


func _move_row(dir: int) -> void:
	_row = posmod(_row + dir, _row_ids.size())
	Sfx.play("move")
	_refresh()


func _move_col(dir: int) -> void:
	var n := _col_count(_row)
	if n <= 1:
		return
	_col = clampi(_col + dir, 0, n - 1)
	Sfx.play("move", 1.15)
	_refresh()


func _on_chip_input(event: InputEvent, r: int, c: int) -> void:
	if _capturing or not (event is InputEventMouseButton and event.pressed):
		return
	_row = r
	_col = c
	if event.button_index == MOUSE_BUTTON_LEFT:
		_activate()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		_delete()


func _activate() -> void:
	var id = _row_ids[_row]
	if id is String and id == "reset":
		InputManager.reset_defaults()
		Sfx.play("select")
		_show_message("CONTROLES RESTABLECIDOS")
		_refresh()
		return
	if id is String and id == "back":
		_back()
		return
	_capturing = true
	_capture_left = CAPTURE_TIME
	Sfx.play("select")
	_refresh()


func _delete() -> void:
	if not _is_action_row(_row) or _col >= _bindings_of(_row).size():
		return
	var msg := InputManager.remove_binding(_row_ids[_row], _col)
	var ok := msg.contains("QUITADO")
	Sfx.play("back" if ok else "miss")
	_show_message(msg, ok)
	_refresh()


## Espera el nuevo control y lo asigna.
func _capture(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_capturing = false
		Sfx.play("back")
		_refresh()
		return
	var b := InputManager.binding_from_event(event)
	if b.is_empty():
		return  # suelta de botón, eje poco pulsado...: seguir esperando
	get_viewport().set_input_as_handled()
	_capturing = false
	var action: StringName = _row_ids[_row]
	var replace_index := _col if _col < _bindings_of(_row).size() else -1
	var msg := InputManager.assign(action, b, replace_index)
	var ok := msg.contains("ASIGNADO")
	Sfx.play("select" if ok else "miss")
	_show_message(msg, ok)
	_refresh()


func _back() -> void:
	Sfx.play("back")
	GameManager.change_scene(GameManager.SCENE_MAIN_MENU)
