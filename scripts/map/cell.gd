class_name Cell
extends RefCounted
## Utilitários de representação visual e interação de células no mapa.

const COLOR_AVAILABLE: Color = Color(0.97, 0.84, 0.34, 0.80)
const COLOR_OWNED_RENTED: Color = Color(0.27, 0.80, 0.42, 0.95)
const COLOR_OWNED_VACANT: Color = Color(0.96, 0.65, 0.14, 0.95)
const COLOR_HOVER: Color = Color(1.0, 1.0, 1.0, 0.85)
const COLOR_SELECTED: Color = Color(0.32, 0.82, 1.0, 1.0)


static func is_interactive(cell_data: CellData) -> bool:
	if cell_data == null:
		return false
	return cell_data.is_buyable_type() and cell_data.has_property()


static func draw_cell_overlay(
	canvas: CanvasItem,
	cell_data: CellData,
	prop_data: PropertyData,
	tile_size: int,
	is_hovered: bool,
	is_selected: bool
) -> void:
	var rect: Rect2 = Rect2(
		Vector2(cell_data.world_pos.x * tile_size, cell_data.world_pos.y * tile_size),
		Vector2(tile_size, tile_size)
	)
	var inner: Rect2 = rect.grow(-3.0)

	if prop_data != null:
		if prop_data.is_owned_by_player():
			var border_col: Color = COLOR_OWNED_RENTED if prop_data.is_rented() else COLOR_OWNED_VACANT
			canvas.draw_rect(inner, Color(border_col.r, border_col.g, border_col.b, 0.16), true)
			canvas.draw_rect(inner, border_col, false, 3.0)

			# Distintivo circular de ocupação no canto superior direito
			var badge_center: Vector2 = Vector2(rect.end.x - 12.0, rect.position.y + 12.0)
			canvas.draw_circle(badge_center, 7.5, Color(0.08, 0.10, 0.13, 0.90))
			canvas.draw_circle(badge_center, 5.2, border_col)
		else:
			# Propriedade à venda: etiqueta discreta no canto (sem borda tracejada)
			var tag_rect: Rect2 = Rect2(Vector2(rect.position.x + 5.0, rect.position.y + 5.0), Vector2(18.0, 12.0))
			canvas.draw_rect(tag_rect, Color(0.10, 0.12, 0.16, 0.85), true)
			canvas.draw_rect(tag_rect, COLOR_AVAILABLE, false, 1.0)
			canvas.draw_circle(tag_rect.get_center(), 2.3, COLOR_AVAILABLE)

	if is_hovered and not is_selected:
		canvas.draw_rect(rect.grow(-1.5), COLOR_HOVER, false, 2.0)
	if is_selected:
		canvas.draw_rect(rect.grow(-1.0), Color(COLOR_SELECTED.r, COLOR_SELECTED.g, COLOR_SELECTED.b, 0.14), true)
		canvas.draw_rect(rect.grow(-1.0), COLOR_SELECTED, false, 3.5)


static func _draw_dashed_rect(
	canvas: CanvasItem,
	rect: Rect2,
	color: Color,
	width: float,
	dash_len: float,
	gap_len: float
) -> void:
	var p1: Vector2 = rect.position
	var p2: Vector2 = Vector2(rect.end.x, rect.position.y)
	var p3: Vector2 = rect.end
	var p4: Vector2 = Vector2(rect.position.x, rect.end.y)
	_draw_dashed_line(canvas, p1, p2, color, width, dash_len, gap_len)
	_draw_dashed_line(canvas, p2, p3, color, width, dash_len, gap_len)
	_draw_dashed_line(canvas, p3, p4, color, width, dash_len, gap_len)
	_draw_dashed_line(canvas, p4, p1, color, width, dash_len, gap_len)


static func _draw_dashed_line(
	canvas: CanvasItem,
	from_p: Vector2,
	to_p: Vector2,
	color: Color,
	width: float,
	dash_len: float,
	gap_len: float
) -> void:
	var diff: Vector2 = to_p - from_p
	var total: float = diff.length()
	if total <= 0.01:
		return
	var dir: Vector2 = diff / total
	var dist: float = 0.0
	while dist < total:
		var seg_end: float = minf(dist + dash_len, total)
		canvas.draw_line(from_p + dir * dist, from_p + dir * seg_end, color, width)
		dist += dash_len + gap_len
