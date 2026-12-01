extends SceneTree
## Generador procedural de assets de Neo Strings.
##
## Crea sprites pixel art, la fuente bitmap, efectos de sonido y tres
## canciones de demostración (música sintetizada + charts derivados de las
## mismas notas, de modo que el chart coincide exactamente con el audio).
##
## Uso (desde la carpeta del proyecto):
##   Godot_console.exe --headless --path . --script res://tools/generate_assets.gd
##   ... -- --only=gfx     (solo gráficos y fuente)
##   ... -- --only=sfx     (solo efectos)
##   ... -- --only=songs   (solo canciones)

const SR := 22050  # Frecuencia de muestreo del audio generado.

const LANE_COLORS: Array[Color] = [
	Color("ffd23f"), Color("ff3b5c"), Color("3b8bff"), Color("3bdc5a"), Color("ff8a1f"),
]
const OUTLINE := Color("0a0614")

var rng := RandomNumberGenerator.new()


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for d in ["res://assets/sprites", "res://assets/backgrounds", "res://assets/effects",
			"res://assets/fonts", "res://assets/audio/sfx", "res://assets/ui", "res://songs"]:
		DirAccess.make_dir_recursive_absolute(d)
	if only == "" or only == "gfx":
		_gen_font()
		_gen_logo()
		_gen_sprites()
		_gen_background()
	if only == "" or only == "gfx" or only == "icon":
		_gen_icon()
	if only == "" or only == "sfx":
		_gen_sfx()
	if only == "" or only == "songs":
		_gen_songs()
	print("Assets generados en %d ms" % (Time.get_ticks_msec() - t0))
	quit()


# =============================================================================
# FUENTE BITMAP (5x7 + 2 filas para acentos)
# =============================================================================

func _glyphs() -> Dictionary:
	var g := {
		"A": [".###.", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
		"B": ["####.", "#...#", "#...#", "####.", "#...#", "#...#", "####."],
		"C": [".###.", "#...#", "#....", "#....", "#....", "#...#", ".###."],
		"D": ["####.", "#...#", "#...#", "#...#", "#...#", "#...#", "####."],
		"E": ["#####", "#....", "#....", "####.", "#....", "#....", "#####"],
		"F": ["#####", "#....", "#....", "####.", "#....", "#....", "#...."],
		"G": [".###.", "#...#", "#....", "#.###", "#...#", "#...#", ".####"],
		"H": ["#...#", "#...#", "#...#", "#####", "#...#", "#...#", "#...#"],
		"I": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "###"],
		"J": ["..###", "...#.", "...#.", "...#.", "#..#.", "#..#.", ".##.."],
		"K": ["#...#", "#..#.", "#.#..", "##...", "#.#..", "#..#.", "#...#"],
		"L": ["#....", "#....", "#....", "#....", "#....", "#....", "#####"],
		"M": ["#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#"],
		"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#", "#...#", "#...#"],
		"O": [".###.", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
		"P": ["####.", "#...#", "#...#", "####.", "#....", "#....", "#...."],
		"Q": [".###.", "#...#", "#...#", "#...#", "#.#.#", "#..#.", ".##.#"],
		"R": ["####.", "#...#", "#...#", "####.", "#.#..", "#..#.", "#...#"],
		"S": [".####", "#....", "#....", ".###.", "....#", "....#", "####."],
		"T": ["#####", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
		"U": ["#...#", "#...#", "#...#", "#...#", "#...#", "#...#", ".###."],
		"V": ["#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", "..#.."],
		"W": ["#...#", "#...#", "#...#", "#.#.#", "#.#.#", "#.#.#", ".#.#."],
		"X": ["#...#", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "#...#"],
		"Y": ["#...#", "#...#", ".#.#.", "..#..", "..#..", "..#..", "..#.."],
		"Z": ["#####", "....#", "...#.", "..#..", ".#...", "#....", "#####"],
		"0": [".###.", "#...#", "#..##", "#.#.#", "##..#", "#...#", ".###."],
		"1": ["..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###."],
		"2": [".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####"],
		"3": ["####.", "....#", "....#", ".###.", "....#", "....#", "####."],
		"4": ["...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#."],
		"5": ["#####", "#....", "####.", "....#", "....#", "#...#", ".###."],
		"6": [".###.", "#....", "#....", "####.", "#...#", "#...#", ".###."],
		"7": ["#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..."],
		"8": [".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###."],
		"9": [".###.", "#...#", "#...#", ".####", "....#", "....#", ".###."],
		"!": ["#", "#", "#", "#", "#", ".", "#"],
		"?": [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."],
		"¡": ["#", ".", "#", "#", "#", "#", "#"],
		"¿": ["..#..", ".....", "..#..", ".#...", "#....", "#...#", ".###."],
		".": [".", ".", ".", ".", ".", ".", "#"],
		",": ["..", "..", "..", "..", "..", ".#", "#."],
		":": [".", "#", ".", ".", ".", "#", "."],
		";": ["..", ".#", "..", "..", "..", ".#", "#."],
		"-": ["....", "....", "....", "####", "....", "....", "...."],
		"+": [".....", "..#..", "..#..", "#####", "..#..", "..#..", "....."],
		"=": ["....", "....", "####", "....", "####", "....", "...."],
		"/": ["....#", "....#", "...#.", "..#..", ".#...", "#....", "#...."],
		"%": ["##..#", "##..#", "...#.", "..#..", ".#...", "#..##", "#..##"],
		"'": ["#", "#", ".", ".", ".", ".", "."],
		"\"": ["#.#", "#.#", "...", "...", "...", "...", "..."],
		"(": [".#", "#.", "#.", "#.", "#.", "#.", ".#"],
		")": ["#.", ".#", ".#", ".#", ".#", ".#", "#."],
		"[": ["##", "#.", "#.", "#.", "#.", "#.", "##"],
		"]": ["##", ".#", ".#", ".#", ".#", ".#", "##"],
		"<": ["...#", "..#.", ".#..", "#...", ".#..", "..#.", "...#"],
		">": ["#...", ".#..", "..#.", "...#", "..#.", ".#..", "#..."],
		"_": [".....", ".....", ".....", ".....", ".....", ".....", "#####"],
		"*": [".....", "#.#.#", ".###.", "#####", ".###.", "#.#.#", "....."],
		"#": [".#.#.", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".#.#."],
		"&": [".##..", "#..#.", "#.#..", ".#...", "#.#.#", "#..#.", ".##.#"],
		"@": [".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###."],
		"|": ["#", "#", "#", "#", "#", "#", "#"],
		"×": [".....", "#...#", ".#.#.", "..#..", ".#.#.", "#...#", "....."],
		"★": ["..#..", ".###.", "#####", ".###.", ".#.#.", "#...#", "....."],
		"♪": ["..##.", "..#.#", "..#..", "..#..", ".##..", "###..", ".#..."],
		"►": ["#...", "##..", "###.", "####", "###.", "##..", "#..."],
		"◄": ["...#", "..##", ".###", "####", ".###", "..##", "...#"],
		"▲": [".....", ".....", "..#..", ".###.", "#####", ".....", "....."],
		"▼": [".....", ".....", "#####", ".###.", "..#..", ".....", "....."],
	}
	# Letras acentuadas: base + dos filas superiores.
	var acute := ["...#.", "..#.."]
	g["Á"] = acute + g["A"]
	g["É"] = acute + g["E"]
	g["Í"] = [".#.", "#.."] + g["I"]
	g["Ó"] = acute + g["O"]
	g["Ú"] = acute + g["U"]
	g["Ñ"] = [".##.#", "#..#."] + g["N"]
	g["Ü"] = [".....", ".#.#."] + g["U"]
	return g


func _gen_font() -> void:
	var glyphs := _glyphs()
	var img := Image.create_empty(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var lines: Array[String] = []
	var chars: Array[String] = []
	var i := 0
	for ch in glyphs.keys():
		var rows: Array = glyphs[ch]
		if rows.size() == 7:
			rows = [".", "."] + rows
		var w: int = 0
		for r in rows:
			w = maxi(w, str(r).length())
		var cx := (i % 16) * 8
		var cy := (i / 16) * 10
		for y in rows.size():
			var row: String = rows[y]
			for x in row.length():
				if row[x] == "#":
					img.set_pixel(cx + x, cy + y, Color.WHITE)
		var adv := w + 1
		var entry := "x=%d y=%d width=%d height=9 xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % [cx, cy, w, adv]
		chars.append("char id=%d %s" % [ch.unicode_at(0), entry])
		var lower: String = ch.to_lower()
		if lower != ch:
			chars.append("char id=%d %s" % [lower.unicode_at(0), entry])
		i += 1
	chars.append("char id=32 x=0 y=0 width=0 height=0 xoffset=0 yoffset=0 xadvance=4 page=0 chnl=15")
	img.save_png("res://assets/fonts/pixel_font.png")
	lines.append('info face="NeoPixel" size=9 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1 outline=0')
	lines.append("common lineHeight=11 base=9 scaleW=128 scaleH=128 pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4")
	lines.append('page id=0 file="pixel_font.png"')
	lines.append("chars count=%d" % chars.size())
	lines.append_array(chars)
	var f := FileAccess.open("res://assets/fonts/pixel_font.fnt", FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("  fuente: %d glifos" % chars.size())


# =============================================================================
# LOGO
# =============================================================================

func _gen_logo() -> void:
	var text := "NEO STRINGS"
	var glyphs := _glyphs()
	var scale := 5
	var pad := 8
	# Máscara del texto a escala 1.
	var cols: Array = []  # lista de columnas booleanas (7 filas)
	for ch in text:
		if ch == " ":
			for k in 3:
				cols.append([false, false, false, false, false, false, false])
			continue
		var rows: Array = glyphs[ch]
		var w: int = str(rows[0]).length()
		for x in w:
			var col: Array = []
			for y in 7:
				col.append(str(rows[y])[x] == "#")
			cols.append(col)
		cols.append([false, false, false, false, false, false, false])
	var tw: int = cols.size() * scale
	var th: int = 7 * scale
	var w := tw + pad * 2
	var h := th + pad * 2 + 10
	var mask := {}
	for x in cols.size():
		for y in 7:
			if cols[x][y]:
				for sx in scale:
					for sy in scale:
						mask[Vector2i(pad + x * scale + sx, pad + y * scale + sy)] = true
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Cuerdas de colores detrás del texto.
	for lane in 5:
		var y := pad + 3 + lane * 6
		for x in range(0, w):
			if (x + lane * 3) % 9 < 7:
				img.set_pixel(x, y, Color(LANE_COLORS[lane], 0.55))
	# Sombra (desplazada) y contorno (dilatación de 2 px).
	for p in mask:
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var q: Vector2i = p + Vector2i(dx + 3, dy + 4)
				if q.x < w and q.y < h:
					img.set_pixelv(q, Color(0, 0, 0, 0.75))
	for p in mask:
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				img.set_pixelv(p + Vector2i(dx, dy), Color("1a0b33"))
	# Relleno con degradado por bandas y brillo superior.
	var bands := [Color("fff3a0"), Color("ffd23f"), Color("ffb02e"), Color("ff8a1f"), Color("ff5a3c"), Color("ff3b5c"), Color("d42a6e")]
	for p in mask:
		var t := float(p.y - pad) / float(th)
		var c: Color = bands[clampi(int(t * bands.size()), 0, bands.size() - 1)]
		if not mask.has(p + Vector2i(0, -1)):
			c = Color.WHITE
		img.set_pixelv(p, c)
	img.save_png("res://assets/sprites/logo.png")


# =============================================================================
# ICONO (ejecutable, instalador y página web)
# =============================================================================

## Icono pixel art de 32x32: cinco carriles con gemas en escalera y los
## botones de golpeo abajo. Se guarda como PNG (256 px) y como .ico de Windows.
func _gen_icon() -> void:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var bg := Color("120832")
	var border := Color("ff3bd4")
	for y in 32:
		for x in 32:
			# Esquinas recortadas (cuadrado redondeado en pixel art).
			var cx := mini(x, 31 - x)
			var cy := mini(y, 31 - y)
			if cx + cy < 3:
				continue
			var edge := cx == 0 or cy == 0 or cx + cy == 3
			img.set_pixel(x, y, border if edge else bg)
	for lane in 5:
		var x0 := 5 + lane * 5
		var c := LANE_COLORS[lane]
		# Carril tenue.
		for y in range(3, 24):
			for x in range(x0, x0 + 3):
				img.set_pixel(x, y, bg.lerp(c, 0.18))
		# Gema (en escalera, como una melodía subiendo).
		var gy := 18 - lane * 3
		for x in range(x0 - 1, x0 + 4):
			img.set_pixel(x, gy, c)
			img.set_pixel(x, gy + 1, c.darkened(0.35))
		img.set_pixel(x0 + 1, gy, Color.WHITE)
		# Botón de golpeo (aro).
		for x in range(x0 - 1, x0 + 4):
			img.set_pixel(x, 25, c)
			img.set_pixel(x, 28, c.darkened(0.3))
		img.set_pixel(x0 - 1, 26, c)
		img.set_pixel(x0 - 1, 27, c)
		img.set_pixel(x0 + 3, 26, c)
		img.set_pixel(x0 + 3, 27, c)
	# Línea de golpeo.
	for x in range(3, 29):
		if img.get_pixel(x, 24).a > 0:
			img.set_pixel(x, 24, Color(1, 1, 1, 0.55))
	var big := img.duplicate() as Image
	big.resize(256, 256, Image.INTERPOLATE_NEAREST)
	big.save_png("res://assets/sprites/icon_256.png")
	# .ico con varias resoluciones (PNG dentro del ICO, válido desde Windows Vista).
	var pngs: Array[PackedByteArray] = []
	var sizes := [16, 32, 48, 64, 128, 256]
	for s in sizes:
		var im := img.duplicate() as Image
		im.resize(s, s, Image.INTERPOLATE_NEAREST)
		pngs.append(im.save_png_to_buffer())
	var ico := PackedByteArray()
	ico.resize(6 + 16 * sizes.size())
	ico.encode_u16(0, 0)
	ico.encode_u16(2, 1)  # tipo: icono
	ico.encode_u16(4, sizes.size())
	var offset := ico.size()
	for i in sizes.size():
		var e := 6 + i * 16
		ico.encode_u8(e, sizes[i] % 256)      # 256 se escribe como 0
		ico.encode_u8(e + 1, sizes[i] % 256)
		ico.encode_u8(e + 2, 0)
		ico.encode_u8(e + 3, 0)
		ico.encode_u16(e + 4, 1)              # planos
		ico.encode_u16(e + 6, 32)             # bits por píxel
		ico.encode_u32(e + 8, pngs[i].size())
		ico.encode_u32(e + 12, offset)
		offset += pngs[i].size()
	for p in pngs:
		ico.append_array(p)
	var f := FileAccess.open("res://assets/sprites/icon.ico", FileAccess.WRITE)
	f.store_buffer(ico)
	f.close()
	print("  icono listo")


# =============================================================================
# SPRITES
# =============================================================================

func _gen_sprites() -> void:
	# --- Notas (gemas) 28x16, 5 colores en una tira horizontal ---
	var nw := 28
	var nh := 16
	var notes := Image.create_empty(nw * 5, nh, false, Image.FORMAT_RGBA8)
	notes.fill(Color(0, 0, 0, 0))
	for lane in 5:
		_draw_gem(notes, lane * nw, 0, nw, nh, LANE_COLORS[lane])
	notes.save_png("res://assets/sprites/notes.png")

	# --- Botones de golpeo 32x20: fila 0 = reposo, fila 1 = presionado ---
	var fw := 32
	var fh := 20
	var frets := Image.create_empty(fw * 5, fh * 2, false, Image.FORMAT_RGBA8)
	frets.fill(Color(0, 0, 0, 0))
	for lane in 5:
		_draw_fret(frets, lane * fw, 0, fw, fh, LANE_COLORS[lane], false)
		_draw_fret(frets, lane * fw, fh, fw, fh, LANE_COLORS[lane], true)
	frets.save_png("res://assets/sprites/frets.png")

	# --- Resplandor radial cuantizado (aditivo) ---
	var glow := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in 32:
		for x in 32:
			var d := Vector2(x - 15.5, y - 15.5).length() / 16.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = snappedf(a * a, 0.2)
			glow.set_pixel(x, y, Color(1, 1, 1, a))
	glow.save_png("res://assets/effects/glow.png")

	# --- Haz vertical para destellos de carril ---
	var beam := Image.create_empty(24, 96, false, Image.FORMAT_RGBA8)
	for y in 96:
		for x in 24:
			var vy := float(y) / 95.0
			var hx := 1.0 - absf(x - 11.5) / 12.0
			var a := snappedf(vy * vy * hx, 0.125)
			beam.set_pixel(x, y, Color(1, 1, 1, a))
	beam.save_png("res://assets/effects/beam.png")

	# --- Chispa para partículas (cruz 3x3 + centro) ---
	var spark := Image.create_empty(5, 5, false, Image.FORMAT_RGBA8)
	spark.fill(Color(0, 0, 0, 0))
	for p in [Vector2i(2, 0), Vector2i(2, 1), Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
			Vector2i(3, 2), Vector2i(4, 2), Vector2i(2, 3), Vector2i(2, 4)]:
		spark.set_pixelv(p, Color.WHITE)
	spark.set_pixel(2, 2, Color.WHITE)
	spark.save_png("res://assets/effects/spark.png")

	var pixel := Image.create_empty(2, 2, false, Image.FORMAT_RGBA8)
	pixel.fill(Color.WHITE)
	pixel.save_png("res://assets/effects/pixel.png")

	# --- Foco de escenario (cono) ---
	var spot := Image.create_empty(64, 200, false, Image.FORMAT_RGBA8)
	for y in 200:
		var half := 2.0 + 30.0 * float(y) / 199.0
		for x in 64:
			var dx := absf(x - 31.5)
			var a := 0.0
			if dx <= half:
				a = (1.0 - dx / half) * (1.0 - float(y) / 230.0)
				a = snappedf(a * 0.9, 0.15)
			spot.set_pixel(x, y, Color(1, 1, 1, a))
	spot.save_png("res://assets/effects/spotlight.png")
	print("  sprites listos")


func _draw_gem(img: Image, ox: int, oy: int, w: int, h: int, c: Color) -> void:
	var cx := (w - 1) / 2.0
	var cy := (h - 1) / 2.0 - 0.5
	var rx := w / 2.0
	var ry := (h - 2) / 2.0
	var inside := func(x: int, y: int) -> bool:
		var nx := (x - cx) / rx
		var ny := (y - cy) / ry
		return nx * nx + ny * ny <= 1.0
	# Base oscura inferior (grosor de la gema).
	for y in h:
		for x in w:
			if inside.call(x, y - 2) and not inside.call(x, y):
				img.set_pixel(ox + x, oy + y, c.darkened(0.6))
	for y in h:
		for x in w:
			if not inside.call(x, y):
				continue
			var col := c
			if y < cy - 2:
				col = c.lightened(0.25)
			elif y > cy + 2:
				col = c.darkened(0.2)
			var edge: bool = not inside.call(x - 1, y) or not inside.call(x + 1, y) \
					or not inside.call(x, y - 1) or not inside.call(x, y + 1)
			if edge:
				col = OUTLINE
			img.set_pixel(ox + x, oy + y, col)
	# Tapa central blanca.
	var irx := rx * 0.45
	var iry := ry * 0.42
	for y in h:
		for x in w:
			var nx := (x - cx) / irx
			var ny := (y - cy) / iry
			var d := nx * nx + ny * ny
			if d <= 1.0:
				img.set_pixel(ox + x, oy + y, Color.WHITE if d > 0.45 else c.lightened(0.6))
	# Brillos.
	img.set_pixel(ox + int(cx) - 7, oy + int(cy) - 3, Color.WHITE)
	img.set_pixel(ox + int(cx) - 6, oy + int(cy) - 3, Color.WHITE)
	img.set_pixel(ox + int(cx) - 8, oy + int(cy) - 2, c.lightened(0.7))


func _draw_fret(img: Image, ox: int, oy: int, w: int, h: int, c: Color, pressed: bool) -> void:
	var cx := (w - 1) / 2.0
	var cy := (h - 1) / 2.0 - 1.0
	var rx := w / 2.0 - 0.5
	var ry := (h - 4) / 2.0
	for y in h:
		for x in w:
			var nx := (x - cx) / rx
			var ny := (y - cy) / ry
			var d := nx * nx + ny * ny
			# Base 3D debajo.
			var nyb := (y - cy - 3) / ry
			var db := nx * nx + nyb * nyb
			var col := Color(0, 0, 0, 0)
			if db <= 1.0 and d > 1.0:
				col = c.darkened(0.7)
			if d <= 1.0:
				if d > 0.78:
					col = OUTLINE
				elif d > 0.45:
					col = c if not pressed else c.lightened(0.35)
					if y < cy - 1:
						col = col.lightened(0.25)
				else:
					col = Color("140a24") if not pressed else c.lightened(0.7)
					if pressed and d < 0.15:
						col = Color.WHITE
			if col.a > 0:
				img.set_pixel(ox + x, oy + y, col)


# =============================================================================
# FONDO
# =============================================================================

func _gen_background() -> void:
	var W := 640
	var H := 360
	var horizon := 232
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	var bayer := [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
	var sky := [Color("05030f"), Color("0a0520"), Color("120832"), Color("1d0b45"), Color("2c0e57"), Color("401266")]
	var floor_cols := [Color("1a0838"), Color("12062a"), Color("0b041c"), Color("070312")]
	rng.seed = 1337
	for y in H:
		for x in W:
			var b: float = bayer[y % 4][x % 4] / 16.0
			var c: Color
			if y < horizon:
				var t := float(y) / horizon
				var v := t * (sky.size() - 1)
				c = sky[clampi(int(v + b - 0.5 + 0.5), 0, sky.size() - 1)]
			else:
				var t := float(y - horizon) / (H - horizon)
				var v := t * (floor_cols.size() - 1)
				c = floor_cols[clampi(int(v + b - 0.5 + 0.5), 0, floor_cols.size() - 1)]
			img.set_pixel(x, y, c)
	# Estrellas.
	for i in 220:
		var x := rng.randi_range(0, W - 1)
		var y := rng.randi_range(0, horizon - 70)
		var c: Color = [Color("ffffff"), Color("b9a8ff"), Color("ff9ad5"), Color("8ff3ff")][rng.randi() % 4]
		c.a = rng.randf_range(0.35, 1.0)
		img.set_pixel(x, y, c)
		if rng.randf() < 0.06:
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				_blend(img, x + d.x, y + d.y, Color(c, 0.4))
	# Sol synthwave a rayas.
	var sun_c := Vector2(320, horizon)
	var sun_r := 92.0
	for y in range(int(horizon - sun_r), horizon):
		var dy := horizon - y
		var stripe := dy < 40 and (dy % 7) < 2 + (40 - dy) / 14
		if stripe:
			continue
		for x in range(int(sun_c.x - sun_r), int(sun_c.x + sun_r)):
			if Vector2(x, y).distance_to(sun_c) <= sun_r:
				var t := float(horizon - y) / sun_r
				var c := Color("ff3b8d").lerp(Color("ffd23f"), t)
				img.set_pixel(x, y, c.darkened(0.15))
	# Ciudad en silueta.
	var x0 := 0
	while x0 < W:
		var bw := rng.randi_range(14, 38)
		var bh := rng.randi_range(18, 88)
		if absf(x0 + bw / 2.0 - 320) < 70:
			bh = rng.randi_range(10, 30)
		for x in range(x0, mini(x0 + bw, W)):
			for y in range(horizon - bh, horizon):
				img.set_pixel(x, y, Color("10061f"))
		for wy in range(horizon - bh + 3, horizon - 3, 4):
			for wx in range(x0 + 2, mini(x0 + bw - 2, W), 3):
				if rng.randf() < 0.17:
					var wc: Color = [Color("ffd23f"), Color("5cf2ff"), Color("ff3bd4"), Color("ff8a1f")][rng.randi() % 4]
					img.set_pixel(wx, wy, Color(wc, 0.75))
					if rng.randf() < 0.5:
						img.set_pixel(wx, wy + 1, Color(wc, 0.5))
		x0 += bw + rng.randi_range(0, 3)
	# Línea de horizonte brillante.
	for x in W:
		img.set_pixel(x, horizon, Color("ff3bd4"))
		_blend(img, x, horizon - 1, Color("ff3bd4", 0.45))
		_blend(img, x, horizon + 1, Color("8a2be2", 0.6))
	# Rejilla en perspectiva.
	var grid := Color("ff3bd4")
	for k in range(1, 13):
		var t := float(k) / 12.0
		var y := horizon + int((H - horizon) * t * t)
		for x in W:
			_blend(img, x, y, Color(grid, 0.25 + 0.45 * t))
	for xb in range(-960, 1600, 56):
		_line(img, Vector2(320, horizon), Vector2(xb, H), grid, 0.5)
	# Altavoces en las esquinas inferiores.
	_draw_speaker(img, 14, 262)
	_draw_speaker(img, W - 14 - 74, 262)
	img.save_png("res://assets/backgrounds/stage_bg.png")
	print("  fondo listo")


func _draw_speaker(img: Image, x0: int, y0: int) -> void:
	var w := 74
	var h := 98
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			var border := x == x0 or x == x0 + w - 1 or y == y0 or y == y0 + h - 1
			img.set_pixel(x, y, Color("3a2458") if border else Color("130a22"))
	for cone in [[Vector2(x0 + w / 2.0, y0 + 30), 20.0], [Vector2(x0 + w / 2.0, y0 + 74), 15.0]]:
		var c: Vector2 = cone[0]
		var r: float = cone[1]
		for y in range(int(c.y - r), int(c.y + r) + 1):
			for x in range(int(c.x - r), int(c.x + r) + 1):
				var d := Vector2(x, y).distance_to(c)
				if d <= r:
					var col := Color("1c1030")
					if d > r - 2:
						col = Color("4a2e70")
					elif d < r * 0.35:
						col = Color("2a1a44")
					elif int(d) % 4 == 0:
						col = Color("24163a")
					img.set_pixel(x, y, col)


func _blend(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var base := img.get_pixel(x, y)
	img.set_pixel(x, y, base.blend(c))


func _line(img: Image, a: Vector2, b: Vector2, c: Color, alpha: float) -> void:
	var steps := int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in steps + 1:
		var t := float(i) / maxf(steps, 1)
		var p := a.lerp(b, t)
		_blend(img, int(p.x), int(p.y), Color(c, alpha * (0.3 + 0.7 * t)))


# =============================================================================
# AUDIO: utilidades de síntesis
# =============================================================================

static func _midi_freq(m: float) -> float:
	return 440.0 * pow(2.0, (m - 69.0) / 12.0)


## Oscilador con envolvente. wave: "square", "tri", "saw", "sine".
func _osc(buf: PackedFloat32Array, t0: float, dur: float, freq: float, wave: String,
		vol: float, attack := 0.005, release := 0.04, decay := 0.0, duty := 0.5,
		vibrato := false, slide_to := 0.0) -> void:
	var n0 := int(t0 * SR)
	var n := int((dur + release) * SR)
	var phase := 0.0
	var sustain_end := 1.0
	for i in n:
		var idx := n0 + i
		if idx >= buf.size():
			break
		var t := float(i) / SR
		var env: float
		if t < attack:
			env = t / attack
		elif t < dur:
			env = 1.0
		else:
			env = maxf(0.0, 1.0 - (t - dur) / release)
		if decay > 0.0:
			env *= exp(-decay * minf(t, dur))
		var f := freq
		if slide_to > 0.0:
			f = lerpf(freq, slide_to, clampf(t / maxf(dur, 0.001), 0.0, 1.0))
		if vibrato and t > 0.15:
			f *= 1.0 + 0.007 * sin(TAU * 5.5 * t)
		phase = fmod(phase + f / SR, 1.0)
		var s: float
		match wave:
			"square":
				s = 1.0 if phase < duty else -1.0
			"tri":
				s = absf(4.0 * phase - 2.0) - 1.0
			"saw":
				s = 2.0 * phase - 1.0
			_:
				s = sin(TAU * phase)
		buf[idx] += s * env * vol


func _kick(buf: PackedFloat32Array, t0: float, vol: float) -> void:
	var n0 := int(t0 * SR)
	var phase := 0.0
	for i in int(0.22 * SR):
		var idx := n0 + i
		if idx >= buf.size():
			break
		var t := float(i) / SR
		var f := 48.0 + 110.0 * exp(-t * 32.0)
		phase += f / SR
		buf[idx] += sin(TAU * phase) * exp(-t * 11.0) * vol


func _snare(buf: PackedFloat32Array, t0: float, vol: float) -> void:
	var n0 := int(t0 * SR)
	for i in int(0.18 * SR):
		var idx := n0 + i
		if idx >= buf.size():
			break
		var t := float(i) / SR
		var noise := rng.randf() * 2.0 - 1.0
		buf[idx] += (noise * exp(-t * 20.0) * 0.8 + sin(TAU * 185.0 * t) * exp(-t * 28.0) * 0.6) * vol


func _hat(buf: PackedFloat32Array, t0: float, vol: float, length := 0.05) -> void:
	var n0 := int(t0 * SR)
	var prev := 0.0
	var decay := 4.0 / length
	for i in int(length * 1.6 * SR):
		var idx := n0 + i
		if idx >= buf.size():
			break
		var t := float(i) / SR
		var nz := rng.randf() * 2.0 - 1.0
		buf[idx] += (nz - prev) * 0.5 * exp(-t * decay) * vol
		prev = nz


func _save_wav(path: String, buf: PackedFloat32Array, normalize := true) -> void:
	var peak := 0.0001
	for s in buf:
		peak = maxf(peak, absf(s))
	var gain := 0.89 / peak if normalize else 1.0
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		var v := clampf(buf[i] * gain, -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SR
	wav.stereo = false
	wav.data = bytes
	wav.save_to_wav(path)


func _buffer(seconds: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seconds * SR))
	return b


# =============================================================================
# EFECTOS DE SONIDO
# =============================================================================

func _gen_sfx() -> void:
	rng.seed = 42
	var b: PackedFloat32Array
	b = _buffer(0.08)
	_osc(b, 0, 0.035, 880, "square", 0.5, 0.001, 0.02, 0, 0.25)
	_save_wav("res://assets/audio/sfx/move.wav", b)

	b = _buffer(0.2)
	_osc(b, 0, 0.05, 660, "square", 0.5, 0.001, 0.01, 0, 0.25)
	_osc(b, 0.055, 0.08, 990, "square", 0.5, 0.001, 0.04, 0, 0.25)
	_save_wav("res://assets/audio/sfx/select.wav", b)

	b = _buffer(0.2)
	_osc(b, 0, 0.05, 520, "square", 0.5, 0.001, 0.01, 0, 0.5)
	_osc(b, 0.055, 0.08, 330, "square", 0.5, 0.001, 0.04, 0, 0.5)
	_save_wav("res://assets/audio/sfx/back.wav", b)

	b = _buffer(0.6)
	var arp := [72, 76, 79, 84]
	for i in arp.size():
		_osc(b, i * 0.07, 0.07 if i < 3 else 0.25, _midi_freq(arp[i]), "square", 0.45, 0.001, 0.08, 0, 0.25)
	_save_wav("res://assets/audio/sfx/start.wav", b)

	b = _buffer(0.2)
	_osc(b, 0, 0.12, 150, "saw", 0.5, 0.001, 0.05, 8.0, 0.5, false, 70)
	for i in int(0.1 * SR):
		b[i] += (rng.randf() * 2 - 1) * 0.15 * exp(-float(i) / SR * 30)
	_save_wav("res://assets/audio/sfx/miss.wav", b)

	b = _buffer(0.15)
	_osc(b, 0, 0.09, 1046, "square", 0.5, 0.001, 0.04, 0, 0.5)
	_save_wav("res://assets/audio/sfx/count.wav", b)

	b = _buffer(0.04)
	_osc(b, 0, 0.012, 1568, "square", 0.4, 0.0005, 0.01, 0, 0.25)
	_save_wav("res://assets/audio/sfx/score_tick.wav", b)

	b = _buffer(1.0)
	var fan := [60, 64, 67, 72, 76, 79, 84]
	for i in fan.size():
		_osc(b, i * 0.045, 0.06, _midi_freq(fan[i]), "square", 0.35, 0.001, 0.03, 0, 0.25)
	for m in [72, 76, 79]:
		_osc(b, 0.33, 0.45, _midi_freq(m), "square", 0.22, 0.002, 0.2, 2.0, 0.5, true)
	_save_wav("res://assets/audio/sfx/rank.wav", b)

	b = _buffer(1.0)
	_osc(b, 0, 0.75, 392, "square", 0.45, 0.002, 0.15, 1.5, 0.5, false, 98)
	_save_wav("res://assets/audio/sfx/fail.wav", b)

	# Metrónomo para calibrar: 120 BPM, primer clic en t = 1 s, 32 pulsos.
	b = _buffer(1.0 + 32 * 0.5)
	for i in 32:
		var accent := i % 4 == 0
		_osc(b, 1.0 + i * 0.5, 0.03, 1760.0 if accent else 1320.0, "square", 0.5, 0.0005, 0.02, 0, 0.5)
	_save_wav("res://assets/audio/metronome.wav", b)
	print("  efectos listos")


# =============================================================================
# CANCIONES DE DEMOSTRACIÓN
# =============================================================================

const MINOR := [0, 2, 3, 5, 7, 8, 10]

## Patrones rítmicos por compás (16 semicorcheas): [inicio, duración].
const CALM_PATTERNS := [
	[[0, 4], [4, 2], [6, 2], [8, 4], [12, 4]],
	[[0, 6], [6, 2], [8, 8]],
	[[0, 4], [4, 4], [8, 2], [10, 2], [12, 4]],
	[[0, 3], [3, 3], [6, 2], [8, 8]],
]
const ENERGY_PATTERNS := [
	[[0, 2], [2, 2], [4, 2], [6, 2], [8, 2], [10, 2], [12, 4]],
	[[0, 3], [3, 3], [6, 2], [8, 3], [11, 3], [14, 2]],
	[[0, 2], [2, 1], [3, 1], [4, 2], [6, 2], [8, 2], [10, 1], [11, 1], [12, 2], [14, 2]],
	[[0, 2], [2, 2], [4, 4], [8, 2], [10, 2], [12, 2], [14, 2]],
]
const ENDING_PATTERNS := [
	[[0, 4], [4, 4], [8, 8]],
	[[0, 2], [2, 2], [4, 12]],
	[[0, 8], [8, 8]],
]

const MEL_LO := 7
const MEL_HI := 16


func _song_specs() -> Array:
	return [
		{
			"id": "neon_pulse", "title": "Neon Pulse", "artist": "Neo Strings Band",
			"genre": "Synthwave", "bpm": 128.0, "root": 57, "seed": 7,
			"progression": [0, 5, 2, 6], "lead_duty": 0.25,
			"sections": [["intro", 2], ["verse", 8], ["chorus", 8], ["break", 4], ["chorus", 8], ["outro", 2]],
			"levels": {"easy": 2, "medium": 4, "hard": 6, "expert": 7},
		},
		{
			"id": "pixel_highway", "title": "Pixel Highway", "artist": "Neo Strings Band",
			"genre": "Chiptune Rock", "bpm": 150.0, "root": 52, "seed": 21,
			"progression": [0, 6, 5, 6], "lead_duty": 0.125,
			"sections": [["intro", 2], ["verse", 8], ["chorus", 8], ["verse", 8], ["chorus", 8], ["outro", 2]],
			"levels": {"easy": 3, "medium": 5, "hard": 7, "expert": 9},
		},
		{
			"id": "midnight_arcade", "title": "Midnight Arcade", "artist": "Neo Strings Band",
			"genre": "Lo-fi Chip", "bpm": 96.0, "root": 50, "seed": 3,
			"progression": [0, 3, 6, 2], "lead_duty": 0.5,
			"sections": [["intro", 2], ["verse", 8], ["chorus", 8], ["outro", 2]],
			"levels": {"easy": 1, "medium": 2, "hard": 4, "expert": 5},
		},
	]


## Escalas disponibles (intervalos en semitonos).
const SCALES := {
	"minor": [0, 2, 3, 5, 7, 8, 10],
	"dorian": [0, 2, 3, 5, 7, 9, 10],
	"phrygian": [0, 1, 3, 5, 7, 8, 10],
	"harmonic": [0, 2, 3, 5, 7, 8, 11],
	"major": [0, 2, 4, 5, 7, 9, 11],
	"mixolydian": [0, 2, 4, 5, 7, 9, 10],
}

## Estructuras de canción (secciones y compases).
const STRUCTURES := [
	[["intro", 2], ["verse", 8], ["chorus", 8], ["break", 4], ["chorus", 8], ["outro", 2]],
	[["intro", 2], ["verse", 8], ["chorus", 8], ["verse", 8], ["chorus", 8], ["outro", 2]],
	[["intro", 4], ["chorus", 8], ["verse", 8], ["chorus", 8], ["chorus", 8], ["outro", 2]],
	[["intro", 2], ["verse", 8], ["break", 4], ["chorus", 8], ["break", 4], ["chorus", 8], ["outro", 2]],
]

var _scale: Array = MINOR


## Las 30 canciones adicionales: [id, título, artista, género, bpm, raíz MIDI,
## escala, progresión, batería, bajo, onda del lead, ancho de pulso, estructura].
const EXTRA_SONGS := [
	["chrome_sunset", "Chrome Sunset", "VHS Riders", "Synthwave", 110, 57, "minor", [0, 5, 2, 6], "four", "synth", "saw", 0.5, 0],
	["laser_grid", "Laser Grid", "The Pixel Pilots", "Chiptune", 160, 52, "phrygian", [0, 1, 0, 6], "default", "gallop", "square", 0.125, 1],
	["night_drive_86", "Night Drive 86", "VHS Riders", "Outrun", 118, 50, "dorian", [0, 3, 6, 4], "four", "octaves", "saw", 0.5, 3],
	["cyber_heart", "Cyber Heart", "Synth Syndicate", "Synthpop", 124, 60, "major", [0, 4, 5, 3], "disco", "octaves", "square", 0.25, 0],
	["turbo_cassette", "Turbo Cassette", "Chromatic Kids", "Chip Rock", 172, 55, "minor", [0, 6, 5, 4], "default", "gallop", "square", 0.25, 1],
	["starfield_runner", "Starfield Runner", "Lunar Arcade", "Space Synth", 140, 53, "harmonic", [0, 5, 3, 4], "break", "eighths", "saw", 0.5, 2],
	["arcade_ghosts", "Arcade Ghosts", "The Pixel Pilots", "Chiptune", 132, 57, "harmonic", [0, 3, 4, 0], "default", "eighths", "square", 0.125, 0],
	["magenta_skyline", "Magenta Skyline", "Neo Strings Band", "Synthwave", 100, 55, "dorian", [0, 6, 3, 4], "half", "synth", "tri", 0.5, 3],
	["voltage_dreams", "Voltage Dreams", "Synth Syndicate", "Electro", 128, 49, "minor", [0, 2, 5, 6], "four", "octaves", "saw", 0.5, 2],
	["retro_comet", "Retro Comet", "Lunar Arcade", "Chip Pop", 150, 62, "mixolydian", [0, 6, 3, 0], "disco", "eighths", "square", 0.25, 1],
	["hologram_love", "Hologram Love", "Chromatic Kids", "Synthpop", 108, 58, "major", [0, 5, 3, 4], "half", "synth", "tri", 0.5, 0],
	["bit_crusher", "Bit Crusher", "The Pixel Pilots", "Chip Metal", 180, 52, "phrygian", [0, 1, 5, 6], "break", "gallop", "square", 0.125, 1],
	["synth_rider", "Synth Rider", "VHS Riders", "Outrun", 122, 54, "minor", [0, 5, 6, 4], "four", "synth", "saw", 0.5, 3],
	["pixel_rain", "Pixel Rain", "Neo Strings Band", "Lo-fi Chip", 88, 57, "dorian", [0, 3, 0, 4], "half", "eighths", "tri", 0.5, 0],
	["moonlight_joystick", "Moonlight Joystick", "Lunar Arcade", "Chiptune", 112, 50, "minor", [0, 3, 6, 2], "default", "octaves", "square", 0.5, 1],
	["data_stream", "Data Stream", "Synth Syndicate", "Electro", 136, 53, "phrygian", [0, 1, 3, 1], "four", "octaves", "saw", 0.25, 2],
	["galaxy_mall", "Galaxy Mall", "Chromatic Kids", "Vaporwave", 92, 60, "major", [3, 4, 2, 5], "half", "synth", "sine", 0.5, 0],
	["insert_coin", "Insert Coin", "The Pixel Pilots", "Chip Pop", 145, 60, "major", [0, 3, 4, 4], "default", "eighths", "square", 0.25, 1],
	["vapor_boulevard", "Vapor Boulevard", "VHS Riders", "Vaporwave", 96, 56, "dorian", [0, 3, 5, 4], "half", "synth", "tri", 0.5, 3],
	["neon_samurai", "Neon Samurai", "Neo Strings Band", "Synth Rock", 155, 52, "harmonic", [0, 5, 4, 0], "break", "gallop", "saw", 0.5, 1],
	["overdrive_city", "Overdrive City", "Synth Syndicate", "Synthwave", 130, 57, "minor", [0, 6, 5, 6], "four", "octaves", "saw", 0.5, 0],
	["electric_tide", "Electric Tide", "Lunar Arcade", "Chillwave", 104, 53, "mixolydian", [0, 4, 6, 3], "disco", "synth", "tri", 0.5, 2],
	["eight_bit_heartbreak", "8-Bit Heartbreak", "Chromatic Kids", "Chip Pop", 138, 55, "minor", [0, 5, 2, 6], "disco", "eighths", "square", 0.25, 3],
	["sunset_protocol", "Sunset Protocol", "VHS Riders", "Outrun", 116, 58, "dorian", [0, 6, 4, 3], "four", "synth", "saw", 0.5, 1],
	["glitch_parade", "Glitch Parade", "The Pixel Pilots", "Chiptune", 165, 57, "phrygian", [0, 1, 6, 5], "break", "gallop", "square", 0.125, 2],
	["polygon_dance", "Polygon Dance", "Synth Syndicate", "Electro", 126, 62, "mixolydian", [0, 6, 3, 4], "disco", "octaves", "square", 0.5, 0],
	["high_score_hero", "High Score Hero", "Neo Strings Band", "Chip Rock", 176, 52, "minor", [0, 6, 5, 6], "default", "gallop", "saw", 0.5, 1],
	["afterglow_arcade", "Afterglow Arcade", "Lunar Arcade", "Synthwave", 98, 50, "minor", [0, 3, 5, 4], "half", "synth", "tri", 0.5, 3],
	["hyperspace_highway", "Hyperspace Highway", "VHS Riders", "Space Synth", 158, 54, "harmonic", [0, 5, 6, 4], "four", "octaves", "saw", 0.25, 2],
	["final_boss_funk", "Final Boss Funk", "Chromatic Kids", "Chip Funk", 114, 52, "dorian", [0, 3, 0, 6], "break", "gallop", "square", 0.25, 0],
]


func _extra_specs() -> Array:
	var out: Array = []
	for i in EXTRA_SONGS.size():
		var e: Array = EXTRA_SONGS[i]
		var bpm: float = e[4]
		var easy := clampi(1 + int((bpm - 85.0) / 35.0), 1, 3)
		var drums: String = e[8]
		var bonus := 1 if drums == "break" or e[9] == "gallop" else 0
		out.append({
			"id": e[0], "title": e[1], "artist": e[2], "genre": e[3],
			"bpm": bpm, "root": e[5], "scale": SCALES[e[6]], "progression": e[7],
			"drums": drums, "bass": e[9], "lead_wave": e[10], "lead_duty": e[11],
			"sections": STRUCTURES[e[12]], "seed": 100 + i * 17,
			"levels": {"easy": easy, "medium": easy + 2, "hard": mini(easy + 4 + bonus, 9), "expert": mini(easy + 6 + bonus, 10)},
		})
	return out


## Patrones de batería alternativos para estrofa y estribillo.
func _styled_drums(buf: PackedFloat32Array, t: float, st: int, bar_i: int, kind: String, style: String) -> void:
	var chorus := kind == "chorus"
	match style:
		"four":  # Cuatro al suelo, charles abierto a contratiempo.
			if st % 4 == 0:
				_kick(buf, t, 0.6)
			if st in [4, 12]:
				_snare(buf, t, 0.34 if chorus else 0.28)
			if st % 4 == 2:
				_hat(buf, t, 0.14, 0.11)
			elif chorus:
				_hat(buf, t, 0.06)
		"half":  # Medio tiempo: caja solo en el pulso 3.
			if st in [0, 10]:
				_kick(buf, t, 0.6)
			if st == 8:
				_snare(buf, t, 0.4)
			if st % 2 == 0:
				_hat(buf, t, 0.09 if st % 4 == 0 else 0.06)
			elif chorus:
				_hat(buf, t, 0.04)
		"break":  # Breakbeat con notas fantasma de caja.
			if st in [0, 3, 10]:
				_kick(buf, t, 0.58)
			if st in [4, 12]:
				_snare(buf, t, 0.36)
			if st in [7, 15] and chorus:
				_snare(buf, t, 0.12)
			if st % 2 == 0 or chorus:
				_hat(buf, t, 0.1 if st % 2 == 0 else 0.05)
		"disco":  # Disco: bombo en negras, charles abierto en contratiempos.
			if st % 4 == 0:
				_kick(buf, t, 0.55)
			if st in [4, 12]:
				_snare(buf, t, 0.3)
			if st % 4 == 2:
				_hat(buf, t, 0.16, 0.16)
			if chorus and st % 2 == 1:
				_hat(buf, t, 0.05)
	if chorus and bar_i % 4 == 3 and st >= 12:
		_snare(buf, t, 0.2)


func _scale_midi(root: int, idx: int) -> int:
	var o := floori(idx / 7.0)
	return root + 12 * o + int(_scale[posmod(idx, 7)])


func _nearest_chord_tone(deg: int, target: int) -> int:
	var best := target
	var best_d := 999
	for k in range(-1, 4):
		for off in [0, 2, 4]:
			var c: int = deg + off + 7 * k
			var d := absi(c - target)
			if d < best_d and c >= MEL_LO and c <= MEL_HI:
				best_d = d
				best = c
	return best


func _gen_bar(pattern: Array, deg: int, prev: int) -> Array:
	var out: Array = []
	for pl in pattern:
		var p: int
		if int(pl[0]) % 4 == 0:
			p = _nearest_chord_tone(deg, prev + rng.randi_range(-2, 2))
		else:
			p = prev + [-2, -1, -1, 1, 1, 2][rng.randi() % 6]
		p = clampi(p, MEL_LO, MEL_HI)
		prev = p
		out.append([int(pl[0]), int(pl[1]), p])
	return out


## Genera una frase de 4 compases (motivo + repetición + final).
func _gen_phrase(patterns: Array, prog: Array, start_pitch: int) -> Array:
	var bars: Array = []
	var p0: Array = patterns[rng.randi() % patterns.size()]
	var p1: Array = patterns[rng.randi() % patterns.size()]
	var b0 := _gen_bar(p0, prog[0], start_pitch)
	var b1 := _gen_bar(p1, prog[1], b0[-1][2])
	# Compás 3: repite el ritmo y contorno del 1, reajustando a su acorde.
	var b2: Array = []
	for n in b0:
		var p: int = n[2]
		if int(n[0]) % 4 == 0:
			p = _nearest_chord_tone(prog[2], p)
		b2.append([n[0], n[1], p])
	var end_pat: Array = ENDING_PATTERNS[rng.randi() % ENDING_PATTERNS.size()]
	var b3 := _gen_bar(end_pat, prog[3], b2[-1][2])
	bars.append(b0)
	bars.append(b1)
	bars.append(b2)
	bars.append(b3)
	return bars


func _gen_songs() -> void:
	# --song=id genera solo esa canción; --extra solo las 30 adicionales.
	var only_id := ""
	var extra_only := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--song="):
			only_id = a.substr(7)
		elif a == "--extra":
			extra_only = true
	var specs: Array = [] if extra_only else _song_specs()
	specs.append_array(_extra_specs())
	for spec in specs:
		if only_id != "" and spec["id"] != only_id:
			continue
		var t0 := Time.get_ticks_msec()
		_gen_song(spec)
		print("  canción %s generada (%d ms)" % [spec["id"], Time.get_ticks_msec() - t0])


func _gen_song(spec: Dictionary) -> void:
	rng.seed = int(spec["seed"])
	_scale = spec.get("scale", MINOR)
	var style: String = spec.get("drums", "default")
	var bass_style: String = spec.get("bass", "eighths")
	var lead_wave: String = spec.get("lead_wave", "square")
	var bpm: float = spec["bpm"]
	var step := 60.0 / bpm / 4.0
	var root: int = spec["root"]
	var prog: Array = spec["progression"]
	var sections: Array = spec["sections"]
	var total_bars := 0
	for s in sections:
		total_bars += int(s[1])
	var song_len := total_bars * 16 * step + 2.0
	var buf := _buffer(song_len)

	# --- Melodías por tipo de sección (se reutilizan: el estribillo se repite) ---
	var section_melody := {}
	var melody: Array = []  # [step_global, len, pitch_idx, section_type]
	var bar := 0
	var chorus_start_bar := -1
	for s in sections:
		var kind: String = s[0]
		var nbars: int = s[1]
		if kind == "chorus" and chorus_start_bar < 0:
			chorus_start_bar = bar
		if not section_melody.has(kind):
			var bars: Array = []
			match kind:
				"verse":
					var ph := _gen_phrase(CALM_PATTERNS, prog, 10)
					var ph2 := ph.duplicate(true)
					ph2[3] = _gen_bar(ENDING_PATTERNS[rng.randi() % 3], prog[3], ph2[2][-1][2])
					bars = ph + ph2
				"chorus":
					var ph := _gen_phrase(ENERGY_PATTERNS, prog, 12)
					var ph2 := ph.duplicate(true)
					ph2[3] = _gen_bar([[0, 2], [2, 2], [4, 2], [6, 2], [8, 8]], prog[3], ph2[2][-1][2])
					bars = ph + ph2
				"break":
					for i in nbars:
						bars.append(_gen_bar([[0, 8], [8, 8]], prog[i % 4], 11))
				"outro":
					bars.append([[0, 24, 7]])
					bars.append([])
				_:
					for i in nbars:
						bars.append([])
			section_melody[kind] = bars
		var mel_bars: Array = section_melody[kind]
		for i in nbars:
			var bar_notes: Array = mel_bars[i % mel_bars.size()]
			for n in bar_notes:
				melody.append([(bar + i) * 16 + int(n[0]), int(n[1]), int(n[2]), kind])
		bar += nbars

	# --- Render del audio ---
	bar = 0
	for s in sections:
		var kind: String = s[0]
		var nbars: int = s[1]
		for i in nbars:
			var deg: int = prog[i % 4]
			var bt := (bar + i) * 16 * step  # inicio del compás (s)
			if kind == "chorus" and i == 0:
				_hat(buf, bt, 0.35, 0.9)
			if kind == "outro" and i == 0:
				_hat(buf, bt, 0.35, 1.2)
				_kick(buf, bt, 0.6)
			# Batería
			for st in 16:
				var t := bt + st * step
				if style != "default" and (kind == "verse" or kind == "chorus"):
					_styled_drums(buf, t, st, i, kind, style)
					continue
				match kind:
					"intro":
						if st % 8 == 0:
							_kick(buf, t, 0.55)
						if st % 2 == 0:
							_hat(buf, t, 0.10)
						if i == nbars - 1 and st >= 12:
							_snare(buf, t, 0.25 + 0.05 * (st - 12))
					"verse":
						if st in [0, 6, 8]:
							_kick(buf, t, 0.55)
						if st in [4, 12]:
							_snare(buf, t, 0.33)
						if st % 2 == 0:
							_hat(buf, t, 0.11)
					"chorus":
						if st % 4 == 0:
							_kick(buf, t, 0.6)
						if st in [4, 12]:
							_snare(buf, t, 0.38)
						_hat(buf, t, 0.12 if st % 2 == 0 else 0.07)
						if i % 4 == 3 and st >= 12:
							_snare(buf, t, 0.22)
					"break":
						if st == 0:
							_kick(buf, t, 0.45)
						if st % 4 == 2:
							_hat(buf, t, 0.08)
			# Bajo
			var bass_midi := _scale_midi(root - 12, deg)
			match kind:
				"intro":
					for q in 4:
						_osc(buf, bt + q * 4 * step, step * 3, _midi_freq(bass_midi), "tri", 0.32, 0.003, 0.03)
				"verse", "chorus" when bass_style == "gallop":
					# Galope: corchea + dos semicorcheas en cada pulso.
					for q in 4:
						for sub in [0, 2, 3]:
							var m := bass_midi + (12 if kind == "chorus" and sub == 3 else 0)
							_osc(buf, bt + (q * 4 + sub) * step, step * 0.8, _midi_freq(m), "square", 0.12, 0.002, 0.02, 4.0, 0.5)
							_osc(buf, bt + (q * 4 + sub) * step, step * 0.8, _midi_freq(m), "tri", 0.2, 0.002, 0.02)
				"verse", "chorus" when bass_style == "synth":
					# Bajo sintetizado largo con portamento al siguiente acorde.
					var next_deg: int = prog[(i + 1) % 4]
					_osc(buf, bt, step * 15, _midi_freq(bass_midi), "saw", 0.12, 0.01, 0.05, 0.3, 0.5,
							false, _midi_freq(_scale_midi(root - 12, next_deg)) if kind == "chorus" else 0.0)
					_osc(buf, bt, step * 15, _midi_freq(bass_midi), "tri", 0.22, 0.01, 0.05, 0.3)
				"verse", "chorus":
					for e in 8:
						var octave_up := (kind == "chorus" or bass_style == "octaves") and e % 2 == 1
						var m := bass_midi + (12 if octave_up else 0)
						_osc(buf, bt + e * 2 * step, step * 1.6, _midi_freq(m), "square", 0.13, 0.002, 0.02, 3.0, 0.5)
						_osc(buf, bt + e * 2 * step, step * 1.6, _midi_freq(m), "tri", 0.22, 0.002, 0.02)
				"break", "outro":
					_osc(buf, bt, step * 15, _midi_freq(bass_midi), "tri", 0.3, 0.01, 0.2, 0.6)
			# Arpegio
			if kind == "chorus" or kind == "break":
				var tones := [deg, deg + 2, deg + 4, deg + 7]
				for st in 16:
					var m := _scale_midi(root, tones[st % 4])
					_osc(buf, bt + st * step, step * 0.7, _midi_freq(m), "square", 0.055, 0.001, 0.02, 6.0, 0.25)
			if kind == "outro" and i == 0:
				for off in [0, 2, 4]:
					_osc(buf, bt, 16 * step * 1.5, _midi_freq(_scale_midi(root, deg + off)), "square", 0.06, 0.01, 0.6, 0.8, 0.5)
		bar += nbars

	var duty: float = spec["lead_duty"]
	for n in melody:
		var t: float = n[0] * step
		var dur: float = n[1] * step * 0.92
		var m := _scale_midi(root, n[2])
		var lead_vol: float = {"square": 0.2, "saw": 0.17, "tri": 0.34, "sine": 0.36}.get(lead_wave, 0.2)
		_osc(buf, t, dur, _midi_freq(m), lead_wave, lead_vol, 0.004, 0.05, 0.4 if dur > 0.4 else 0.0, duty, dur > 0.3)
		# Eco suave (delay de corchea con puntillo).
		_osc(buf, t + step * 3, dur * 0.8, _midi_freq(m), lead_wave, lead_vol * 0.25, 0.004, 0.05, 1.0, duty)

	var folder := "res://songs/%s" % spec["id"]
	DirAccess.make_dir_recursive_absolute(folder)
	_save_wav(folder + "/audio.wav", buf)

	# --- Charts ---
	var diffs := {}
	for diff in ["easy", "medium", "hard", "expert"]:
		var chart := _build_chart(melody, diff, bpm)
		var fname := "%s.json" % diff
		var f := FileAccess.open(folder + "/" + fname, FileAccess.WRITE)
		f.store_string(JSON.stringify({"difficulty": diff, "notes": chart}, "\t"))
		f.close()
		diffs[diff] = {"chart": fname, "level": spec["levels"][diff]}

	var meta := {
		"title": spec["title"],
		"artist": spec["artist"],
		"genre": spec["genre"],
		"charter": "Generador Neo Strings",
		"bpm": bpm,
		"offset": 0.0,
		"duration": snappedf(total_bars * 16 * step, 0.01),
		"preview_start": snappedf(maxf(chorus_start_bar, 0) * 16 * step, 0.01),
		"audio": "audio.wav",
		"difficulties": diffs,
	}
	var mf := FileAccess.open(folder + "/song.json", FileAccess.WRITE)
	mf.store_string(JSON.stringify(meta, "\t"))
	mf.close()


## Convierte la melodía en notas de chart según la dificultad.
## Las notas se guardan en pulsos ("beat") para que sean fáciles de editar.
func _build_chart(melody: Array, diff: String, _bpm: float) -> Array:
	var lanes := 5
	var grid := 1
	var hold_min := 4
	var chords := "none"
	match diff:
		"easy":
			lanes = 3; grid = 4; hold_min = 8
		"medium":
			lanes = 4; grid = 2; hold_min = 6
		"hard":
			lanes = 5; grid = 1; hold_min = 4; chords = "bar"
		"expert":
			lanes = 5; grid = 1; hold_min = 3; chords = "beat"
	# Filtrar por rejilla y separación mínima.
	var min_gap := 2 if diff == "hard" else (1 if diff == "expert" else grid)
	var picked: Array = []
	var last_step := -999
	for n in melody:
		var st: int = n[0]
		if st % grid != 0:
			continue
		if st - last_step < min_gap:
			continue
		picked.append(n)
		last_step = st
	# Mapear tono -> carril siguiendo el contorno de cada frase (4 compases).
	var out: Array = []
	var prev_lane := -1
	var prev_pitch := -999
	var last_in_lane := {}  # lane -> índice en out
	for i in picked.size():
		var n: Array = picked[i]
		var st: int = n[0]
		var phrase := st / 64
		var lo := 999
		var hi := -999
		for m in picked:
			if int(m[0]) / 64 == phrase:
				lo = mini(lo, m[2])
				hi = maxi(hi, m[2])
		var lane := 0
		if hi > lo:
			lane = int(round(float(n[2] - lo) / float(hi - lo) * (lanes - 1)))
		else:
			lane = lanes / 2
		if prev_lane >= 0 and n[2] != prev_pitch and lane == prev_lane:
			lane = clampi(lane + (1 if n[2] > prev_pitch else -1), 0, lanes - 1)
		prev_lane = lane
		prev_pitch = n[2]
		# Duración disponible hasta la siguiente nota.
		var next_st: int = picked[i + 1][0] if i + 1 < picked.size() else st + int(n[1])
		var length_steps := mini(int(n[1]), next_st - st)
		var entry := {"beat": st / 4.0, "lane": lane}
		if length_steps >= hold_min:
			entry["length_beats"] = (length_steps - 1) / 4.0
		out.append(entry)
		# Acordes.
		var kind: String = n[3]
		var add_chord := false
		if kind == "chorus":
			if chords == "bar" and st % 16 == 0:
				add_chord = true
			elif chords == "beat" and st % 4 == 0:
				add_chord = true
		if add_chord:
			var second := lane + 2 if lane + 2 < lanes else lane - 2
			var c := {"beat": st / 4.0, "lane": second}
			if entry.has("length_beats"):
				c["length_beats"] = entry["length_beats"]
			out.append(c)
	return out
