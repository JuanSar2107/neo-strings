extends Node
## Asignación de controles del juego, para teclado y mandos USB.
##
## Cada acción editable (los cinco carriles, pausa y grabar chart) tiene una
## lista de controles: teclas, botones de mando o ejes (gatillos, sticks).
## Se pueden añadir, reemplazar y borrar desde la pantalla Controles. Todo se
## registra en InputMap en tiempo de ejecución y se guarda en settings.cfg.
##
## Formato de un control (Dictionary):
##   {"type": "key", "code": KEY_D}                 tecla (physical_keycode)
##   {"type": "button", "index": JOY_BUTTON_A}      botón de mando
##   {"type": "axis", "axis": JOY_AXIS_..., "sign": 1 | -1}   gatillo / stick

signal bindings_changed
signal joypad_changed(device: int, connected: bool, joy_name: String)

const LANE_COUNT := 5
const LANE_ACTIONS: Array[StringName] = [&"lane_0", &"lane_1", &"lane_2", &"lane_3", &"lane_4"]
const ACTION_PAUSE := &"pause"
const ACTION_RECORD := &"record_chart"
## Acciones que el jugador puede reasignar, en el orden en que se muestran.
const EDITABLE_ACTIONS: Array[StringName] = [
	&"lane_0", &"lane_1", &"lane_2", &"lane_3", &"lane_4", &"pause", &"record_chart",
]
const ACTION_NAMES := {
	&"lane_0": "AMARILLO", &"lane_1": "ROJO", &"lane_2": "AZUL", &"lane_3": "VERDE",
	&"lane_4": "NARANJA", &"pause": "PAUSA", &"record_chart": "GRABAR CHART",
}
## Máximo de controles por acción.
const MAX_BINDINGS := 4

## Controles por defecto. Mando por colores de Xbox: Y amarillo, B rojo,
## X azul, A verde y LB naranja (igual que la mayoría de guitarras USB).
const DEFAULTS := {
	&"lane_0": [{"type": "key", "code": KEY_D}, {"type": "button", "index": JOY_BUTTON_Y}],
	&"lane_1": [{"type": "key", "code": KEY_F}, {"type": "button", "index": JOY_BUTTON_B}],
	&"lane_2": [{"type": "key", "code": KEY_J}, {"type": "button", "index": JOY_BUTTON_X}],
	&"lane_3": [{"type": "key", "code": KEY_K}, {"type": "button", "index": JOY_BUTTON_A}],
	&"lane_4": [{"type": "key", "code": KEY_L}, {"type": "button", "index": JOY_BUTTON_LEFT_SHOULDER}],
	&"pause": [{"type": "button", "index": JOY_BUTTON_START}],
	&"record_chart": [{"type": "key", "code": KEY_R}, {"type": "button", "index": JOY_BUTTON_BACK}],
}
## Controles fijos que siempre funcionan y no se pueden quitar (evitan que
## el jugador se quede sin forma de pausar o salir).
const FIXED := {
	&"pause": [{"type": "key", "code": KEY_ESCAPE}],
}
## Teclas reservadas: no se pueden asignar a ninguna acción editable.
const RESERVED_KEYS: Array[int] = [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_F11]
## Botones reservados para carriles (START pausa, GUIA es del sistema).
const RESERVED_LANE_BUTTONS: Array[int] = [JOY_BUTTON_START, JOY_BUTTON_GUIDE]
## Umbral para considerar pulsado un gatillo o stick.
const AXIS_DEADZONE := 0.5

const BUTTON_NAMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "SELECT", JOY_BUTTON_GUIDE: "GUIA", JOY_BUTTON_START: "START",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "CRUZ ▲", JOY_BUTTON_DPAD_DOWN: "CRUZ ▼",
	JOY_BUTTON_DPAD_LEFT: "CRUZ ◄", JOY_BUTTON_DPAD_RIGHT: "CRUZ ►",
}
const AXIS_NAMES := {
	JOY_AXIS_LEFT_X: ["STICK I ◄", "STICK I ►"],
	JOY_AXIS_LEFT_Y: ["STICK I ▲", "STICK I ▼"],
	JOY_AXIS_RIGHT_X: ["STICK D ◄", "STICK D ►"],
	JOY_AXIS_RIGHT_Y: ["STICK D ▲", "STICK D ▼"],
	JOY_AXIS_TRIGGER_LEFT: ["LT", "LT"],
	JOY_AXIS_TRIGGER_RIGHT: ["RT", "RT"],
}

## acción -> Array de controles (Dictionary)
var _bindings := {}
## Fuentes que mantienen pulsado cada carril ("k68", "d0_b3", "d0_a5"...).
## Un carril está pulsado si tiene al menos una fuente activa; así varios
## controles del mismo carril pueden usarse a la vez sin pulsaciones fantasma.
var _down_sources: Array[Dictionary] = [{}, {}, {}, {}, {}]
var _nav_state := {}
## true si el último control usado fue un mando (para mostrar sus nombres).
var last_used_pad := false


func _ready() -> void:
	_load()
	_setup_ui_actions()
	_apply_bindings()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	last_used_pad = not Input.get_connected_joypads().is_empty()


# --- Carga, guardado y registro en InputMap ------------------------------------------

func _load() -> void:
	_bindings = {}
	for action in EDITABLE_ACTIONS:
		_bindings[action] = (DEFAULTS[action] as Array).duplicate(true)
	var saved: Dictionary = SettingsManager.bindings
	if not saved.is_empty():
		for action in EDITABLE_ACTIONS:
			if saved.has(str(action)):
				var list: Array = []
				for b in saved[str(action)]:
					if typeof(b) == TYPE_DICTIONARY and _is_valid(b):
						list.append(_normalize(b))
				if not list.is_empty() or not _is_lane(action):
					_bindings[action] = list
		return
	# Migración desde la versión anterior (una tecla + un control por carril).
	var old_keys: Array[int] = SettingsManager.lane_keys
	var old_pad: Array[Dictionary] = SettingsManager.lane_pad
	for lane in LANE_COUNT:
		var list: Array = []
		if old_keys.size() == LANE_COUNT:
			list.append({"type": "key", "code": old_keys[lane]})
		else:
			list.append(DEFAULTS[LANE_ACTIONS[lane]][0].duplicate())
		if old_pad.size() == LANE_COUNT:
			list.append(_normalize(old_pad[lane]))
		else:
			list.append(DEFAULTS[LANE_ACTIONS[lane]][1].duplicate())
		_bindings[LANE_ACTIONS[lane]] = list


func _save() -> void:
	var out := {}
	for action in EDITABLE_ACTIONS:
		out[str(action)] = (_bindings[action] as Array).duplicate(true)
	SettingsManager.bindings = out
	SettingsManager.save_settings()


## Navegación de menús con mando: A acepta, B cancela.
func _setup_ui_actions() -> void:
	for action in [ACTION_PAUSE, ACTION_RECORD]:
		if not InputMap.has_action(action):
			InputMap.add_action(action, AXIS_DEADZONE)
	_add_event_once(&"ui_accept", _to_event({"type": "button", "index": JOY_BUTTON_A}))
	_add_event_once(&"ui_cancel", _to_event({"type": "button", "index": JOY_BUTTON_B}))


func _add_event_once(action: StringName, ev: InputEvent) -> void:
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


func _apply_bindings() -> void:
	for action in EDITABLE_ACTIONS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, AXIS_DEADZONE)
		for b in FIXED.get(action, []):
			InputMap.action_add_event(action, _to_event(b))
		for b in _bindings[action]:
			var ev := _to_event(b)
			if ev:
				InputMap.action_add_event(action, ev)
	bindings_changed.emit()


static func _to_event(b: Dictionary) -> InputEvent:
	match str(b.get("type", "")):
		"key":
			var k := InputEventKey.new()
			k.physical_keycode = int(b.get("code", 0)) as Key
			return k
		"button":
			var jb := InputEventJoypadButton.new()
			jb.button_index = int(b.get("index", 0)) as JoyButton
			jb.device = -1
			return jb
		"axis":
			var m := InputEventJoypadMotion.new()
			m.axis = int(b.get("axis", 0)) as JoyAxis
			m.axis_value = 1.0 if int(b.get("sign", 1)) >= 0 else -1.0
			m.device = -1
			return m
	return null


static func _is_valid(b: Dictionary) -> bool:
	return str(b.get("type", "")) in ["key", "button", "axis"]


## Convierte los números a int (ConfigFile/JSON pueden devolver float).
static func _normalize(b: Dictionary) -> Dictionary:
	var out := {"type": str(b.get("type", ""))}
	match out["type"]:
		"key":
			out["code"] = int(b.get("code", 0))
		"button":
			out["index"] = int(b.get("index", 0))
		"axis":
			out["axis"] = int(b.get("axis", 0))
			out["sign"] = 1 if int(b.get("sign", 1)) >= 0 else -1
	return out


static func _is_lane(action: StringName) -> bool:
	return LANE_ACTIONS.has(action)


# --- Edición de controles ----------------------------------------------------------------

func get_bindings(action: StringName) -> Array:
	return _bindings.get(action, [])


func get_fixed(action: StringName) -> Array:
	return FIXED.get(action, [])


static func action_name(action: StringName) -> String:
	return ACTION_NAMES.get(action, str(action).to_upper())


## Convierte un evento en un control asignable, o {} si no sirve.
func binding_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey and event.pressed and not event.echo:
		return {"type": "key", "code": int(event.physical_keycode)}
	if event is InputEventJoypadButton and event.pressed:
		return {"type": "button", "index": int(event.button_index)}
	if event is InputEventJoypadMotion and absf(event.axis_value) >= 0.6:
		return {"type": "axis", "axis": int(event.axis), "sign": 1 if event.axis_value > 0 else -1}
	return {}


## Comprueba si un control se puede asignar a una acción.
## Devuelve "" si se puede, o el motivo si no.
func check_binding(action: StringName, b: Dictionary) -> String:
	if b.is_empty():
		return "CONTROL NO VÁLIDO"
	if b["type"] == "key" and RESERVED_KEYS.has(int(b["code"])):
		return "%s ESTÁ RESERVADA" % binding_name(b)
	if b["type"] == "button" and _is_lane(action) and RESERVED_LANE_BUTTONS.has(int(b["index"])):
		return "%s NO SE PUEDE USAR EN UN CARRIL" % binding_name(b)
	return ""


## Acción que ya usa este control (o &"" si ninguna).
func action_using(b: Dictionary, except: StringName = &"") -> StringName:
	for action in EDITABLE_ACTIONS:
		if action == except:
			continue
		if (_bindings[action] as Array).has(b):
			return action
	return &""


## Añade (index = -1) o reemplaza (index >= 0) un control de una acción.
## Si otra acción lo usaba, se le quita. Devuelve un mensaje para mostrar.
func assign(action: StringName, b: Dictionary, index := -1) -> String:
	var problem := check_binding(action, b)
	if problem != "":
		return problem
	var list: Array = _bindings[action]
	var existing := list.find(b)
	if existing != -1 and existing != index:
		return "%s YA ESTÁ EN %s" % [binding_name(b), action_name(action)]
	var msg := "%s ASIGNADO A %s" % [binding_name(b), action_name(action)]
	var other := action_using(b, action)
	if other != &"":
		var other_list: Array = _bindings[other]
		other_list.erase(b)
		# Un carril nunca se queda sin control: hereda el que se reemplaza.
		if other_list.is_empty() and _is_lane(other) and index >= 0 and index < list.size():
			other_list.append(list[index])
		msg += " (QUITADO DE %s)" % action_name(other)
	if index >= 0 and index < list.size():
		list[index] = b
	else:
		if list.size() >= MAX_BINDINGS:
			return "MÁXIMO %d CONTROLES POR ACCIÓN" % MAX_BINDINGS
		list.append(b)
	_save()
	_apply_bindings()
	return msg


## Borra un control. Los carriles deben conservar al menos uno.
func remove_binding(action: StringName, index: int) -> String:
	var list: Array = _bindings[action]
	if index < 0 or index >= list.size():
		return ""
	if _is_lane(action) and list.size() <= 1:
		return "%s NECESITA AL MENOS UN CONTROL" % action_name(action)
	var b: Dictionary = list[index]
	list.remove_at(index)
	_save()
	_apply_bindings()
	return "%s QUITADO DE %s" % [binding_name(b), action_name(action)]


func reset_action(action: StringName) -> void:
	_bindings[action] = (DEFAULTS[action] as Array).duplicate(true)
	# Quitar de otras acciones los controles por defecto recuperados.
	for b in _bindings[action]:
		var other := action_using(b, action)
		if other != &"" and (_bindings[other] as Array).size() > 1:
			(_bindings[other] as Array).erase(b)
	_save()
	_apply_bindings()


func reset_defaults() -> void:
	for action in EDITABLE_ACTIONS:
		_bindings[action] = (DEFAULTS[action] as Array).duplicate(true)
	_save()
	_apply_bindings()


# --- Lectura de eventos ---------------------------------------------------------------------

## Devuelve el carril (0..4) que corresponde a este evento, o -1.
func lane_for_event(event: InputEvent) -> int:
	for lane in LANE_COUNT:
		if event.is_action(LANE_ACTIONS[lane]):
			return lane
	return -1


## Convierte un evento en cambios de estado de carril.
## Devuelve una lista de [carril, pulsado] solo cuando el carril cambia
## (los ejes envían muchos eventos seguidos; aquí se filtran).
func parse_lane_event(event: InputEvent) -> Array:
	var out: Array = []
	if event is InputEventKey and event.is_echo():
		return out
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		last_used_pad = true
	elif event is InputEventKey:
		last_used_pad = false
	for lane in LANE_COUNT:
		var action := LANE_ACTIONS[lane]
		if not event.is_action(action):
			continue
		var src := _source_id(event)
		var down := event.is_action_pressed(action)
		var sources := _down_sources[lane]
		var was_down := not sources.is_empty()
		if down:
			sources[src] = true
		else:
			sources.erase(src)
		var is_down := not sources.is_empty()
		if is_down != was_down:
			out.append([lane, is_down])
	return out


func _source_id(event: InputEvent) -> String:
	if event is InputEventJoypadButton:
		return "d%d_b%d" % [event.device, event.button_index]
	if event is InputEventJoypadMotion:
		return "d%d_a%d" % [event.device, event.axis]
	if event is InputEventKey:
		return "k%d" % event.physical_keycode
	return "?"


## Olvida qué carriles estaban pulsados (al entrar en una escena nueva).
func reset_lane_state() -> void:
	for d in _down_sources:
		d.clear()


## Igual que event.is_action_pressed(action, allow_echo), pero un stick
## analógico solo cuenta una vez al cruzar el umbral (si no, cada pequeño
## movimiento del stick saltaría una opción del menú).
func nav_pressed(event: InputEvent, action: StringName, allow_echo := false) -> bool:
	if event is InputEventJoypadMotion:
		if not event.is_action(action):
			return false
		var pressed := event.is_action_pressed(action)
		var was: bool = _nav_state.get(action, false)
		_nav_state[action] = pressed
		return pressed and not was
	return event.is_action_pressed(action, allow_echo)


func is_lane_pressed(lane: int) -> bool:
	return Input.is_action_pressed(LANE_ACTIONS[lane])


# --- Nombres para mostrar ----------------------------------------------------------------

func _first_of(lane: int, types: Array) -> Dictionary:
	for b in _bindings[LANE_ACTIONS[lane]]:
		if types.has(b["type"]):
			return b
	return {}


## Primera tecla del carril (physical_keycode) o KEY_NONE.
func get_key(lane: int) -> int:
	var b := _first_of(lane, ["key"])
	return int(b["code"]) if not b.is_empty() else KEY_NONE


## Primer control de mando del carril, o {}.
func get_pad(lane: int) -> Dictionary:
	return _first_of(lane, ["button", "axis"])


func key_name(lane: int) -> String:
	var b := _first_of(lane, ["key"])
	return binding_name(b) if not b.is_empty() else "-"


func pad_name(lane: int) -> String:
	var b := get_pad(lane)
	return binding_name(b) if not b.is_empty() else "-"


## Etiqueta del carril según el último dispositivo usado.
func lane_label(lane: int) -> String:
	if last_used_pad and has_joypad() and not get_pad(lane).is_empty():
		return pad_name(lane)
	return key_name(lane)


static func physical_key_name(physical: int) -> String:
	var keycode := DisplayServer.keyboard_get_keycode_from_physical(physical as Key)
	var s := OS.get_keycode_string(keycode)
	match s:
		"Space": return "ESPACIO"
		"Escape": return "ESC"
		"Enter": return "ENTER"
		"Shift": return "SHIFT"
		"Ctrl": return "CTRL"
		"Alt": return "ALT"
		"Tab": return "TAB"
		"Backspace": return "RETROCESO"
		"Delete": return "SUPR"
		"Up": return "▲"
		"Down": return "▼"
		"Left": return "◄"
		"Right": return "►"
	return s.to_upper() if s != "" else "?"


static func binding_name(b: Dictionary) -> String:
	match str(b.get("type", "")):
		"key":
			return physical_key_name(int(b.get("code", 0)))
		"button":
			var i := int(b.get("index", 0))
			return BUTTON_NAMES.get(i, "BOTÓN %d" % i)
		"axis":
			var a := int(b.get("axis", 0))
			var s := int(b.get("sign", 1))
			if AXIS_NAMES.has(a):
				return AXIS_NAMES[a][1 if s >= 0 else 0]
			return "EJE %d%s" % [a, "+" if s >= 0 else "-"]
	return "-"


static func is_pad_binding(b: Dictionary) -> bool:
	return str(b.get("type", "")) in ["button", "axis"]


func has_joypad() -> bool:
	return not Input.get_connected_joypads().is_empty()


func joypad_names() -> Array[String]:
	var out: Array[String] = []
	for id in Input.get_connected_joypads():
		out.append(Input.get_joy_name(id))
	return out


func _on_joy_connection_changed(device: int, connected: bool) -> void:
	var joy_name := Input.get_joy_name(device) if connected else ""
	if connected:
		last_used_pad = true
	joypad_changed.emit(device, connected, joy_name)
