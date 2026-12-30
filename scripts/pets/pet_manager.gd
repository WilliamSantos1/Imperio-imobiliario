class_name PetManager
extends Node
## Dono dos pets do jogador: criação, remoção, consulta, seleção, atributos calculados
## e sincronização com o inventário existente (categoria "pet"). Sem combate nesta etapa.

signal pets_changed()
signal pet_added(pet: PetInstance)
signal pet_removed(instance_id: String)
signal selected_pet_changed(pet: PetInstance)

var pets: Array[PetInstance] = []
var selected_pet_id: String = ""

var _inventory_manager: InventoryManager = null
var _balance_config: PetBalanceConfig = null
var _id_counter: int = 0


func setup(inventory_manager: InventoryManager) -> void:
	_inventory_manager = inventory_manager
	sync_inventory()


func get_balance_config() -> PetBalanceConfig:
	if _balance_config == null:
		_balance_config = PetCatalog.get_balance_config()
	return _balance_config


func reset() -> void:
	pets.clear()
	selected_pet_id = ""
	_id_counter = 0
	pets_changed.emit()
	selected_pet_changed.emit(null)
	if _inventory_manager != null:
		_inventory_manager.sync_pets(pets, selected_pet_id)


func generate_unique_id(prefix: String = "pet") -> String:
	var candidate: String = ""
	while true:
		_id_counter += 1
		candidate = "%s_%04d" % [prefix, _id_counter]
		if get_pet(candidate) == null:
			return candidate
	return candidate


## Monta uma instância nova a partir de uma espécie sem adicioná-la ao jogador.
func build_pet(species_id: String = "", options: Dictionary = {}) -> PetInstance:
	var species: PetData = null
	if not species_id.is_empty():
		species = PetCatalog.get_species_by_id(species_id)
	if species == null:
		species = PetCatalog.get_default_species()
	var instance_id: String = String(options.get("instance_id", ""))
	if instance_id.is_empty() or get_pet(instance_id) != null:
		instance_id = generate_unique_id()
	var merged: Dictionary = options.duplicate(true)
	merged.erase("instance_id")
	return PetInstance.create_from_species(species, instance_id, merged)


func create_pet(species_id: String = "", options: Dictionary = {}) -> PetInstance:
	var pet: PetInstance = build_pet(species_id, options)
	add_pet(pet)
	return pet


func add_pet(pet: PetInstance) -> bool:
	if pet == null:
		return false
	if pet.instance_id.is_empty() or get_pet(pet.instance_id) != null:
		pet.instance_id = generate_unique_id()
	pets.append(pet)
	var auto_selected: bool = false
	if selected_pet_id.is_empty():
		selected_pet_id = pet.instance_id
		auto_selected = true
	sync_inventory()
	pet_added.emit(pet)
	pets_changed.emit()
	if auto_selected:
		selected_pet_changed.emit(pet)
	return true


func remove_pet(instance_id: String) -> bool:
	var pet: PetInstance = get_pet(instance_id)
	if pet == null:
		return false
	pets.erase(pet)
	var selection_changed: bool = false
	if selected_pet_id == instance_id:
		selected_pet_id = pets[0].instance_id if not pets.is_empty() else ""
		selection_changed = true
	sync_inventory()
	pet_removed.emit(instance_id)
	pets_changed.emit()
	if selection_changed:
		selected_pet_changed.emit(get_selected_pet())
	return true


func get_pets() -> Array[PetInstance]:
	var copy: Array[PetInstance] = []
	copy.assign(pets)
	return copy


func get_pet(instance_id: String) -> PetInstance:
	for pet in pets:
		if pet != null and pet.instance_id == instance_id:
			return pet
	return null


func get_pet_count() -> int:
	return pets.size()


func has_pet(instance_id: String) -> bool:
	return get_pet(instance_id) != null


func select_pet(instance_id: String) -> bool:
	if not instance_id.is_empty() and get_pet(instance_id) == null:
		return false
	selected_pet_id = instance_id
	selected_pet_changed.emit(get_selected_pet())
	sync_inventory()
	return true


func get_selected_pet() -> PetInstance:
	if selected_pet_id.is_empty():
		return null
	return get_pet(selected_pet_id)


func get_stats(instance_id: String) -> Dictionary:
	return get_stats_for(get_pet(instance_id))


func get_stats_for(pet: PetInstance) -> Dictionary:
	return PetStatCalculator.calculate(pet, get_balance_config())


func get_breakdown_for(pet: PetInstance) -> Dictionary:
	return PetStatCalculator.get_breakdown(pet, get_balance_config())


func sync_inventory() -> void:
	if _inventory_manager != null:
		_inventory_manager.sync_pets(pets, selected_pet_id)


func to_dict() -> Dictionary:
	var serialized: Array = []
	for pet in pets:
		if pet != null:
			serialized.append(pet.to_dict())
	return {
		"pets": serialized,
		"selected_pet_id": selected_pet_id,
	}


func from_dict(saved: Dictionary) -> void:
	pets.clear()
	var raw_pets: Variant = saved.get("pets", [])
	if typeof(raw_pets) == TYPE_ARRAY:
		for raw in raw_pets:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var pet: PetInstance = PetInstance.from_dict(raw as Dictionary)
			if pet == null:
				continue
			if pet.instance_id.is_empty() or get_pet(pet.instance_id) != null:
				pet.instance_id = generate_unique_id()
			pets.append(pet)
	selected_pet_id = String(saved.get("selected_pet_id", ""))
	if selected_pet_id.is_empty() or get_pet(selected_pet_id) == null:
		selected_pet_id = pets[0].instance_id if not pets.is_empty() else ""
	sync_inventory()
	pets_changed.emit()
	selected_pet_changed.emit(get_selected_pet())
