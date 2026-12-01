extends Control
## Créditos con desplazamiento vertical estilo arcade.

const SCROLL_SPEED := 22.0
const LINES := [
	["NEO STRINGS", "title"],
	["", ""],
	["DISEÑO Y PROGRAMACIÓN", "head"],
	["TU NOMBRE AQUÍ", ""],
	["", ""],
	["ARTE PIXEL Y FUENTE", "head"],
	["GENERADOS POR TOOLS/GENERATE_ASSETS.GD", ""],
	["", ""],
	["MÚSICA DE DEMOSTRACIÓN", "head"],
	["33 CANCIONES SINTETIZADAS PROCEDURALMENTE", ""],
	["NEO STRINGS BAND - VHS RIDERS - THE PIXEL PILOTS", ""],
	["SYNTH SYNDICATE - CHROMATIC KIDS - LUNAR ARCADE", ""],
	["(BANDAS FICTICIAS)", ""],
	["", ""],
	["MOTOR", "head"],
	["GODOT ENGINE 4", ""],
	["", ""],
	["INSPIRADO EN LOS JUEGOS DE RITMO", "head"],
	["DE LOS AÑOS 90 Y 2000", ""],
	["", ""],
	["", ""],
	["¡GRACIAS POR JUGAR!", "title"],
]

@onready var scroller: VBoxContainer = %Scroller

var _start_y := 0.0


func _ready() -> void:
	GameManager.play_menu_music()
	for entry in LINES:
		var l := Label.new()
		l.text = entry[0]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(640, 0)
		match entry[1]:
			"title":
				l.add_theme_font_size_override("font_size", 18)
				l.add_theme_color_override("font_color", Color("ffd23f"))
			"head":
				l.add_theme_color_override("font_color", Color("5cf2ff"))
		scroller.add_child(l)
	_start_y = 360.0
	scroller.position.y = _start_y


func _process(delta: float) -> void:
	scroller.position.y -= SCROLL_SPEED * delta
	if scroller.position.y < -scroller.size.y:
		scroller.position.y = _start_y


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept") \
			or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		Sfx.play("back")
		GameManager.change_scene(GameManager.SCENE_MAIN_MENU)
