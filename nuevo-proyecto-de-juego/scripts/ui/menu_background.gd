extends StageBackground
## Fondo de escenario para menús: se anima con el pulso de la música de menú
## (o de la vista previa en la selección de canciones).

## Si se asigna, se usa esta función para obtener el pulso actual.
var beat_source: Callable

var _last_beat := -1


func _process(delta: float) -> void:
	var b: float = beat_source.call() if beat_source.is_valid() else GameManager.menu_beat()
	var idx := floori(b)
	if idx != _last_beat:
		_last_beat = idx
		on_beat(idx)
	update_view(b, delta)
