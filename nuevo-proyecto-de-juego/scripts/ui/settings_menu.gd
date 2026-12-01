extends Control
## Configuración: volúmenes, velocidad de notas, desfase de audio,
## modo sin fallar, pantalla completa y FPS.
## ▲▼ elegir · ◄► cambiar · ENTER activar · ESC guardar y volver

@onready var rows_root: VBoxContainer = %Rows
@onready var help_label: Label = %Help

## [id, nombre, tipo, ayuda]
const OPTIONS := [
	["master", "VOLUMEN GENERAL", "volume", "VOLUMEN DE TODO EL JUEGO."],
	["music", "MÚSICA", "volume", "VOLUMEN DE LAS CANCIONES."],
	["sfx", "EFECTOS", "volume", "VOLUMEN DE LOS SONIDOS DE INTERFAZ."],
	["speed", "VELOCIDAD DE NOTAS", "speed", "MÁS VELOCIDAD = NOTAS MÁS SEPARADAS Y FÁCILES DE LEER."],
	["offset", "DESFASE DE AUDIO", "offset", "SI LAS NOTAS LLEGAN ANTES QUE EL SONIDO, SÚBELO. USA CALIBRAR."],
	["calibrate", "CALIBRAR DESFASE", "action", "PULSA AL RITMO DEL METRÓNOMO PARA MEDIR TU DESFASE."],
	["no_fail", "MODO SIN FALLAR", "bool", "LA CANCIÓN NO TERMINA AUNQUE LA ENERGÍA LLEGUE A CERO."],
	["fullscreen", "PANTALLA COMPLETA", "bool", "TAMBIÉN CON F11 EN CUALQUIER MOMENTO."],
	["window_size", "TAMAÑO DE VENTANA", "window", "AUTO = EL MAYOR TAMAÑO NÍTIDO QUE CABE EN TU MONITOR."],
	["scaling", "ESCALADO", "scaling", "AUTO ELIGE ENTRE PÍXEL PERFECTO Y AJUSTAR SEGÚN TU PANTALLA."],
	["fps", "MOSTRAR FPS", "bool", "MUESTRA LOS FOTOGRAMAS POR SEGUNDO EN PARTIDA."],
	["back", "VOLVER", "action", "GUARDA LOS CAMBIOS Y VUELVE AL MENÚ."],
]

var _index := 0
var _rows: Array[HBoxContainer] = []
var _values: Array[Label] = []


func _ready() -> void:
	GameManager.play_menu_music()
	for opt in OPTIONS:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(380, 13)
		var name_l := Label.new()
		name_l.text = opt[1]
		name_l.custom_minimum_size = Vector2(190, 0)
		row.add_child(name_l)
		var val := Label.new()
		val.custom_minimum_size = Vector2(180, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(val)
		rows_root.add_child(row)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.gui_input.connect(_on_row_input.bind(_rows.size()))
		_rows.append(row)
		_values.append(val)
	DisplayManager.display_changed.connect(_refresh)
	get_tree().root.size_changed.connect(_refresh)
	_refresh()


func _on_row_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if i == _index:
				_activate()
			else:
				_index = i
				Sfx.play("move")
				_refresh()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_index = i
			_change(1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_index = i
			_change(-1)


func _refresh() -> void:
	var s := SettingsManager
	for i in OPTIONS.size():
		var id: String = OPTIONS[i][0]
		var v := ""
		match id:
			"master": v = _vol_text(s.master_volume)
			"music": v = _vol_text(s.music_volume)
			"sfx": v = _vol_text(s.sfx_volume)
			"speed": v = "◄ %d ►" % s.note_speed
			"offset": v = "◄ %+d MS ►" % s.audio_offset_ms
			"window_size": v = "◄ %s ►" % _window_text()
			"scaling": v = "◄ %s ►" % DisplayManager.scale_mode_name(s.scale_mode)
			"no_fail", "fullscreen", "fps":
				var on := false
				match id:
					"no_fail": on = s.no_fail
					"fullscreen": on = s.fullscreen
					"fps": on = s.show_fps
				v = "SÍ" if on else "NO"
			_: v = ""
		_values[i].text = v
		var selected := i == _index
		var name_l := _rows[i].get_child(0) as Label
		name_l.text = ("► " if selected else "  ") + OPTIONS[i][1]
		var col := Color("ffd23f") if selected else Color(0.8, 0.75, 0.95)
		name_l.add_theme_color_override("font_color", col)
		_values[i].add_theme_color_override("font_color", col if selected else Color("5cf2ff"))
	help_label.text = OPTIONS[_index][3]
	if OPTIONS[_index][0] in ["window_size", "scaling", "fullscreen"]:
		help_label.text += "\n" + DisplayManager.describe()


func _vol_text(v: float) -> String:
	var n := roundi(v * 10.0)
	return "◄ %s%s %3d%% ►" % ["|".repeat(n), ".".repeat(10 - n), roundi(v * 100.0)]


func _unhandled_input(event: InputEvent) -> void:
	if GameManager.is_transitioning():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		_back()
	elif InputManager.nav_pressed(event, &"ui_up", true):
		_index = posmod(_index - 1, OPTIONS.size())
		Sfx.play("move")
		_refresh()
	elif InputManager.nav_pressed(event, &"ui_down", true):
		_index = posmod(_index + 1, OPTIONS.size())
		Sfx.play("move")
		_refresh()
	elif InputManager.nav_pressed(event, &"ui_left", true):
		_change(-1)
	elif InputManager.nav_pressed(event, &"ui_right", true):
		_change(1)
	elif event.is_action_pressed("ui_accept"):
		_activate()


func _change(dir: int) -> void:
	var s := SettingsManager
	var id: String = OPTIONS[_index][0]
	match id:
		"master": s.master_volume = clampf(snappedf(s.master_volume + dir * 0.1, 0.1), 0.0, 1.0)
		"music": s.music_volume = clampf(snappedf(s.music_volume + dir * 0.1, 0.1), 0.0, 1.0)
		"sfx": s.sfx_volume = clampf(snappedf(s.sfx_volume + dir * 0.1, 0.1), 0.0, 1.0)
		"speed": s.note_speed = clampi(s.note_speed + dir, 1, 10)
		"offset": s.audio_offset_ms = clampi(s.audio_offset_ms + dir * 5, -300, 300)
		"window_size":
			if OS.has_feature("web"):
				return
			# 0 = AUTO, luego 1..máximo que cabe en el monitor.
			s.window_scale = posmod(s.window_scale + dir, DisplayManager.max_window_scale() + 1)
		"scaling":
			var modes := DisplayManager.SCALE_MODES
			s.scale_mode = modes[posmod(modes.find(s.scale_mode) + dir, modes.size())]
		"no_fail", "fullscreen", "fps":
			_activate()
			return
		_:
			return
	s.apply()
	Sfx.play("move", 1.0 + 0.1 * dir)
	_refresh()


func _activate() -> void:
	var s := SettingsManager
	var id: String = OPTIONS[_index][0]
	match id:
		"no_fail": s.no_fail = not s.no_fail
		"fullscreen": s.fullscreen = not s.fullscreen
		"fps": s.show_fps = not s.show_fps
		"calibrate":
			Sfx.play("select")
			s.save_settings()
			GameManager.change_scene("res://scenes/settings/calibration.tscn")
			return
		"back":
			_back()
			return
		_:
			return
	s.apply()
	Sfx.play("select")
	_refresh()


func _back() -> void:
	SettingsManager.save_settings()
	Sfx.play("back")
	GameManager.change_scene(GameManager.SCENE_MAIN_MENU)


func _window_text() -> String:
	if OS.has_feature("web"):
		return "NAVEGADOR"
	var s := SettingsManager
	var scale := DisplayManager.effective_window_scale()
	var size := DisplayManager.BASE * scale
	var text := "%dx%d" % [size.x, size.y]
	if s.window_scale <= 0:
		text = "AUTO (%s)" % text
	if s.fullscreen:
		text += " *"
	return text
