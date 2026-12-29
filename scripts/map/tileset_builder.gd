class_name TilesetBuilder
extends RefCounted
## Constrói um TileSet procedural nítido em estilo mapa top-down inspirado em GTA San Andreas.
## Não depende de assets externos (.png), evitando erros de importação ao abrir o projeto.

const ATLAS_COLS: int = 8
const ATLAS_ROWS: int = 6
const SOURCE_ID: int = 0

# Coordenadas no atlas (coluna, linha)
const GRASS_ROW: int = 2
const EMPTY_ROW: int = 3
const EMPTY_START_COL: int = 0
const WATER_ROW: int = 3
const WATER_START_COL: int = 4
const HOUSE_ROW: int = 4
const SPECIAL_ROW: int = 5


static func get_atlas_coords(cell_type: CellData.CellType, road_mask: int, variant: int) -> Vector2i:
	match cell_type:
		CellData.CellType.ROAD:
			var m: int = clampi(road_mask, 0, 15)
			return Vector2i(m % 8, int(m / 8))
		CellData.CellType.GRASS:
			return Vector2i(clampi(variant, 0, 3), GRASS_ROW)
		CellData.CellType.EMPTY:
			return Vector2i(EMPTY_START_COL + clampi(variant, 0, 2), EMPTY_ROW)
		CellData.CellType.WATER:
			return Vector2i(WATER_START_COL + clampi(variant, 0, 2), WATER_ROW)
		CellData.CellType.HOUSE:
			return Vector2i(clampi(variant, 0, 3), HOUSE_ROW)
		CellData.CellType.POLICE:
			return Vector2i(0, SPECIAL_ROW)
		CellData.CellType.HOSPITAL:
			return Vector2i(1, SPECIAL_ROW)
		CellData.CellType.FIRE_STATION:
			return Vector2i(2, SPECIAL_ROW)
		CellData.CellType.CEMETERY:
			return Vector2i(3, SPECIAL_ROW)
	return Vector2i(0, GRASS_ROW)


static func build_tileset(tile_size: int) -> TileSet:
	var ts: int = maxi(32, tile_size)
	var atlas_w: int = ATLAS_COLS * ts
	var atlas_h: int = ATLAS_ROWS * ts
	var img: Image = Image.create_empty(atlas_w, atlas_h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# 1. Pistas com 16 variantes de bitmask (N=1, E=2, S=4, W=8)
	for mask in range(16):
		var ax: int = (mask % 8) * ts
		var ay: int = int(mask / 8) * ts
		_draw_road_tile(img, ax, ay, ts, mask)

	# 2. Grama / Vegetação (4 variantes)
	for v in range(4):
		_draw_grass_tile(img, v * ts, GRASS_ROW * ts, ts, v)

	# 3. Terrenos vazios (3 variantes)
	for v in range(3):
		_draw_empty_tile(img, (EMPTY_START_COL + v) * ts, EMPTY_ROW * ts, ts, v)

	# 4. Água (3 variantes)
	for v in range(3):
		_draw_water_tile(img, (WATER_START_COL + v) * ts, WATER_ROW * ts, ts, v)

	# 5. Casas / Construções (4 variantes arquitetônicas estilo Los Santos)
	for v in range(4):
		_draw_house_tile(img, v * ts, HOUSE_ROW * ts, ts, v)

	# 6. Prédios especiais (Polícia, Hospital, Bombeiros, Cemitério)
	for sp in range(4):
		_draw_special_tile(img, sp * ts, SPECIAL_ROW * ts, ts, sp)

	var texture: ImageTexture = ImageTexture.create_from_image(img)
	var tile_set: TileSet = TileSet.new()
	tile_set.tile_size = Vector2i(ts, ts)

	var source: TileSetAtlasSource = TileSetAtlasSource.new()
	source.texture = texture
	source.texture_region_size = Vector2i(ts, ts)

	# Registra todas as coordenadas usadas no atlas
	for mask in range(16):
		source.create_tile(Vector2i(mask % 8, int(mask / 8)))
	for v in range(4):
		source.create_tile(Vector2i(v, GRASS_ROW))
	for v in range(3):
		source.create_tile(Vector2i(EMPTY_START_COL + v, EMPTY_ROW))
	for v in range(3):
		source.create_tile(Vector2i(WATER_START_COL + v, WATER_ROW))
	for v in range(4):
		source.create_tile(Vector2i(v, HOUSE_ROW))
	for sp in range(4):
		source.create_tile(Vector2i(sp, SPECIAL_ROW))

	tile_set.add_source(source, SOURCE_ID)
	return tile_set


static func _draw_road_tile(img: Image, ox: int, oy: int, s: int, mask: int) -> void:
	var n: bool = (mask & CellData.DIR_NORTH) != 0
	var e: bool = (mask & CellData.DIR_EAST) != 0
	var so: bool = (mask & CellData.DIR_SOUTH) != 0
	var w: bool = (mask & CellData.DIR_WEST) != 0

	var col_sidewalk: Color = Color(0.74, 0.71, 0.65)
	var col_curb: Color = Color(0.60, 0.58, 0.53)
	var col_asphalt: Color = Color(0.24, 0.26, 0.29)
	var col_asphalt_alt: Color = Color(0.21, 0.23, 0.26)
	var col_line: Color = Color(0.89, 0.73, 0.30)
	var col_crosswalk: Color = Color(0.86, 0.85, 0.81)

	# Base de calçada
	img.fill_rect(Rect2i(ox, oy, s, s), col_sidewalk)

	var margin: int = maxi(6, int(round(float(s) * 0.14)))
	var curb: int = 2
	var x0: int = ox + margin
	var y0: int = oy + margin
	var rw: int = s - margin * 2
	var rh: int = s - margin * 2

	# Meio-fio + asfalto central
	img.fill_rect(Rect2i(x0 - curb, y0 - curb, rw + curb * 2, rh + curb * 2), col_curb)
	img.fill_rect(Rect2i(x0, y0, rw, rh), col_asphalt)

	# Braços conectados para bordas
	if n:
		img.fill_rect(Rect2i(x0 - curb, oy, rw + curb * 2, margin + curb), col_curb)
		img.fill_rect(Rect2i(x0, oy, rw, margin + 2), col_asphalt)
	if so:
		img.fill_rect(Rect2i(x0 - curb, y0 + rh - 2, rw + curb * 2, margin + 2), col_curb)
		img.fill_rect(Rect2i(x0, y0 + rh - 2, rw, margin + 2), col_asphalt)
	if w:
		img.fill_rect(Rect2i(ox, y0 - curb, margin + curb, rh + curb * 2), col_curb)
		img.fill_rect(Rect2i(ox, y0, margin + 2, rh), col_asphalt)
	if e:
		img.fill_rect(Rect2i(x0 + rw - 2, y0 - curb, margin + 2, rh + curb * 2), col_curb)
		img.fill_rect(Rect2i(x0 + rw - 2, y0, margin + 2, rh), col_asphalt)

	# Micro textura no asfalto
	for py in range(s):
		for px in range(s):
			var c: Color = img.get_pixel(ox + px, oy + py)
			if c.is_equal_approx(col_asphalt):
				var h: int = ((px * 37 + py * 91 + mask * 13) & 15)
				if h == 0 or h == 7:
					img.set_pixel(ox + px, oy + py, col_asphalt_alt)

	# Linhas amarelas tracejadas estilo rodovia urbana
	var half: int = int(s / 2)
	var line_w: int = maxi(2, int(round(float(s) * 0.045)))
	var lx: int = half - int(line_w / 2)
	var dash_len: int = maxi(5, int(s * 0.14))
	var gap_len: int = maxi(4, int(s * 0.11))

	if n:
		_draw_dashed_v(img, ox + lx, oy + 2, oy + half, line_w, dash_len, gap_len, col_line)
	if so:
		_draw_dashed_v(img, ox + lx, oy + half, oy + s - 2, line_w, dash_len, gap_len, col_line)
	if w:
		_draw_dashed_h(img, oy + lx, ox + 2, ox + half, line_w, dash_len, gap_len, col_line)
	if e:
		_draw_dashed_h(img, oy + lx, ox + half, ox + s - 2, line_w, dash_len, gap_len, col_line)

	# Faixas de pedestre sutis em cruzamentos (3+ direções)
	var deg: int = (1 if n else 0) + (1 if e else 0) + (1 if so else 0) + (1 if w else 0)
	if deg >= 3:
		var stripe_len: int = maxi(4, int(s * 0.09))
		var step: int = maxi(6, int(s * 0.14))
		if n:
			for sx in range(x0 + 3, x0 + rw - 4, step):
				img.fill_rect(Rect2i(sx, oy + 3, 3, stripe_len), col_crosswalk)
		if so:
			for sx in range(x0 + 3, x0 + rw - 4, step):
				img.fill_rect(Rect2i(sx, oy + s - 3 - stripe_len, 3, stripe_len), col_crosswalk)
		if w:
			for sy in range(y0 + 3, y0 + rh - 4, step):
				img.fill_rect(Rect2i(ox + 3, sy, stripe_len, 3), col_crosswalk)
		if e:
			for sy in range(y0 + 3, y0 + rh - 4, step):
				img.fill_rect(Rect2i(ox + s - 3 - stripe_len, sy, stripe_len, 3), col_crosswalk)


static func _draw_grass_tile(img: Image, ox: int, oy: int, s: int, variant: int) -> void:
	var base: Color = Color(0.47, 0.62, 0.34)
	var shade: Color = Color(0.42, 0.57, 0.30)
	var light: Color = Color(0.53, 0.67, 0.38)
	img.fill_rect(Rect2i(ox, oy, s, s), base)

	# Manchas suaves de vegetação
	for py in range(s):
		for px in range(s):
			var h: int = ((px * 19 + py * 53 + variant * 29) & 31)
			if h == 0:
				img.set_pixel(ox + px, oy + py, light)
			elif h == 11:
				img.set_pixel(ox + px, oy + py, shade)

	# Moldura sutil do quarteirão
	_draw_rect_border(img, ox, oy, s, s, Color(0.39, 0.52, 0.28, 0.6))

	# Árvores estilizadas visto de cima (sombra + copa escura + destaque solar)
	match variant:
		0:
			_draw_tree(img, ox + int(s * 0.34), oy + int(s * 0.38), int(s * 0.16))
		1:
			_draw_tree(img, ox + int(s * 0.28), oy + int(s * 0.30), int(s * 0.15))
			_draw_tree(img, ox + int(s * 0.68), oy + int(s * 0.66), int(s * 0.18))
		2:
			_draw_tree(img, ox + int(s * 0.30), oy + int(s * 0.66), int(s * 0.14))
			_draw_tree(img, ox + int(s * 0.66), oy + int(s * 0.32), int(s * 0.15))
			_draw_tree(img, ox + int(s * 0.58), oy + int(s * 0.68), int(s * 0.11))
		3:
			# Pequena praça com trilha de areia
			var path_col: Color = Color(0.79, 0.72, 0.56)
			img.fill_rect(Rect2i(ox + int(s * 0.44), oy, int(s * 0.12), s), path_col)
			img.fill_rect(Rect2i(ox, oy + int(s * 0.44), s, int(s * 0.12)), path_col)
			_draw_tree(img, ox + int(s * 0.22), oy + int(s * 0.22), int(s * 0.12))
			_draw_tree(img, ox + int(s * 0.78), oy + int(s * 0.78), int(s * 0.12))


static func _draw_empty_tile(img: Image, ox: int, oy: int, s: int, variant: int) -> void:
	var sand: Color = Color(0.83, 0.75, 0.57)
	var sand_dark: Color = Color(0.76, 0.68, 0.50)
	var sand_light: Color = Color(0.88, 0.81, 0.65)
	var curb: Color = Color(0.67, 0.62, 0.51)

	img.fill_rect(Rect2i(ox, oy, s, s), sand)
	for py in range(s):
		for px in range(s):
			var h: int = ((px * 23 + py * 47 + variant * 17) & 31)
			if h == 2:
				img.set_pixel(ox + px, oy + py, sand_dark)
			elif h == 15:
				img.set_pixel(ox + px, oy + py, sand_light)

	# Calçada/borda delimitando o lote comprável
	var pad: int = 3
	img.fill_rect(Rect2i(ox + pad, oy + pad, s - pad * 2, s - pad * 2), sand)
	_draw_rect_border(img, ox + 1, oy + 1, s - 2, s - 2, curb)

	# Marcas sutis de terreno loteado (estacas nos cantos)
	var stake: Color = Color(0.54, 0.42, 0.28)
	var m: int = 7
	img.fill_rect(Rect2i(ox + m, oy + m, 3, 3), stake)
	img.fill_rect(Rect2i(ox + s - m - 3, oy + m, 3, 3), stake)
	img.fill_rect(Rect2i(ox + m, oy + s - m - 3, 3, 3), stake)
	img.fill_rect(Rect2i(ox + s - m - 3, oy + s - m - 3, 3, 3), stake)

	if variant == 1:
		# Pequena faixa de cascalho
		img.fill_rect(Rect2i(ox + int(s * 0.20), oy + int(s * 0.45), int(s * 0.60), int(s * 0.14)), sand_dark)
	elif variant == 2:
		# Touceiras de grama nos cantos
		_draw_filled_circle(img, ox + 13, oy + s - 13, 5, Color(0.49, 0.62, 0.34))
		_draw_filled_circle(img, ox + s - 14, oy + 14, 4, Color(0.49, 0.62, 0.34))


static func _draw_water_tile(img: Image, ox: int, oy: int, s: int, variant: int) -> void:
	var deep: Color = Color(0.22, 0.49, 0.64)
	var mid: Color = Color(0.26, 0.55, 0.70)
	var crest: Color = Color(0.48, 0.74, 0.86)
	var rim: Color = Color(0.18, 0.42, 0.56)

	img.fill_rect(Rect2i(ox, oy, s, s), deep)
	for py in range(s):
		for px in range(s):
			var wave: int = (px + py * 2 + variant * 11) % 24
			if wave < 6:
				img.set_pixel(ox + px, oy + py, mid)

	# Cristas de onda sutis
	var y1: int = oy + int(s * (0.28 + 0.05 * variant))
	var y2: int = oy + int(s * (0.66 - 0.04 * variant))
	img.fill_rect(Rect2i(ox + 10, y1, 14, 2), crest)
	img.fill_rect(Rect2i(ox + s - 26, y2, 16, 2), crest)
	if variant == 1:
		img.fill_rect(Rect2i(ox + 20, oy + int(s * 0.48), 12, 2), crest)

	_draw_rect_border(img, ox, oy, s, s, rim)


static func _draw_house_tile(img: Image, ox: int, oy: int, s: int, variant: int) -> void:
	# Quintal / lote base
	var yard_cols: Array[Color] = [
		Color(0.55, 0.66, 0.40),
		Color(0.62, 0.69, 0.45),
		Color(0.75, 0.72, 0.64),
		Color(0.51, 0.64, 0.37),
	]
	img.fill_rect(Rect2i(ox, oy, s, s), yard_cols[variant % yard_cols.size()])
	_draw_rect_border(img, ox + 1, oy + 1, s - 2, s - 2, Color(0.45, 0.48, 0.38))

	# Cores de telhado inspiradas em Los Santos
	var roof_main_cols: Array[Color] = [
		Color(0.78, 0.39, 0.26), # Terracota mediterrânea
		Color(0.35, 0.45, 0.56), # Ardósia azulada
		Color(0.84, 0.78, 0.66), # Laje clara residencial/comercial
		Color(0.66, 0.30, 0.28), # Tijolo queimado
	]
	var roof_light_cols: Array[Color] = [
		Color(0.88, 0.51, 0.36),
		Color(0.46, 0.57, 0.68),
		Color(0.92, 0.87, 0.77),
		Color(0.77, 0.41, 0.38),
	]
	var roof_main: Color = roof_main_cols[variant % 4]
	var roof_light: Color = roof_light_cols[variant % 4]
	var outline: Color = Color(0.18, 0.16, 0.15)
	var shadow: Color = Color(0.12, 0.14, 0.16, 0.38)

	# Calçada de entrada
	img.fill_rect(Rect2i(ox + int(s * 0.40), oy + s - 12, int(s * 0.20), 11), Color(0.74, 0.71, 0.64))

	var bx: int = ox + int(s * 0.18)
	var by: int = oy + int(s * 0.16)
	var bw: int = int(s * 0.64)
	var bh: int = int(s * 0.62)

	# Sombra direcional (sol ao meio-dia)
	_blend_rect(img, Rect2i(bx + 5, by + 6, bw, bh), shadow)

	# Corpo da cobertura
	img.fill_rect(Rect2i(bx, by, bw, bh), roof_main)

	if variant == 2:
		# Telhado plano com mureta e unidade de ar-condicionado
		var inset: int = 4
		img.fill_rect(Rect2i(bx + inset, by + inset, bw - inset * 2, bh - inset * 2), roof_light)
		_draw_rect_border(img, bx + inset, by + inset, bw - inset * 2, bh - inset * 2, Color(0.68, 0.62, 0.52))
		img.fill_rect(Rect2i(bx + 10, by + 10, 10, 8), Color(0.55, 0.58, 0.62))
		img.fill_rect(Rect2i(bx + bw - 19, by + bh - 17, 9, 9), Color(0.45, 0.62, 0.72))
	else:
		# Telhado de duas águas com cumeeira iluminada
		var half_h: int = int(bh / 2)
		img.fill_rect(Rect2i(bx, by, bw, half_h), roof_light)
		# Cumeeira central
		img.fill_rect(Rect2i(bx + 2, by + half_h - 1, bw - 4, 3), outline)
		# Chaminé / detalhe
		img.fill_rect(Rect2i(bx + bw - 14, by + 7, 7, 7), Color(0.56, 0.30, 0.24))

	_draw_rect_border(img, bx, by, bw, bh, outline)

	# Pequeno arbusto no quintal
	if variant != 2:
		_draw_filled_circle(img, ox + int(s * 0.14), oy + int(s * 0.80), 4, Color(0.32, 0.49, 0.24))


static func _draw_special_tile(img: Image, ox: int, oy: int, s: int, kind: int) -> void:
	# Base de calçada/pátio
	img.fill_rect(Rect2i(ox, oy, s, s), Color(0.68, 0.68, 0.66))
	_draw_rect_border(img, ox + 1, oy + 1, s - 2, s - 2, Color(0.42, 0.44, 0.48))

	var bx: int = ox + int(s * 0.14)
	var by: int = oy + int(s * 0.14)
	var bw: int = int(s * 0.72)
	var bh: int = int(s * 0.72)
	var outline: Color = Color(0.14, 0.16, 0.20)
	_blend_rect(img, Rect2i(bx + 4, by + 5, bw, bh), Color(0.10, 0.12, 0.15, 0.40))

	match kind:
		0:
			# Delegacia de Polícia (azul escuro + faixa branca + distintivo dourado)
			img.fill_rect(Rect2i(bx, by, bw, bh), Color(0.20, 0.34, 0.58))
			img.fill_rect(Rect2i(bx + 4, by + 4, bw - 8, 8), Color(0.88, 0.91, 0.96))
			_draw_filled_circle(img, ox + int(s * 0.5), oy + int(s * 0.54), int(s * 0.14), Color(0.92, 0.76, 0.25))
			_draw_rect_border(img, bx, by, bw, bh, outline)
		1:
			# Hospital (branco limpo + cruz vermelha)
			img.fill_rect(Rect2i(bx, by, bw, bh), Color(0.90, 0.92, 0.94))
			var cx: int = ox + int(s * 0.5)
			var cy: int = oy + int(s * 0.5)
			var arm: int = int(s * 0.20)
			var thick: int = maxi(4, int(s * 0.10))
			img.fill_rect(Rect2i(cx - int(thick / 2), cy - arm, thick, arm * 2), Color(0.84, 0.20, 0.22))
			img.fill_rect(Rect2i(cx - arm, cy - int(thick / 2), arm * 2, thick), Color(0.84, 0.20, 0.22))
			_draw_rect_border(img, bx, by, bw, bh, outline)
		2:
			# Corpo de Bombeiros (vermelho + faixa amarela)
			img.fill_rect(Rect2i(bx, by, bw, bh), Color(0.76, 0.22, 0.20))
			img.fill_rect(Rect2i(bx + 3, by + int(bh * 0.42), bw - 6, 7), Color(0.94, 0.78, 0.22))
			img.fill_rect(Rect2i(bx + 6, by + bh - 12, bw - 12, 8), Color(0.32, 0.34, 0.38))
			_draw_rect_border(img, bx, by, bw, bh, outline)
		3:
			# Cemitério (gramado escuro + muro de pedra + lápides)
			img.fill_rect(Rect2i(ox + 3, oy + 3, s - 6, s - 6), Color(0.32, 0.44, 0.31))
			_draw_rect_border(img, ox + 3, oy + 3, s - 6, s - 6, Color(0.35, 0.36, 0.38))
			var stone: Color = Color(0.72, 0.74, 0.76)
			for gx in [0.28, 0.50, 0.72]:
				for gy in [0.30, 0.62]:
					img.fill_rect(Rect2i(ox + int(s * gx) - 3, oy + int(s * gy) - 4, 6, 8), stone)


static func _draw_tree(img: Image, cx: int, cy: int, r: int) -> void:
	_draw_filled_circle(img, cx + 2, cy + 3, r, Color(0.20, 0.28, 0.16, 0.45), true)
	_draw_filled_circle(img, cx, cy, r, Color(0.26, 0.44, 0.21))
	_draw_filled_circle(img, cx - maxi(1, int(r * 0.25)), cy - maxi(1, int(r * 0.25)), maxi(2, int(r * 0.65)), Color(0.36, 0.56, 0.26))
	_draw_filled_circle(img, cx - maxi(1, int(r * 0.35)), cy - maxi(1, int(r * 0.35)), maxi(1, int(r * 0.32)), Color(0.49, 0.68, 0.34))


static func _draw_filled_circle(img: Image, cx: int, cy: int, r: int, color: Color, blend: bool = false) -> void:
	var r2: int = r * r
	var w: int = img.get_width()
	var h: int = img.get_height()
	for dy in range(-r, r + 1):
		var py: int = cy + dy
		if py < 0 or py >= h:
			continue
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy <= r2:
				var px: int = cx + dx
				if px < 0 or px >= w:
					continue
				if blend:
					var base: Color = img.get_pixel(px, py)
					img.set_pixel(px, py, base.blend(color))
				else:
					img.set_pixel(px, py, color)


static func _blend_rect(img: Image, rect: Rect2i, color: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for py in range(maxi(0, rect.position.y), mini(h, rect.position.y + rect.size.y)):
		for px in range(maxi(0, rect.position.x), mini(w, rect.position.x + rect.size.x)):
			var base: Color = img.get_pixel(px, py)
			img.set_pixel(px, py, base.blend(color))


static func _draw_rect_border(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	img.fill_rect(Rect2i(x, y, w, 1), color)
	img.fill_rect(Rect2i(x, y + h - 1, w, 1), color)
	img.fill_rect(Rect2i(x, y, 1, h), color)
	img.fill_rect(Rect2i(x + w - 1, y, 1, h), color)


static func _draw_dashed_v(img: Image, x: int, y_start: int, y_end: int, line_w: int, dash: int, gap: int, col: Color) -> void:
	var y: int = y_start
	var top: int = mini(y_start, y_end)
	var bottom: int = maxi(y_start, y_end)
	y = top
	while y < bottom:
		var seg_h: int = mini(dash, bottom - y)
		img.fill_rect(Rect2i(x, y, line_w, seg_h), col)
		y += dash + gap


static func _draw_dashed_h(img: Image, y: int, x_start: int, x_end: int, line_w: int, dash: int, gap: int, col: Color) -> void:
	var left: int = mini(x_start, x_end)
	var right: int = maxi(x_start, x_end)
	var x: int = left
	while x < right:
		var seg_w: int = mini(dash, right - x)
		img.fill_rect(Rect2i(x, y, seg_w, line_w), col)
		x += dash + gap
