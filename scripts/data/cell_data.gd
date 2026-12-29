class_name CellData
extends Resource
## Dados estruturais de uma célula dentro de uma chunk.

enum CellType {
	EMPTY,
	GRASS,
	WATER,
	ROAD,
	HOUSE,
	POLICE,
	HOSPITAL,
	FIRE_STATION,
	CEMETERY,
}

## Bitmask para conexão visual de pistas (Norte, Leste, Sul, Oeste).
const DIR_NORTH: int = 1
const DIR_EAST: int = 2
const DIR_SOUTH: int = 4
const DIR_WEST: int = 8

@export var type: CellType = CellType.GRASS
@export var local_pos: Vector2i = Vector2i.ZERO
@export var world_pos: Vector2i = Vector2i.ZERO
@export var chunk_id: int = -1
@export var road_mask: int = 0
@export var visual_variant: int = 0
@export var property_id: String = ""
@export var street_name: String = ""
@export var special_size: int = 1
@export var special_origin: Vector2i = Vector2i.ZERO


static func type_to_string(cell_type: CellType) -> String:
	match cell_type:
		CellType.EMPTY:
			return "EMPTY"
		CellType.GRASS:
			return "GRASS"
		CellType.WATER:
			return "WATER"
		CellType.ROAD:
			return "ROAD"
		CellType.HOUSE:
			return "HOUSE"
		CellType.POLICE:
			return "POLICE"
		CellType.HOSPITAL:
			return "HOSPITAL"
		CellType.FIRE_STATION:
			return "FIRE_STATION"
		CellType.CEMETERY:
			return "CEMETERY"
	return "GRASS"


static func string_to_type(value: String) -> CellType:
	match value:
		"EMPTY":
			return CellType.EMPTY
		"GRASS":
			return CellType.GRASS
		"WATER":
			return CellType.WATER
		"ROAD":
			return CellType.ROAD
		"HOUSE":
			return CellType.HOUSE
		"POLICE":
			return CellType.POLICE
		"HOSPITAL":
			return CellType.HOSPITAL
		"FIRE_STATION":
			return CellType.FIRE_STATION
		"CEMETERY":
			return CellType.CEMETERY
	return CellType.GRASS


static func type_display_name(cell_type: CellType) -> String:
	match cell_type:
		CellType.EMPTY:
			return "Terreno Vazio"
		CellType.GRASS:
			return "Área Verde"
		CellType.WATER:
			return "Água"
		CellType.ROAD:
			return "Via Urbana"
		CellType.HOUSE:
			return "Casa"
		CellType.POLICE:
			return "Delegacia de Polícia"
		CellType.HOSPITAL:
			return "Hospital"
		CellType.FIRE_STATION:
			return "Corpo de Bombeiros"
		CellType.CEMETERY:
			return "Cemitério"
	return "Desconhecido"


func is_special_building() -> bool:
	return type == CellType.POLICE or type == CellType.HOSPITAL or type == CellType.FIRE_STATION or type == CellType.CEMETERY


func is_buyable_type() -> bool:
	return type == CellType.EMPTY or type == CellType.HOUSE


func has_property() -> bool:
	return not property_id.is_empty()


func to_dict() -> Dictionary:
	return {
		"type": type_to_string(type),
		"lx": local_pos.x,
		"ly": local_pos.y,
		"wx": world_pos.x,
		"wy": world_pos.y,
		"chunk_id": chunk_id,
		"road_mask": road_mask,
		"variant": visual_variant,
		"property_id": property_id,
		"street_name": street_name,
		"special_size": special_size,
		"sox": special_origin.x,
		"soy": special_origin.y,
	}


static func from_dict(data: Dictionary) -> CellData:
	var cell: CellData = CellData.new()
	cell.type = string_to_type(String(data.get("type", "GRASS")))
	cell.local_pos = Vector2i(int(data.get("lx", 0)), int(data.get("ly", 0)))
	cell.world_pos = Vector2i(int(data.get("wx", 0)), int(data.get("wy", 0)))
	cell.chunk_id = int(data.get("chunk_id", -1))
	cell.road_mask = int(data.get("road_mask", 0))
	cell.visual_variant = int(data.get("variant", 0))
	cell.property_id = String(data.get("property_id", ""))
	cell.street_name = String(data.get("street_name", ""))
	cell.special_size = int(data.get("special_size", 1))
	cell.special_origin = Vector2i(int(data.get("sox", cell.world_pos.x)), int(data.get("soy", cell.world_pos.y)))
	return cell
