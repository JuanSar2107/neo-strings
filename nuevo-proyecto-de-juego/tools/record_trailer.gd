extends SceneTree
## Graba un tráiler del juego con el modo Movie Maker de Godot.
##
## Uso (desde la carpeta del proyecto):
##   Godot.exe --path . --write-movie <carpeta>/frame.png --fixed-fps 30 --script res://tools/record_trailer.gd
## Genera una secuencia PNG + un WAV con el audio. Recorre: menú principal →
## selección de canción → partida (un autoplayer acierta todas las notas).

func _initialize() -> void:
	var driver := Node.new()
	driver.set_script(load("res://tools/record_trailer_driver.gd"))
	root.add_child.call_deferred(driver)
