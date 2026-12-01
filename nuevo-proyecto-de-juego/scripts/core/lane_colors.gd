class_name LaneColors
extends RefCounted
## Colores de los cinco carriles (orden: Amarillo, Rojo, Azul, Verde, Naranja).

const LANE_COUNT := 5

const BASE: Array[Color] = [
	Color("ffd23f"),  # Amarillo
	Color("ff3b5c"),  # Rojo
	Color("3b8bff"),  # Azul
	Color("3bdc5a"),  # Verde
	Color("ff8a1f"),  # Naranja
]

const NAMES: Array[String] = ["AMARILLO", "ROJO", "AZUL", "VERDE", "NARANJA"]


static func get_color(lane: int) -> Color:
	return BASE[clampi(lane, 0, LANE_COUNT - 1)]


static func light(lane: int) -> Color:
	return get_color(lane).lightened(0.45)


static func dark(lane: int) -> Color:
	return get_color(lane).darkened(0.55)
