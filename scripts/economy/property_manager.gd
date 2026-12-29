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
		# Saves antigos (v2 ou anteriores) não guardavam o valor pago: usa o valor de mercado como base.
		if prop.is_owned_by_player() and prop.purchase_price <= 0:
			prop.purchase_price = prop.price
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
	var total_mult: float = _get_lot_value_multiplier(prop, chunk)
	prop.price = int(round(float(pt_cfg.base_price) * total_mult))
	prop.monthly_rent = int(round(float(pt_cfg.base_rent) * total_mult))


## Multiplicador do lote: renda da chunk x bônus dos prédios especiais adjacentes já calculado no imóvel.
func _get_lot_value_multiplier(prop: PropertyData, chunk: ChunkData) -> float:
	var chunk_mult: float = chunk.get_value_multiplier() if chunk != null else 1.0
	return chunk_mult * (1.0 + prop.special_bonus_pct)


## Custo de construção de um prefab neste lote: percentual configurado (80%) do valor de
## mercado do prefab (base x renda da chunk x bônus dos prédios especiais adjacentes).
func get_build_cost(
	prop: PropertyData,
	target_cfg: PropertyTypeConfig,
	chunk: ChunkData,
	game_config: GameConfig
) -> int:
	if prop == null or target_cfg == null or game_config == null:
		return 0
	var pct: float = clampf(game_config.construction_cost_pct, 0.0, 1.0)
	var market_value: int = int(round(float(target_cfg.base_price) * _get_lot_value_multiplier(prop, chunk)))
	return int(round(float(market_value) * pct))


## Aluguel mensal que o prefab terá neste lote depois de construído.
func get_build_rent(prop: PropertyData, target_cfg: PropertyTypeConfig, chunk: ChunkData) -> int:
	if prop == null or target_cfg == null:
		return 0
	return int(round(float(target_cfg.base_rent) * _get_lot_value_multiplier(prop, chunk)))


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
	prop.purchase_price = prop.price
	prop.purchased_on_month_index = current_month_index
	prop.months_owned = 0

	property_updated.emit(prop)
	property_purchased.emit(prop)
	properties_changed.emit()
	return true


## Valor de venda da propriedade: valor efetivamente pago na compra menos a perda configurada (10%).
func get_sale_price(prop: PropertyData, game_config: GameConfig) -> int:
	if prop == null:
		return 0
	return game_config.get_sale_price(prop.get_paid_value())


## Taxa mensal devida por uma propriedade adquirida (percentual do valor de mercado atual).
func get_monthly_tax(prop: PropertyData, game_config: GameConfig) -> int:
	if prop == null or not prop.is_owned_by_player():
		return 0
	return game_config.get_monthly_property_tax(prop.price)


## Vende uma propriedade do jogador pelo valor pago menos a perda configurada (10% menor).
## Se estiver alugada, o inquilino sai; o lote volta ao mercado sem histórico de posse.
func sell_property(prop: PropertyData, economy: EconomyManager, game_config: GameConfig) -> bool:
	if prop == null or not prop.is_owned_by_player():
		return false
	var sale_price: int = get_sale_price(prop, game_config)
	prop.owner = ""
	prop.ownership_state = PropertyData.OwnershipState.AVAILABLE
	prop.occupancy_state = PropertyData.OccupancyState.AVAILABLE_FOR_SALE
	prop.purchase_price = 0
	prop.purchased_on_month_index = -1
	prop.months_owned = 0
	prop.total_earned = 0
	economy.add_money(sale_price, "Venda: %s" % prop.display_name, false)
	property_updated.emit(prop)
	property_sold.emit(prop)
	properties_changed.emit()
	return true


## Constrói um prefab de casa sobre um terreno vazio do jogador.
## Paga 80% do valor de mercado do prefab no lote e transforma célula + propriedade.
## O custo da obra soma-se ao valor pago (base da venda com perda de 10%).
func build_property(
	prop: PropertyData,
	target_cfg: PropertyTypeConfig,
	chunk_manager: ChunkManager,
	economy: EconomyManager,
	game_config: GameConfig,
	special_bonus_pct: float
) -> bool:
	if prop == null or target_cfg == null or chunk_manager == null or economy == null or game_config == null:
		return false
	if not prop.is_owned_by_player() or not prop.is_empty_lot() or target_cfg.house_variant < 0:
		return false
	var chunk: ChunkData = chunk_manager.get_chunk_by_id(prop.chunk_id)
	var cell: CellData = chunk_manager.get_cell_at_world(prop.world_pos)
	if cell == null or cell.type != CellData.CellType.EMPTY:
		return false
	var cost: int = get_build_cost(prop, target_cfg, chunk, game_config)
	if not economy.spend(cost, "Construção: %s (%s)" % [target_cfg.display_name, prop.display_name]):
		return false

	var previous_paid: int = prop.get_paid_value()
	cell.type = CellData.CellType.HOUSE
	cell.visual_variant = target_cfg.house_variant
	prop.property_type_id = target_cfg.type_id
	var adj_specials: int = _count_adjacent_special_buildings(chunk_manager, prop.world_pos)
	_apply_value_factors(prop, target_cfg, chunk, adj_specials, special_bonus_pct)
	prop.purchase_price = previous_paid + cost
	prop.occupancy_state = PropertyData.OccupancyState.VACANT
	prop.rent_chance_when_vacant = target_cfg.rent_chance_when_vacant
	prop.vacate_chance_when_rented = target_cfg.vacate_chance_when_rented

	property_updated.emit(prop)
	properties_changed.emit()
	return true


## Demole a construção de uma propriedade do jogador, convertendo-a em terreno vazio.
## Sem custo nem reembolso: o valor pago acumulado continua sendo a base da venda (90%).
## Se houver inquilino, ele sai.
func demolish_property(
	prop: PropertyData,
	chunk_manager: ChunkManager,
	game_config: GameConfig,
	special_bonus_pct: float
) -> bool:
	if prop == null or chunk_manager == null or game_config == null:
		return false
	if not prop.is_owned_by_player() or prop.is_empty_lot():
		return false
	var chunk: ChunkData = chunk_manager.get_chunk_by_id(prop.chunk_id)
	var cell: CellData = chunk_manager.get_cell_at_world(prop.world_pos)
	if cell == null or cell.type != CellData.CellType.HOUSE:
		return false
	var empty_cfg: PropertyTypeConfig = game_config.get_property_type("empty_lot")
	var adj_specials: int = _count_adjacent_special_buildings(chunk_manager, prop.world_pos)
	cell.type = CellData.CellType.EMPTY
	cell.visual_variant = 0
	prop.property_type_id = empty_cfg.type_id
	_apply_value_factors(prop, empty_cfg, chunk, adj_specials, special_bonus_pct)
	prop.occupancy_state = PropertyData.OccupancyState.VACANT
	prop.rent_chance_when_vacant = empty_cfg.rent_chance_when_vacant
	prop.vacate_chance_when_rented = empty_cfg.vacate_chance_when_rented

	property_updated.emit(prop)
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
## Paga aluguéis, atualiza ocupação e cobra a taxa mensal por propriedade adquirida.
## Se o saldo não cobrir as taxas, vende automaticamente propriedades (da mais barata em diante).
## Retorna um resumo detalhado para a UI do fechamento mensal.
func process_monthly_cycle(economy: EconomyManager, game_config: GameConfig) -> Dictionary:
	var rent_received: int = 0
	var paid_count: int = 0
	var newly_rented: Array[String] = []
	var newly_vacated: Array[String] = []
	var forced_sales: Array = []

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

	# 2. Taxa mensal por propriedade adquirida. Sem saldo, vende lotes até conseguir pagar.
	var owned: Array[PropertyData] = get_owned_properties()
	var taxes_due: int = _sum_monthly_taxes(owned, game_config)
	while taxes_due > economy.balance and not owned.is_empty():
		var cheapest: PropertyData = null
		var cheapest_sale_price: int = 0
		for prop in owned:
			var candidate_sale_price: int = get_sale_price(prop, game_config)
			if cheapest == null or candidate_sale_price < cheapest_sale_price:
				cheapest = prop
				cheapest_sale_price = candidate_sale_price
		if cheapest == null:
			break
		var sold_name: String = cheapest.display_name
		if not sell_property(cheapest, economy, game_config):
			break
		owned.erase(cheapest)
		forced_sales.append({"name": sold_name, "sale_price": cheapest_sale_price})
		taxes_due = _sum_monthly_taxes(owned, game_config)

	var taxes_paid: int = 0
	var taxed_count: int = 0
	if taxes_due > 0 and economy.spend(taxes_due, "Taxas mensais (%d imóvel(is))" % owned.size()):
		taxes_paid = taxes_due
		taxed_count = owned.size()

	properties_changed.emit()
	return {
		"rent_received": rent_received,
		"paid_count": paid_count,
		"newly_rented": newly_rented,
		"newly_vacated": newly_vacated,
		"taxes_paid": taxes_paid,
		"taxed_count": taxed_count,
		"forced_sales": forced_sales,
	}


func _sum_monthly_taxes(owned: Array[PropertyData], game_config: GameConfig) -> int:
	var total: int = 0
	for prop in owned:
		total += get_monthly_tax(prop, game_config)
	return total


## Soma das taxas mensais de todas as propriedades adquiridas no momento.
func get_total_monthly_taxes(game_config: GameConfig) -> int:
	return _sum_monthly_taxes(get_owned_properties(), game_config)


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
