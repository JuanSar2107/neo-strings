class_name Judgement
extends RefCounted
## Ventanas de precisión, puntos y colores de cada calificación.

enum Grade { PERFECT, GREAT, GOOD, MISS }

## Ventanas (segundos, ± desde el tiempo exacto de la nota).
const WINDOW_PERFECT := 0.045
const WINDOW_GREAT := 0.090
const WINDOW_GOOD := 0.135

## Puntos base por nota (antes del multiplicador).
const POINTS := {
	Grade.PERFECT: 100,
	Grade.GREAT: 70,
	Grade.GOOD: 40,
	Grade.MISS: 0,
}

## Peso de cada calificación para el porcentaje de precisión.
const ACCURACY_WEIGHT := {
	Grade.PERFECT: 1.0,
	Grade.GREAT: 0.75,
	Grade.GOOD: 0.4,
	Grade.MISS: 0.0,
}

const NAMES := {
	Grade.PERFECT: "PERFECT",
	Grade.GREAT: "GREAT",
	Grade.GOOD: "GOOD",
	Grade.MISS: "MISS",
}

const COLORS := {
	Grade.PERFECT: Color("ffe25c"),
	Grade.GREAT: Color("5cf2ff"),
	Grade.GOOD: Color("7dff7a"),
	Grade.MISS: Color("ff4d6d"),
}


## Devuelve la calificación para un desfase (s). MISS si queda fuera.
static func grade_for_offset(offset: float) -> Grade:
	var a := absf(offset)
	if a <= WINDOW_PERFECT:
		return Grade.PERFECT
	if a <= WINDOW_GREAT:
		return Grade.GREAT
	if a <= WINDOW_GOOD:
		return Grade.GOOD
	return Grade.MISS


## Rango final a partir de la precisión (0..100) y si hubo full combo.
static func rank_for(accuracy: float, full_combo: bool) -> String:
	if accuracy >= 99.0 and full_combo:
		return "SS"
	if accuracy >= 95.0:
		return "S"
	if accuracy >= 88.0:
		return "A"
	if accuracy >= 78.0:
		return "B"
	if accuracy >= 65.0:
		return "C"
	if accuracy >= 50.0:
		return "D"
	return "F"


static func rank_color(rank: String) -> Color:
	match rank:
		"SS", "S":
			return Color("ffe25c")
		"A":
			return Color("7dff7a")
		"B":
			return Color("5cf2ff")
		"C":
			return Color("b07cff")
		"D":
			return Color("ff9a3c")
	return Color("ff4d6d")
