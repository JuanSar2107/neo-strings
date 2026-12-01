extends SceneTree
## Prueba automática de humo: recorre todas las pantallas, juega una canción
## completa con un "autoplayer" que envía eventos de teclado reales y guarda
## capturas en user://autotest/.
##
## Uso:  Godot.exe --path . --script res://tools/autotest.gd [-- song_id difficulty]

func _initialize() -> void:
	var driver := Node.new()
	driver.set_script(load("res://tools/autotest_driver.gd"))
	root.add_child.call_deferred(driver)
