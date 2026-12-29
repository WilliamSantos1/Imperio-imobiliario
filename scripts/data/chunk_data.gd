class_name ChunkData
extends Resource
## Representa uma região (chunk) independente do mapa com grade de células e portas de estrada.

enum ValueTier {
	LOW_INCOME,
	MIDDLE_CLASS,
	HIGH_CLASS,
}

@export var chunk_id: int = 0
@export var display_name: String = "Setor 01"
@export var grid_pos: Vector2i = Vector2i.ZERO
@export var cols: int = 5
@export var rows: int = 4
@export var unlocked: bool = false
@export var tier: int = 0
@export var value_tier: ValueTier = ValueTier.LOW_INCOME
@export var unlock_objective_id: String = ""

## Portas obrigatórias de pista por direção: "N", "E", "S", "W" -> Array[int] (índice na borda).
var edge_ports: Dictionary = {
	"N": [],
	"E": [],
	"S": [],
	"W": [],
}

## Lista linearizada de CellData (índice = y * cols + x).
var cells: Array[CellData] = []


func get_origin_cell() -> Vector2i:
	return Vector2i(grid_pos.x * cols, grid_pos.y * rows)


func is_valid_local(local_pos: Vector2i) -> bool:
	return local_pos.x >= 0 and local_pos.x < cols and local_pos.y >= 0 and local_pos.y < rows


func get_cell(local_pos: Vector2i) -> CellData:
	if not is_valid_local(local_pos):
		return null
	var idx: int = local_pos.y * cols + local_pos.x
	if idx < 0 or idx >= cells.size():
		return null
	return cells[idx]


func set_cell(local_pos: Vector2i, cell: CellData) -> void:
	if not is_valid_local(local_pos):
		return
	var idx: int = local_pos.y * cols + local_pos.x
	if cells.size() < cols * rows:
		cells.resize(cols * rows)
	cells[idx] = cell


func add_edge_port(dir_key: String, edge_index: int) -> void:
	if not edge_ports.has(dir_key):
		edge_ports[dir_key] = []
	var arr: Array = edge_ports[dir_key]
	if not arr.has(edge_index):
		arr.append(edge_index)
		arr.sort()


func has_edge_port(dir_key: String, edge_index: int) -> bool:
	if not edge_ports.has(dir_key):
		return false
	var arr: Array = edge_ports[dir_key]
	return arr.has(edge_index)


func get_all_port_local_positions() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x_val in edge_ports.get("N", []):
		var x: int = int(x_val)
		var pos_n: Vector2i = Vector2i(x, 0)
		if not result.has(pos_n):
			result.append(pos_n)
	for x_val in edge_ports.get("S", []):
		var x: int = int(x_val)
		var pos_s: Vector2i = Vector2i(x, rows - 1)
		if not result.has(pos_s):
			result.append(pos_s)
	for y_val in edge_ports.get("W", []):
		var y: int = int(y_val)
		var pos_w: Vector2i = Vector2i(0, y)
		if not result.has(pos_w):
			result.append(pos_w)
	for y_val in edge_ports.get("E", []):
		var y: int = int(y_val)
		var pos_e: Vector2i = Vector2i(cols - 1, y)
		if not result.has(pos_e):
			result.append(pos_e)
	return result


func is_border_local(local_pos: Vector2i) -> bool:
	return local_pos.x == 0 or local_pos.x == cols - 1 or local_pos.y == 0 or local_pos.y == rows - 1


func is_port_local(local_pos: Vector2i) -> bool:
	if local_pos.y == 0 and has_edge_port("N", local_pos.x):
		return true
	if local_pos.y == rows - 1 and has_edge_port("S", local_pos.x):
		return true
	if local_pos.x == 0 and has_edge_port("W", local_pos.y):
		return true
	if local_pos.x == cols - 1 and has_edge_port("E", local_pos.y):
		return true
	return false


func get_value_tier_label() -> String:
	match value_tier:
		ValueTier.LOW_INCOME:
			return "Baixa Renda"
		ValueTier.MIDDLE_CLASS:
			return "Classe Média"
		ValueTier.HIGH_CLASS:
			return "Classe Alta"
	return "Classe Média"


func get_value_multiplier() -> float:
	match value_tier:
		ValueTier.LOW_INCOME:
			return 0.85
		ValueTier.MIDDLE_CLASS:
			return 1.00
		ValueTier.HIGH_CLASS:
			return 1.35
	return 1.00


func to_dict() -> Dictionary:
	var serialized_cells: Array = []
	for cell in cells:
		if cell != null:
			serialized_cells.append(cell.to_dict())
	return {
		"chunk_id": chunk_id,
		"display_name": display_name,
		"gx": grid_pos.x,
		"gy": grid_pos.y,
		"cols": cols,
		"rows": rows,
		"unlocked": unlocked,
		"tier": tier,
		"value_tier": int(value_tier),
		"unlock_objective_id": unlock_objective_id,
		"edge_ports": {
			"N": edge_ports.get("N", []).duplicate(),
			"E": edge_ports.get("E", []).duplicate(),
			"S": edge_ports.get("S", []).duplicate(),
			"W": edge_ports.get("W", []).duplicate(),
		},
		"cells": serialized_cells,
	}


static func from_dict(data: Dictionary) -> ChunkData:
	var chunk: ChunkData = ChunkData.new()
	chunk.chunk_id = int(data.get("chunk_id", 0))
	chunk.display_name = String(data.get("display_name", "Setor"))
	chunk.grid_pos = Vector2i(int(data.get("gx", 0)), int(data.get("gy", 0)))
	chunk.cols = int(data.get("cols", 5))
	chunk.rows = int(data.get("rows", 4))
	chunk.unlocked = bool(data.get("unlocked", false))
	chunk.tier = int(data.get("tier", absi(chunk.grid_pos.x) + absi(chunk.grid_pos.y)))
	chunk.value_tier = int(data.get("value_tier", 0)) as ValueTier
	chunk.unlock_objective_id = String(data.get("unlock_objective_id", ""))

	var ports_raw: Variant = data.get("edge_ports", {})
	chunk.edge_ports = {"N": [], "E": [], "S": [], "W": []}
	if typeof(ports_raw) == TYPE_DICTIONARY:
		var ports_dict: Dictionary = ports_raw
		for dir_key in ["N", "E", "S", "W"]:
			var arr: Array = []
			var raw_list: Variant = ports_dict.get(dir_key, [])
			if typeof(raw_list) == TYPE_ARRAY:
				for item in raw_list:
					arr.append(int(item))
			chunk.edge_ports[dir_key] = arr

	chunk.cells = []
	var cells_raw: Variant = data.get("cells", [])
	if typeof(cells_raw) == TYPE_ARRAY:
		for item in cells_raw:
			if typeof(item) == TYPE_DICTIONARY:
				chunk.cells.append(CellData.from_dict(item))
	return chunk
