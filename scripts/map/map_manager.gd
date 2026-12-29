class_name MapManager
extends Node2D
## Coordena a renderização do mapa (TileMapLayer), sobreposições visuais das células,
## ocultação das regiões bloqueadas e interação por clique/hover.

signal cell_clicked(cell_data: CellData, property_data: PropertyData)
signal locked_frontier_chunk_clicked(chunk: ChunkData)
signal empty_space_clicked()

@export var tile_size: int = 64

var tile_map_layer: TileMapLayer
var _chunk_manager: ChunkManager
var _property_manager: PropertyManager

var _hovered_world_pos: Vector2i = Vector2i(999999, 999999)
var _selected_world_pos: Vector2i = Vector2i(999999, 999999)
var _has_selection: bool = false
var _font: Font


func _ready() -> void:
	_font = ThemeDB.fallback_font
	tile_map_layer = get_node_or_null("TileMapLayer") as TileMapLayer
	if tile_map_layer == null:
		tile_map_layer = TileMapLayer.new()
		tile_map_layer.name = "TileMapLayer"
		tile_map_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(tile_map_layer)
	# Mantém overlay desenhado acima do TileMapLayer
	tile_map_layer.z_index = 0
	z_index = 0


func setup(chunk_manager: ChunkManager, property_manager: PropertyManager, p_tile_size: int) -> void:
	tile_size = p_tile_size
	_chunk_manager = chunk_manager
	_property_manager = property_manager
	tile_map_layer.tile_set = TilesetBuilder.build_tileset(tile_size)

	if not _chunk_manager.world_rebuilt.is_connected(_on_world_rebuilt):
		_chunk_manager.world_rebuilt.connect(_on_world_rebuilt)
	if not _chunk_manager.chunk_unlocked.is_connected(_on_chunk_unlocked):
		_chunk_manager.chunk_unlocked.connect(_on_chunk_unlocked)
	if not _property_manager.property_updated.is_connected(_on_property_updated):
		_property_manager.property_updated.connect(_on_property_updated)
	if not _property_manager.properties_changed.is_connected(_on_properties_changed):
		_property_manager.properties_changed.connect(_on_properties_changed)

	# Desenha fundo de areia e mar atrás do TileMapLayer
	var backdrop: Node2D = get_node_or_null("Backdrop") as Node2D
	if backdrop == null:
		backdrop = _MapBackdrop.new(self)
		backdrop.name = "Backdrop"
		backdrop.z_index = -1
		add_child(backdrop)

	# Desenha overlay em um filho acima do TileMapLayer
	var overlay: Node2D = get_node_or_null("Overlay") as Node2D
	if overlay == null:
		overlay = _MapOverlay.new(self)
		overlay.name = "Overlay"
		overlay.z_index = 2
		add_child(overlay)

	redraw_all()


func redraw_all() -> void:
	if tile_map_layer == null or _chunk_manager == null:
		return
	tile_map_layer.clear()

	# Renderiza EXCLUSIVAMENTE chunks desbloqueadas (chunks bloqueadas ficam ocultas!)
	for chunk in _chunk_manager.get_unlocked_chunks():
		_paint_chunk(chunk)

	request_overlay_redraw()


func _paint_chunk(chunk: ChunkData) -> void:
	for cell in chunk.cells:
		if cell == null:
			continue
		var atlas: Vector2i = TilesetBuilder.get_atlas_coords(cell.type, cell.road_mask, cell.visual_variant)
		tile_map_layer.set_cell(cell.world_pos, TilesetBuilder.SOURCE_ID, atlas)


## Repinta uma única célula (ex.: terreno vazio que virou casa ou casa demolida).
func refresh_cell(cell: CellData) -> void:
	if tile_map_layer == null or cell == null or _chunk_manager == null:
		return
	if _chunk_manager.is_world_cell_unlocked(cell.world_pos):
		var atlas: Vector2i = TilesetBuilder.get_atlas_coords(cell.type, cell.road_mask, cell.visual_variant)
		tile_map_layer.set_cell(cell.world_pos, TilesetBuilder.SOURCE_ID, atlas)
	request_overlay_redraw()


func request_overlay_redraw() -> void:
	var backdrop: Node2D = get_node_or_null("Backdrop") as Node2D
	if backdrop != null:
		backdrop.queue_redraw()
	var overlay: Node2D = get_node_or_null("Overlay") as Node2D
	if overlay != null:
		overlay.queue_redraw()


func world_pos_to_pixel_center(world_pos: Vector2i) -> Vector2:
	return Vector2((world_pos.x + 0.5) * tile_size, (world_pos.y + 0.5) * tile_size)


func pixel_to_world_pos(world_pixel: Vector2) -> Vector2i:
	return tile_map_layer.local_to_map(tile_map_layer.to_local(world_pixel))


func set_hovered_pixel(world_pixel: Vector2) -> void:
	if _chunk_manager == null:
		return
	var wp: Vector2i = pixel_to_world_pos(world_pixel)
	if not _chunk_manager.is_world_cell_unlocked(wp):
		wp = Vector2i(999999, 999999)
	if wp != _hovered_world_pos:
		_hovered_world_pos = wp
		request_overlay_redraw()


func clear_hover() -> void:
	if _hovered_world_pos != Vector2i(999999, 999999):
		_hovered_world_pos = Vector2i(999999, 999999)
		request_overlay_redraw()


func handle_click_at_pixel(world_pixel: Vector2) -> void:
	if _chunk_manager == null:
		return
	var wp: Vector2i = pixel_to_world_pos(world_pixel)
	if not _chunk_manager.is_world_cell_unlocked(wp):
		var locked_cell: CellData = _chunk_manager.get_cell_at_world(wp)
		if locked_cell != null:
			var locked_chunk: ChunkData = _chunk_manager.get_chunk_by_id(locked_cell.chunk_id)
			if locked_chunk != null and _chunk_manager.get_unlockable_frontier_chunks().has(locked_chunk):
				clear_selection()
				locked_frontier_chunk_clicked.emit(locked_chunk)
				return
		clear_selection()
		empty_space_clicked.emit()
		return

	var cell: CellData = _chunk_manager.get_cell_at_world(wp)
	if cell == null:
		clear_selection()
		empty_space_clicked.emit()
		return

	_selected_world_pos = wp
	_has_selection = true
	var prop: PropertyData = _property_manager.get_property_by_id(cell.property_id) if cell.has_property() else null
	request_overlay_redraw()
	cell_clicked.emit(cell, prop)


func select_property(prop: PropertyData) -> void:
	if prop == null:
		return
	_selected_world_pos = prop.world_pos
	_has_selection = true
	var cell: CellData = _chunk_manager.get_cell_at_world(prop.world_pos)
	request_overlay_redraw()
	if cell != null:
		cell_clicked.emit(cell, prop)


func clear_selection() -> void:
	if _has_selection:
		_has_selection = false
		_selected_world_pos = Vector2i(999999, 999999)
		request_overlay_redraw()


func _draw_overlay_on(canvas: Node2D) -> void:
	if _chunk_manager == null:
		return

	var unlocked: Array[ChunkData] = _chunk_manager.get_unlocked_chunks()
	var unlocked_coords: Dictionary = {}
	for chunk in unlocked:
		unlocked_coords[chunk.grid_pos] = true

	# 1. Sobreposição de células (avenidas duplas, propriedades, prédios especiais + range, hover, seleção)
	for chunk in unlocked:
		for cell in chunk.cells:
			if cell == null:
				continue
			if cell.type == CellData.CellType.ROAD:
				_draw_avenue_bridges(canvas, cell)
			if cell.is_special_building():
				if cell.special_size == 2 and cell.world_pos != cell.special_origin:
					continue
				var span: int = cell.special_size
				var is_active_special: bool = false
				for sy in range(span):
					for sx in range(span):
						var sp_pos: Vector2i = cell.world_pos + Vector2i(sx, sy)
						if sp_pos == _hovered_world_pos or (_has_selection and sp_pos == _selected_world_pos):
							is_active_special = true
				var radius: int = 2 if span == 2 else 1
				var range_rect: Rect2 = Rect2(
					Vector2((cell.world_pos.x - radius) * tile_size, (cell.world_pos.y - radius) * tile_size),
					Vector2((span + radius * 2) * tile_size, (span + radius * 2) * tile_size)
				)
				var r_col: Color = _get_special_color(cell.type)
				if span == 2:
					var b_rect: Rect2 = Rect2(
						Vector2(cell.world_pos.x * tile_size + 4.0, cell.world_pos.y * tile_size + 4.0),
						Vector2(span * tile_size - 8.0, span * tile_size - 8.0)
					)
					canvas.draw_rect(b_rect, Color(r_col.r, r_col.g, r_col.b, 0.25), true)
					canvas.draw_rect(b_rect, r_col, false, 3.0)
				var fill_alpha: float = 0.20 if is_active_special else 0.07
				var line_alpha: float = 0.90 if is_active_special else 0.38
				canvas.draw_rect(range_rect, Color(r_col.r, r_col.g, r_col.b, fill_alpha), true)
				canvas.draw_rect(range_rect, Color(r_col.r, r_col.g, r_col.b, line_alpha), false, 2.5 if is_active_special else 1.2)
			if cell.type == CellData.CellType.WATER:
				_draw_water_sand_border(canvas, cell)
			var prop: PropertyData = _property_manager.get_property_by_id(cell.property_id) if cell.has_property() else null
			var is_hov: bool = (cell.world_pos == _hovered_world_pos)
			var is_sel: bool = _has_selection and (cell.world_pos == _selected_world_pos)
			if prop != null or is_hov or is_sel:
				Cell.draw_cell_overlay(canvas, cell, prop, tile_size, is_hov, is_sel)

	# 2. Nome da região centralizado quando o zoom estiver <= 70%
	for chunk in unlocked:
		var origin_px: Vector2 = Vector2(chunk.get_origin_cell().x * tile_size, chunk.get_origin_cell().y * tile_size)
		var size_px: Vector2 = Vector2(chunk.cols * tile_size, chunk.rows * tile_size)
		var crect: Rect2 = Rect2(origin_px, size_px)

		# Nome da região centralizado quando o zoom estiver afastado
		var cam: Camera2D = get_viewport().get_camera_2d()
		var cur_zoom: float = cam.zoom.x if cam != null else 1.0
		if _font != null and cur_zoom <= 0.701:
			var region_name: String = chunk.display_name
			var sep_idx: int = region_name.find("·")
			if sep_idx != -1:
				region_name = region_name.substr(sep_idx + 1).strip_edges()
			var center_c: Vector2 = crect.get_center()
			var box_w: float = minf(size_px.x - 16.0, 240.0)
			var box_rect: Rect2 = Rect2(Vector2(center_c.x - box_w * 0.5, center_c.y - 16.0), Vector2(box_w, 32.0))
			canvas.draw_rect(box_rect, Color(0.07, 0.09, 0.13, 0.78), true)
			canvas.draw_rect(box_rect, Color(0.95, 0.78, 0.34, 0.65), false, 1.5)
			canvas.draw_string(_font, Vector2(box_rect.position.x + 6.0, center_c.y + 5.0), region_name, HORIZONTAL_ALIGNMENT_CENTER, box_w - 12.0, 15, Color(0.96, 0.90, 0.70, 0.96))

	# 3. Chunks adjacentes bloqueadas (fronteira): mostra que existem e podem ser desbloqueadas
	for f_chunk in _chunk_manager.get_unlockable_frontier_chunks():
		var f_origin: Vector2 = Vector2(f_chunk.get_origin_cell().x * tile_size, f_chunk.get_origin_cell().y * tile_size)
		var f_size: Vector2 = Vector2(f_chunk.cols * tile_size, f_chunk.rows * tile_size)
		var f_rect: Rect2 = Rect2(f_origin, f_size)
		canvas.draw_rect(f_rect, Color(0.08, 0.11, 0.16, 0.65), true)
		canvas.draw_rect(f_rect.grow(-2.0), Color(0.95, 0.78, 0.34, 0.45), false, 2.0)
		if _font != null:
			var center_p: Vector2 = f_rect.get_center()
			var title_txt: String = "SETOR %02d · BLOQUEADO" % (f_chunk.chunk_id + 1)
			var hint_txt: String = "Clique para ver requisitos"
			canvas.draw_string(_font, Vector2(f_origin.x + 12.0, center_p.y - 6.0), title_txt, HORIZONTAL_ALIGNMENT_CENTER, f_size.x - 24.0, 14, Color(0.95, 0.82, 0.42, 0.95))
			canvas.draw_string(_font, Vector2(f_origin.x + 12.0, center_p.y + 14.0), hint_txt, HORIZONTAL_ALIGNMENT_CENTER, f_size.x - 24.0, 11, Color(0.75, 0.80, 0.88, 0.85))


func _on_world_rebuilt() -> void:
	clear_selection()
	redraw_all()


func _on_chunk_unlocked(chunk: ChunkData) -> void:
	_paint_chunk(chunk)
	request_overlay_redraw()


func _on_property_updated(_prop: PropertyData) -> void:
	request_overlay_redraw()


func _on_properties_changed() -> void:
	request_overlay_redraw()


func _get_special_color(cell_type: CellData.CellType) -> Color:
	match cell_type:
		CellData.CellType.POLICE:
			return Color(0.28, 0.56, 0.96)
		CellData.CellType.HOSPITAL:
			return Color(0.92, 0.30, 0.34)
		CellData.CellType.FIRE_STATION:
			return Color(0.96, 0.56, 0.18)
		CellData.CellType.CEMETERY:
			return Color(0.62, 0.72, 0.64)
	return Color(0.8, 0.8, 0.8)


## Nó filho leve responsável exclusivamente por desenhar o overlay acima do TileMapLayer.
func _draw_avenue_bridges(canvas: Node2D, cell: CellData) -> void:
	var asphalt: Color = Color(0.24, 0.26, 0.29)
	var margin: float = maxf(6.0, round(float(tile_size) * 0.14))

	# Avenida vertical dupla (duas faixas lado a lado no eixo N-S, apenas pista)
	var east_cell: CellData = _chunk_manager.get_cell_at_world(cell.world_pos + Vector2i(1, 0))
	if east_cell != null and east_cell.type == CellData.CellType.ROAD and _chunk_manager.is_world_cell_unlocked(east_cell.world_pos):
		var both_ns: bool = ((cell.road_mask & (CellData.DIR_NORTH | CellData.DIR_SOUTH)) != 0) and ((east_cell.road_mask & (CellData.DIR_NORTH | CellData.DIR_SOUTH)) != 0)
		if both_ns:
			var bx: float = (cell.world_pos.x + 1) * tile_size - margin
			var by: float = cell.world_pos.y * tile_size + margin
			var bridge_v: Rect2 = Rect2(Vector2(bx, by), Vector2(margin * 2.0, tile_size - margin * 2.0))
			canvas.draw_rect(bridge_v, asphalt, true)

	# Avenida horizontal dupla (duas faixas empilhadas no eixo L-O, apenas pista)
	var south_cell: CellData = _chunk_manager.get_cell_at_world(cell.world_pos + Vector2i(0, 1))
	if south_cell != null and south_cell.type == CellData.CellType.ROAD and _chunk_manager.is_world_cell_unlocked(south_cell.world_pos):
		var both_ew: bool = ((cell.road_mask & (CellData.DIR_EAST | CellData.DIR_WEST)) != 0) and ((south_cell.road_mask & (CellData.DIR_EAST | CellData.DIR_WEST)) != 0)
		if both_ew:
			var bx2: float = cell.world_pos.x * tile_size + margin
			var by2: float = (cell.world_pos.y + 1) * tile_size - margin
			var bridge_h: Rect2 = Rect2(Vector2(bx2, by2), Vector2(tile_size - margin * 2.0, margin * 2.0))
			canvas.draw_rect(bridge_h, asphalt, true)


func _draw_water_sand_border(canvas: Node2D, cell: CellData) -> void:
	var sand: Color = Color(0.84, 0.76, 0.57, 0.92)
	var x0: float = cell.world_pos.x * tile_size
	var y0: float = cell.world_pos.y * tile_size
	var s: float = float(tile_size)
	var w: float = 5.0

	var n: CellData = _chunk_manager.get_cell_at_world(cell.world_pos + Vector2i(0, -1))
	var e: CellData = _chunk_manager.get_cell_at_world(cell.world_pos + Vector2i(1, 0))
	var so: CellData = _chunk_manager.get_cell_at_world(cell.world_pos + Vector2i(0, 1))
	var we: CellData = _chunk_manager.get_cell_at_world(cell.world_pos + Vector2i(-1, 0))

	if n == null or n.type != CellData.CellType.WATER:
		canvas.draw_rect(Rect2(Vector2(x0, y0), Vector2(s, w)), sand, true)
	if so == null or so.type != CellData.CellType.WATER:
		canvas.draw_rect(Rect2(Vector2(x0, y0 + s - w), Vector2(s, w)), sand, true)
	if we == null or we.type != CellData.CellType.WATER:
		canvas.draw_rect(Rect2(Vector2(x0, y0), Vector2(w, s)), sand, true)
	if e == null or e.type != CellData.CellType.WATER:
		canvas.draw_rect(Rect2(Vector2(x0 + s - w, y0), Vector2(w, s)), sand, true)


func _draw_backdrop_on(canvas: Node2D) -> void:
	if _chunk_manager == null or _chunk_manager.chunks.is_empty():
		return
	var min_x: int = 999999
	var min_y: int = 999999
	var max_x: int = -999999
	var max_y: int = -999999
	for ch in _chunk_manager.chunks:
		var o: Vector2i = ch.get_origin_cell()
		min_x = mini(min_x, o.x)
		min_y = mini(min_y, o.y)
		max_x = maxi(max_x, o.x + ch.cols)
		max_y = maxi(max_y, o.y + ch.rows)

	var world_rect: Rect2 = Rect2(
		Vector2(min_x * tile_size, min_y * tile_size),
		Vector2((max_x - min_x) * tile_size, (max_y - min_y) * tile_size)
	)
	var beach_rect: Rect2 = world_rect.grow(52.0)
	canvas.draw_rect(beach_rect.grow(6.0), Color(0.42, 0.72, 0.84, 0.55), true)
	canvas.draw_rect(beach_rect, Color(0.85, 0.77, 0.58), true)
	canvas.draw_rect(world_rect, Color(0.14, 0.17, 0.21, 0.92), true)


class _MapOverlay extends Node2D:
	var _owner_map: MapManager

	func _init(owner_map: MapManager) -> void:
		_owner_map = owner_map

	func _draw() -> void:
		if _owner_map != null:
			_owner_map._draw_overlay_on(self)


class _MapBackdrop extends Node2D:
	var _owner_map: MapManager

	func _init(owner_map: MapManager) -> void:
		_owner_map = owner_map

	func _draw() -> void:
		if _owner_map != null:
			_owner_map._draw_backdrop_on(self)
