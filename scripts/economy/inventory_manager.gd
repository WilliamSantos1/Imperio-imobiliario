class_name InventoryManager
extends Node
## Gerencia o inventário expansível do jogador (propriedades e futuros itens/contratos/melhorias).

signal inventory_changed()

var items: Array[InventoryItemData] = []


func clear() -> void:
	items.clear()
	inventory_changed.emit()


func sync_properties(owned_properties: Array[PropertyData]) -> void:
	# Remove registros antigos da categoria "property" preservando outras categorias futuras
	var kept: Array[InventoryItemData] = []
	for item in items:
		if item.category != "property":
			kept.append(item)

	for prop in owned_properties:
		var entry: InventoryItemData = InventoryItemData.new()
		entry.item_id = "inv_%s" % prop.property_id
		entry.category = "property"
		entry.title = prop.display_name
		entry.subtitle = "%s · %s" % [prop.region_name, prop.get_status_label()]
		entry.reference_id = prop.property_id
		entry.quantity = 1
		entry.metadata = {
			"property_type_id": prop.property_type_id,
			"monthly_rent": prop.monthly_rent,
			"occupancy_state": int(prop.occupancy_state),
			"total_earned": prop.total_earned,
			"price": prop.price,
		}
		kept.append(entry)

	items = kept
	inventory_changed.emit()


## Sincroniza os pets do jogador como itens da categoria "pet" (preserva propriedades e outras).
func sync_pets(pets: Array[PetInstance], selected_pet_id: String = "") -> void:
	var kept: Array[InventoryItemData] = []
	for item in items:
		if item.category != "pet":
			kept.append(item)

	var balance: PetBalanceConfig = PetCatalog.get_balance_config()
	for pet in pets:
		if pet == null:
			continue
		var entry: InventoryItemData = InventoryItemData.new()
		entry.item_id = "inv_pet_%s" % pet.instance_id
		entry.category = "pet"
		entry.title = pet.get_display_name()
		entry.subtitle = "%s · Nível %d · %s" % [
			PetInstance.rarity_label(pet.rarity),
			pet.level,
			pet.element_id,
		]
		entry.reference_id = pet.instance_id
		entry.quantity = 1
		var stats: Dictionary = PetStatCalculator.calculate(pet, balance)
		entry.metadata = {
			"instance_id": pet.instance_id,
			"rarity": int(pet.rarity),
			"level": pet.level,
			"potential": pet.potential,
			"element_id": pet.element_id,
			"texture_id": pet.texture_id,
			"hp": int(stats.get("hp", 0)),
			"damage": int(stats.get("damage", 0)),
			"attack_speed": float(stats.get("attack_speed", 0.0)),
			"selected": pet.instance_id == selected_pet_id,
		}
		kept.append(entry)
	items = kept
	inventory_changed.emit()


func add_generic_item(item: InventoryItemData) -> void:
	items.append(item)
	inventory_changed.emit()


func get_items_by_category(category: String) -> Array[InventoryItemData]:
	var result: Array[InventoryItemData] = []
	for item in items:
		if item.category == category:
			result.append(item)
	return result


func serialize_items() -> Array:
	var arr: Array = []
	for item in items:
		arr.append(item.to_dict())
	return arr


func load_from_data(saved_items: Array) -> void:
	items.clear()
	for raw in saved_items:
		if typeof(raw) == TYPE_DICTIONARY:
			items.append(InventoryItemData.from_dict(raw))
	inventory_changed.emit()
