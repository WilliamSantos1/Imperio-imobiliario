class_name PropertyManager
extends Node
## Gerencia criação, catálogo, compra, ocupação e cálculo mensal de aluguel das propriedades.

signal properties_changed()
signal property_updated(prop: PropertyData)
signal property_purchased(prop: PropertyData)
signal property_sold(prop: PropertyData)

var properties: Dictionary = {} # property_id -> PropertyData
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func generate_properties_for_world(chunk_manager: ChunkManager, game_config: GameConfig, world_seed: int, special_bonus_pct: float = 0.20) -> void:
	properties.clear()
	game_config.ensure_defaults()
	_rng.seed = world_seed + 7919

	var counter: int = 1

	for chunk in chunk_manager.chunks:
		for cell in chunk.cells:
			if cell == null or not cell.is_buyable_type():
				continue
			var prop_type_id: String = game_config.resolve_property_type_id(cell.type, cell.visual_variant)
			var pt_cfg: PropertyTypeConfig = game_config.get_property_type(prop_type_id)

			var prop: PropertyData = PropertyData.new()
			prop.property_id = "prop_%04d" % counter
			prop.property_type_id = prop_type_id
			prop.chunk_id = chunk.chunk_id
			prop.region_name = chunk.display_name
			prop.local_pos = cell.local_pos
			prop.world_pos = cell.world_pos
			var street: String = _find_adjacent_street_name(chunk_manager, cell.world_pos)
			var house_num: int = 100 + counter * 12 + _rng.randi_range(0, 9)
			prop.display_name = "%s - %d" % [street, house_num]

			var adj_specials: int = _count_adjacent_special_buildings(chunk_manager, cell.world_pos)
			_apply_value_factors(prop, pt_cfg, chunk, adj_specials, special_bonus_pct)

			prop.owner = ""
			prop.ownership_state = PropertyData.OwnershipState.AVAILABLE
			prop.occupancy_state = PropertyData.OccupancyState.AVAILABLE_FOR_SALE
			prop.rent_chance_when_vacant = pt_cfg.rent_chance_when_vacant
			prop.vacate_chance_when_rented = pt_cfg.vacate_chance_when_rented

			cell.property_id = prop.property_id
			properties[prop.property_id] = prop
			counter += 1

	properties_changed.emit()


## Recalcula preço e aluguel de todas as propriedades a partir dos fatores externos
## (nível de renda da chunk e prédios especiais adjacentes). Também normaliza saves antigos.
func refresh_property_values_from_map(chunk_manager: ChunkManager, game_config: GameConfig, special_bonus_pct: float) -> void:
	game_config.ensure_defaults()
	for key in properties.keys():
		var prop: PropertyData = properties[key] as PropertyData
		if prop == null:
			continue
		var chunk: ChunkData = chunk_manager.get_chunk_by_id(prop.chunk_id)
		var cell: CellData = chunk_manager.get_cell_at_world(prop.world_pos)
		if cell != null and cell.is_buyable_type():
			# Resolve o prefab pela variante visual da célula (migra ids antigos, ex.: "house").
			prop.property_type_id = game_config.resolve_property_type_id(cell.type, cell.visual_variant)
		var pt_cfg: PropertyTypeConfig = game_config.get_property_type(prop.property_type_id)
		var adj_specials: int = _count_adjacent_special_buildings(chunk_manager, prop.world_pos)
		_apply_value_factors(prop, pt_cfg, chunk, adj_specials, special_bonus_pct)
	properties_changed.emit()


## Aplica a regra de preço: valor base fixo do tipo x renda da chunk x bônus dos prédios especiais.
func _apply_value_factors(
	prop: PropertyData,
	pt_cfg: PropertyTypeConfig,
	chunk: ChunkData,
	adj_specials: int,
	special_bonus_pct: float
) -> void:
	prop.base_price = pt_cfg.base_price
	prop.base_rent = pt_cfg.base_rent
	prop.adjacent_special_buildings = maxi(0, adj_specials)
	prop.special_bonus_pct = float(prop.adjacent_special_buildings) * special_bonus_pct
	var chunk_mult: float = chunk.get_value_multiplier() if chunk != null else 1.0
	var total_mult: float = chunk_mult * (1.0 + prop.special_bonus_pct)
	prop.price = int(round(float(pt_cfg.base_price) * total_mult))
	prop.monthly_rent = int(round(float(pt_cfg.base_rent) * total_mult))


func get_property_by_id(property_id: String) -> PropertyData:
	if properties.has(property_id):
		return properties[property_id] as PropertyData
	return null


func get_owned_properties() -> Array[PropertyData]:
	var owned: Array[PropertyData] = []
	for key in properties.keys():
		var prop: PropertyData = properties[key] as PropertyData
		if prop != null and prop.is_owned_by_player():
			owned.append(prop)
	owned.sort_custom(func(a: PropertyData, b: PropertyData) -> bool:
		return a.property_id < b.property_id
	)
	return owned


func get_owned_count() -> int:
	return get_owned_properties().size()


func get_rented_count() -> int:
	var count: int = 0
	for prop in get_owned_properties():
		if prop.is_rented():
			count += 1
	return count


func get_monthly_rent_potential() -> int:
	var total: int = 0
	for prop in get_owned_properties():
		if prop.is_rented():
			total += prop.monthly_rent
	return total


func can_purchase(prop: PropertyData, economy: EconomyManager) -> bool:
	if prop == null:
		return false
	if not prop.is_for_sale():
		return false
	return economy.can_afford(prop.price)


func purchase_property(prop: PropertyData, economy: EconomyManager, current_month_index: int) -> bool:
	if not can_purchase(prop, economy):
		return false
	if not economy.spend(prop.price, "Compra: %s" % prop.display_name):
		return false

	prop.owner = "player"
	prop.ownership_state = PropertyData.OwnershipState.OWNED
	prop.occupancy_state = PropertyData.OccupancyState.VACANT
	prop.purchased_on_month_index = current_month_index
	prop.months_owned = 0

	property_updated.emit(prop)
	property_purchased.emit(prop)
	properties_changed.emit()
	return true


## Vende uma propriedade do jogador pelo valor de mercado atual (prop.price).
## Se estiver alugada, o inquilino sai; o lote volta ao mercado sem histórico de posse.
func sell_property(prop: PropertyData, economy: EconomyManager) -> bool:
	if prop == null or not prop.is_owned_by_player():
		return false
	var sale_price: int = prop.price
	prop.owner = ""
	prop.ownership_state = PropertyData.OwnershipState.AVAILABLE
	prop.occupancy_state = PropertyData.OccupancyState.AVAILABLE_FOR_SALE
	prop.purchased_on_month_index = -1
	prop.months_owned = 0
	prop.total_earned = 0
	economy.add_money(sale_price, "Venda: %s" % prop.display_name, false)
	property_updated.emit(prop)
	property_sold.emit(prop)
	properties_changed.emit()
	return true


## Ação ativa opcional: procura inquilino imediatamente para uma propriedade desocupada.
func try_find_tenant(prop: PropertyData, game_config: GameConfig) -> bool:
	if prop == null or not prop.is_owned_by_player():
		return false
	if prop.occupancy_state != PropertyData.OccupancyState.VACANT:
		return false
	var pt_cfg: PropertyTypeConfig = game_config.get_property_type(prop.property_type_id)
	var success: bool = _rng.randf() <= pt_cfg.active_marketing_rent_chance
	if success:
		prop.occupancy_state = PropertyData.OccupancyState.RENTED
		property_updated.emit(prop)
		properties_changed.emit()
	return success


## Processamento mensal de todas as propriedades do jogador.
## Retorna um resumo detalhado dos aluguéis recebidos e mudanças de ocupação.
func process_monthly_cycle(economy: EconomyManager) -> Dictionary:
	var rent_received: int = 0
	var paid_count: int = 0
	var newly_rented: Array[String] = []
	var newly_vacated: Array[String] = []

	for prop in get_owned_properties():
		prop.months_owned += 1

		# 1. Primeiro paga aluguel quem já estava alugada no mês
		if prop.occupancy_state == PropertyData.OccupancyState.RENTED:
			rent_received += prop.monthly_rent
			prop.total_earned += prop.monthly_rent
			paid_count += 1
			# Pequena chance de saída do inquilino após encerrar o mês
			if _rng.randf() < prop.vacate_chance_when_rented:
				prop.occupancy_state = PropertyData.OccupancyState.VACANT
				newly_vacated.append(prop.display_name)
		elif prop.occupancy_state == PropertyData.OccupancyState.VACANT:
			# Propriedade desocupada tenta ser alugada para o próximo mês
			if _rng.randf() < prop.rent_chance_when_vacant:
				prop.occupancy_state = PropertyData.OccupancyState.RENTED
				newly_rented.append(prop.display_name)

		property_updated.emit(prop)

	if rent_received > 0:
		economy.add_money(rent_received, "Aluguéis do mês (%d)" % paid_count, true)

	properties_changed.emit()
	return {
		"rent_received": rent_received,
		"paid_count": paid_count,
		"newly_rented": newly_rented,
		"newly_vacated": newly_vacated,
	}


func _find_adjacent_street_name(chunk_manager: ChunkManager, world_pos: Vector2i) -> String:
	var offsets: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	for off in offsets:
		var nb: CellData = chunk_manager.get_cell_at_world(world_pos + off)
		if nb != null and nb.type == CellData.CellType.ROAD and not nb.street_name.is_empty():
			return nb.street_name
	return "Rua Principal"


func _count_adjacent_special_buildings(chunk_manager: ChunkManager, world_pos: Vector2i) -> int:
	var seen_origins: Dictionary = {}
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if dx == 0 and dy == 0:
				continue
			var nb: CellData = chunk_manager.get_cell_at_world(world_pos + Vector2i(dx, dy))
			if nb == null or not nb.is_special_building():
				continue
			var max_d: int = maxi(absi(dx), absi(dy))
			if nb.special_size == 2 or max_d <= 1:
				seen_origins[nb.special_origin] = true
	return seen_origins.size()


func serialize_properties() -> Array:
	var arr: Array = []
	var keys: Array = properties.keys()
	keys.sort()
	for k in keys:
		var prop: PropertyData = properties[k] as PropertyData
		if prop != null:
			arr.append(prop.to_dict())
	return arr


func load_from_data(saved_properties: Array) -> void:
	properties.clear()
	for item in saved_properties:
		if typeof(item) == TYPE_DICTIONARY:
			var prop: PropertyData = PropertyData.from_dict(item)
			if not prop.property_id.is_empty():
				properties[prop.property_id] = prop
	properties_changed.emit()
