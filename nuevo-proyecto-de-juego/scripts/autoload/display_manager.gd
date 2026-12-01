extends Node
## Adapta la imagen al monitor de cada PC.
##
## El juego se dibuja siempre a 640x360 (pixel art) y se escala a la ventana:
##   - En ventana: elige el tamaño más grande que cabe en el monitor y que sea
##     múltiplo exacto de 640x360 (1280x720, 1920x1080, 2560x1440...), y la
##     centra. También se puede fijar un tamaño desde Configuración.
##   - En pantalla completa: usa toda la resolución del monitor.
##
## Modos de escalado:
##   "integer"  PÍXEL PERFECTO: solo múltiplos enteros. Píxeles nítidos, pero
##              puede dejar bandas negras en monitores con otra proporción.
##   "fit"      AJUSTAR: escala fraccionaria para llenar la pantalla
##              (mantiene la proporción 16:9).
##   "auto"     usa PÍXEL PERFECTO si llena al menos el 90 % de la pantalla
##              y AJUSTAR si no (p. ej. 1600x900 o 1280x1024).
## Ejemplos en pantalla completa con "auto":
##   1920x1080 → ×3 exacto · 2560x1440 → ×4 · 3840x2160 → ×6
##   1366x768 → ×2 (casi llena) · 1600x900 → ×2.5 · 1280x1024 → ×2 con bandas arriba/abajo

signal display_changed

const BASE := Vector2i(640, 360)
## Fracción mínima de pantalla que debe llenar el escalado entero en modo auto.
const AUTO_MIN_FILL := 0.9
## Margen vertical reservado para la barra de título de la ventana.
const TITLE_BAR := 40

const SCALE_MODES: Array[String] = ["auto", "integer", "fit"]
const SCALE_MODE_NAMES := {
	"auto": "AUTO",
	"integer": "PÍXEL PERFECTO",
	"fit": "AJUSTAR A PANTALLA",
}

var _applied_key := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SettingsManager.settings_changed.connect(_on_settings_changed)
	get_tree().root.size_changed.connect(_update_stretch)
	_apply(true)


func _on_settings_changed() -> void:
	_apply(false)


## true si la ventana está incrustada en el editor (no se puede redimensionar).
func _embedded() -> bool:
	return Engine.has_method("is_embedded_in_editor") and Engine.call("is_embedded_in_editor")


func _apply(force: bool) -> void:
	var s := SettingsManager
	var key := "%s|%d|%s" % [s.fullscreen, s.window_scale, s.scale_mode]
	if key == _applied_key and not force:
		return
	var mode_changed := not _applied_key.begins_with(str(s.fullscreen)) or force
	_applied_key = key
	# En el navegador el tamaño lo decide la página; solo se ajusta el escalado.
	if _embedded() or DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		if OS.has_feature("web"):
			var target := DisplayServer.WINDOW_MODE_FULLSCREEN if s.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
			if DisplayServer.window_get_mode() != target:
				DisplayServer.window_set_mode(target)
		_update_stretch()
		return
	if s.fullscreen:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			# Al salir de pantalla completa el sistema necesita un frame.
			await get_tree().process_frame
		_resize_window(mode_changed)
	_update_stretch()
	display_changed.emit()


func _resize_window(_center: bool) -> void:
	var size := BASE * effective_window_scale()
	DisplayServer.window_set_size(size)
	var usable := DisplayServer.screen_get_usable_rect(_screen())
	var pos := usable.position + (usable.size - size) / 2
	pos.y = maxi(pos.y, usable.position.y + TITLE_BAR / 2)
	DisplayServer.window_set_position(pos)


func _screen() -> int:
	return DisplayServer.window_get_current_screen()


# --- Escalado ----------------------------------------------------------------------

## Elige entre escalado entero y fraccionario según el modo y el tamaño actual.
func _update_stretch() -> void:
	var root := get_tree().root
	var integer := uses_integer_scale(Vector2(root.size))
	var target := Window.CONTENT_SCALE_STRETCH_INTEGER if integer else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if root.content_scale_stretch != target:
		root.content_scale_stretch = target


func uses_integer_scale(area: Vector2) -> bool:
	match SettingsManager.scale_mode:
		"integer":
			return true
		"fit":
			return false
	return integer_fill(area) >= AUTO_MIN_FILL


## Escala máxima que cabe en `area` manteniendo la proporción (puede ser decimal).
static func fit_scale(area: Vector2) -> float:
	return minf(area.x / BASE.x, area.y / BASE.y)


## Qué fracción del espacio disponible ocupa el mejor escalado entero.
static func integer_fill(area: Vector2) -> float:
	var f := fit_scale(area)
	if f < 1.0:
		return 0.0
	return floorf(f) / f


## Escala con la que se ve el juego ahora mismo.
func current_scale() -> float:
	var area := Vector2(get_tree().root.size)
	var f := fit_scale(area)
	return maxf(floorf(f), 1.0) if uses_integer_scale(area) else f


# --- Tamaños de ventana ------------------------------------------------------------

## Mayor múltiplo de 640x360 que cabe en el área útil del monitor.
func max_window_scale() -> int:
	var usable := DisplayServer.screen_get_usable_rect(_screen()).size
	var s := floori(minf(float(usable.x) / BASE.x, float(usable.y - TITLE_BAR) / BASE.y))
	return maxi(s, 1)


## Escala de ventana que se usará (0 en ajustes = automática).
func effective_window_scale() -> int:
	var wanted: int = SettingsManager.window_scale
	var max_s := max_window_scale()
	return max_s if wanted <= 0 else mini(wanted, max_s)


func monitor_size() -> Vector2i:
	return DisplayServer.screen_get_size(_screen())


## Texto para la pantalla de configuración, p. ej. "MONITOR 1920x1080 - ESCALA ×3".
func describe() -> String:
	var m := monitor_size()
	var sc := current_scale()
	var sc_text := ("×%d" % int(sc)) if is_equal_approx(sc, roundf(sc)) else ("×%.2f" % sc)
	var win := get_tree().root.size
	return "MONITOR %dx%d  -  VENTANA %dx%d  -  ESCALA %s" % [m.x, m.y, win.x, win.y, sc_text]


static func scale_mode_name(mode: String) -> String:
	return SCALE_MODE_NAMES.get(mode, mode.to_upper())
