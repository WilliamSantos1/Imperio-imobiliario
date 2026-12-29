class_name PropertyData
extends Resource
## Dados individuais de uma propriedade (casa ou terreno vazio) no mapa.

enum OwnershipState {
	AVAILABLE,
	OWNED,
}

enum OccupancyState {
	AVAILABLE_FOR_SALE,
	VACANT,
	RENTED,
}

@export var property_id: String = ""
@export var display_name: String = "Propriedade"
@export var property_type_id: String = "house"
@export var chunk_id: int = 0
@export var region_name: String = ""
@export var local_pos: Vector2i = Vector2i.ZERO
@export var world_pos: Vector2i = Vector2i.ZERO

## Valor final calculado: base do tipo x renda da chunk x prédios especiais.
@export var price: int = 12000
@export var monthly_rent: int = 2000
## Valor efetivamente pago na compra pelo jogador (base do valor de revenda com perda).
@export var purchase_price: int = 0
## Valor base do tipo no momento da avaliação, antes dos fatores externos.
@export var base_price: int = 0
@export var base_rent: int = 0
## Quantidade de prédios especiais que valorizam este lote.
@export var adjacent_special_buildings: int = 0
@export var special_bonus_pct: float = 0.0
@export var owner: String = ""
@export var ownership_state: OwnershipState = OwnershipState.AVAILABLE
@export var occupancy_state: OccupancyState = OccupancyState.AVAILABLE_FOR_SALE
@export var rent_chance_when_vacant: float = 0.75
@export var vacate_chance_when_rented: float = 0.15

@export var purchased_on_month_index: int = -1
@export var months_owned: int = 0
@export var total_earned: int = 0


func is_owned_by_player() -> bool:
	return ownership_state == OwnershipState.OWNED and owner == "player"


## Valor pago que serve de base para a revenda (fallback: valor de mercado para saves antigos).
func get_paid_value() -> int:
	return purchase_price if purchase_price > 0 else price


func is_for_sale() -> bool:
	return ownership_state == OwnershipState.AVAILABLE


func is_empty_lot() -> bool:
	return property_type_id == "empty_lot"


func is_rented() -> bool:
	return is_owned_by_player() and occupancy_state == OccupancyState.RENTED


func get_status_label() -> String:
	if is_for_sale():
		return "Disponível para compra"
	match occupancy_state:
		OccupancyState.RENTED:
			return "Alugada"
		OccupancyState.VACANT:
			return "Desocupada"
	return "Indisponível"


func get_type_label() -> String:
	match property_type_id:
		"house_terrea":
			return "Casa Térrea"
		"house_sobrado":
			return "Sobrado"
		"house_moderna":
			return "Casa Moderna"
		"house_tijolo":
			return "Casa de Tijolo"
		"house":
			return "Casa"
		"empty_lot":
			return "Terreno Vazio"
	return property_type_id.capitalize()


func to_dict() -> Dictionary:
	return {
		"property_id": property_id,
		"display_name": display_name,
		"property_type_id": property_type_id,
		"chunk_id": chunk_id,
		"region_name": region_name,
		"lx": local_pos.x,
		"ly": local_pos.y,
		"wx": world_pos.x,
		"wy": world_pos.y,
		"price": price,
		"monthly_rent": monthly_rent,
		"purchase_price": purchase_price,
		"base_price": base_price,
		"base_rent": base_rent,
		"adjacent_special_buildings": adjacent_special_buildings,
		"special_bonus_pct": special_bonus_pct,
		"owner": owner,
		"ownership_state": int(ownership_state),
		"occupancy_state": int(occupancy_state),
		"rent_chance_when_vacant": rent_chance_when_vacant,
		"vacate_chance_when_rented": vacate_chance_when_rented,
		"purchased_on_month_index": purchased_on_month_index,
		"months_owned": months_owned,
		"total_earned": total_earned,
	}


static func from_dict(data: Dictionary) -> PropertyData:
	var prop: PropertyData = PropertyData.new()
	prop.property_id = String(data.get("property_id", ""))
	prop.display_name = String(data.get("display_name", "Propriedade"))
	prop.property_type_id = String(data.get("property_type_id", "house"))
	prop.chunk_id = int(data.get("chunk_id", 0))
	prop.region_name = String(data.get("region_name", ""))
	prop.local_pos = Vector2i(int(data.get("lx", 0)), int(data.get("ly", 0)))
	prop.world_pos = Vector2i(int(data.get("wx", 0)), int(data.get("wy", 0)))
	prop.price = int(data.get("price", 0))
	prop.monthly_rent = int(data.get("monthly_rent", 0))
	prop.purchase_price = int(data.get("purchase_price", 0))
	prop.base_price = int(data.get("base_price", prop.price))
	prop.base_rent = int(data.get("base_rent", prop.monthly_rent))
	prop.adjacent_special_buildings = int(data.get("adjacent_special_buildings", 0))
	prop.special_bonus_pct = float(data.get("special_bonus_pct", 0.0))
	prop.owner = String(data.get("owner", ""))
	prop.ownership_state = int(data.get("ownership_state", 0)) as OwnershipState
	prop.occupancy_state = int(data.get("occupancy_state", 0)) as OccupancyState
	prop.rent_chance_when_vacant = float(data.get("rent_chance_when_vacant", 0.75))
	prop.vacate_chance_when_rented = float(data.get("vacate_chance_when_rented", 0.15))
	prop.purchased_on_month_index = int(data.get("purchased_on_month_index", -1))
	prop.months_owned = int(data.get("months_owned", 0))
	prop.total_earned = int(data.get("total_earned", 0))
	return prop
