class_name ArcadeMenu
extends VBoxContainer
## Lista de opciones navegable con teclado (flechas + Enter) y ratón.
## Marca la opción activa con "►" y reproduce sonidos de interfaz.

signal item_chosen(id: String)

@export var font_size := 9
@export var item_width := 120
@export var centered := true

var _buttons: Array[Button] = []
var _ids: Array[String] = []
var _labels: Array[String] = []
var _silent_focus := true


func add_item(id: String, text: String) -> Button:
	var b := Button.new()
	b.text = "  " + text
	b.custom_minimum_size = Vector2(item_width, 0)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", font_size)
	b.focus_entered.connect(_on_focus.bind(_buttons.size()))
	b.focus_exited.connect(_on_unfocus.bind(_buttons.size()))
	b.mouse_entered.connect(b.grab_focus)
	b.pressed.connect(_on_pressed.bind(id))
	add_child(b)
	_buttons.append(b)
	_ids.append(id)
	_labels.append(text)
	return b


func clear_items() -> void:
	for b in _buttons:
		b.queue_free()
	_buttons.clear()
	_ids.clear()
	_labels.clear()


func set_item_text(id: String, text: String) -> void:
	var i := _ids.find(id)
	if i == -1:
		return
	_labels[i] = text
	_buttons[i].text = ("► " if _buttons[i].has_focus() else "  ") + text


## Da el foco al primer elemento (o al indicado) sin sonido.
func focus_item(index := 0) -> void:
	if _buttons.is_empty():
		return
	_silent_focus = true
	_buttons[clampi(index, 0, _buttons.size() - 1)].grab_focus()
	_silent_focus = false


func focused_index() -> int:
	for i in _buttons.size():
		if _buttons[i].has_focus():
			return i
	return -1


func _on_focus(i: int) -> void:
	if i >= _buttons.size():
		return
	_buttons[i].text = "► " + _labels[i]
	if not _silent_focus:
		Sfx.play("move")


func _on_unfocus(i: int) -> void:
	if i >= _buttons.size():
		return
	_buttons[i].text = "  " + _labels[i]


func _on_pressed(id: String) -> void:
	if GameManager.is_transitioning():
		return
	Sfx.play("select")
	item_chosen.emit(id)
