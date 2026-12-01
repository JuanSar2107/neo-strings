class_name PauseMenu
extends CanvasLayer
## Menú de pausa. Funciona con el árbol pausado (process_mode ALWAYS).

signal resume_requested
signal restart_requested
signal quit_requested

@onready var menu: ArcadeMenu = %Menu


func _ready() -> void:
	visible = false
	menu.add_item("resume", "CONTINUAR")
	menu.add_item("restart", "REINICIAR")
	menu.add_item("quit", "SALIR")
	menu.item_chosen.connect(_on_item)


func open() -> void:
	visible = true
	menu.focus_item(0)
	Sfx.play("back")


func close() -> void:
	visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_item("resume")


func _on_item(id: String) -> void:
	match id:
		"resume":
			close()
			resume_requested.emit()
		"restart":
			restart_requested.emit()
		"quit":
			quit_requested.emit()
