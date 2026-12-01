extends Control
## Menú principal con logo animado al ritmo de la música de menú.

@onready var logo: TextureRect = %Logo
@onready var menu: ArcadeMenu = %Menu
@onready var panel: PanelContainer = %MenuPanel
@onready var hint: Label = %Hint

var _logo_base_y := 0.0


func _ready() -> void:
	GameManager.play_menu_music()
	menu.add_item("play", "JUGAR")
	menu.add_item("select", "ELEGIR CANCIÓN")
	menu.add_item("settings", "CONFIGURACIÓN")
	menu.add_item("controls", "CONTROLES")
	menu.add_item("credits", "CRÉDITOS")
	if not OS.has_feature("web"):  # en el navegador no se puede "salir"
		menu.add_item("quit", "SALIR")
	menu.item_chosen.connect(_on_item)
	menu.focus_item(0)
	# Animación de entrada.
	_logo_base_y = logo.position.y
	logo.position.y = -80
	panel.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(logo, "position:y", _logo_base_y, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.tween_property(panel, "modulate:a", 1.0, 0.25)


func _process(_delta: float) -> void:
	# El logo "late" con la música.
	var phase := fposmod(GameManager.menu_beat(), 1.0)
	var s := 1.0 + 0.04 * pow(1.0 - phase, 3.0)
	logo.scale = Vector2(s, s)
	hint.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.004)


func _on_item(id: String) -> void:
	match id:
		"play":
			# Partida rápida: última canción elegida o la primera disponible.
			var song := GameManager.current_song
			if song == null and not SongManager.songs.is_empty():
				song = SongManager.songs[0]
			if song == null:
				GameManager.change_scene(GameManager.SCENE_SONG_SELECT)
				return
			var diff := GameManager.current_difficulty
			if not song.difficulties.has(diff):
				diff = song.sorted_difficulties()[0]
			GameManager.stop_menu_music()
			Sfx.play("start")
			GameManager.start_song(song, diff)
		"select":
			GameManager.change_scene(GameManager.SCENE_SONG_SELECT)
		"settings":
			GameManager.change_scene(GameManager.SCENE_SETTINGS)
		"controls":
			GameManager.change_scene(GameManager.SCENE_CONTROLS)
		"credits":
			GameManager.change_scene(GameManager.SCENE_CREDITS)
		"quit":
			GameManager.quit_game()
