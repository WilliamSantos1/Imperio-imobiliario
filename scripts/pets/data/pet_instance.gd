class_name PetInstance
extends Resource
## Instância única de um pet possuído/em edição. Guarda identificação, progressão,
## raridade (independente do potencial), elemento, textura, aura e modificadores.
## Atributos finais não são persistidos: são calculados por PetStatCalculator.

enum Rarity {
	NORMAL,
	RARO,
	EPICO,
	LENDARIO,
}

const RARITY_LABELS: PackedStringArray = ["Normal", "Raro", "Épico", "Lendário"]

@export var instance_id: String = ""
@export var name: String = "Pet"
@export var data: PetData = null
@export_range(1, 999, 1) var level: int = 1
@export_range(0, 5, 1) var potential: int = 0
@export var rarity: Rarity = Rarity.NORMAL
@export var element_id: String = "fogo"
@export var texture_id: String = ""
@export_range(0.0, 1.0, 0.01) var texture_intensity: float = 0.6
@export_range(0.25, 4.0, 0.05) var texture_scale: float = 1.0
@export var aura: PetAuraData = null
@export var modifiers: Array[PetStatModifier] = []


static func rarity_label(value: int) -> String:
	var idx: int = clampi(value, 0, RARITY_LABELS.size() - 1)
	return RARITY_LABELS[idx]


func get_skills() -> Array[PetSkillData]:
	if data == null:
		var empty: Array[PetSkillData] = []
		return empty
	return data.skills


func get_sprite_texture() -> Texture2D:
	if data != null:
		var tex: Texture2D = data.get_sprite_texture()
		if tex != null:
			return tex
	if ResourceLoader.exists("res://sprites/pets/teste.png"):
		var fallback: Resource = load("res://sprites/pets/teste.png")
		if fallback is Texture2D:
			return fallback as Texture2D
	return null


func get_display_name() -> String:
	if not name.is_empty():
		return name
	if data != null and not data.display_name.is_empty():
		return data.display_name
	return "Pet"


## Cria uma cópia profunda da instância (base, aura e modificadores independentes).
func duplicate_for_edit(keep_id: bool = true) -> PetInstance:
	var copy: PetInstance = PetInstance.new()
	copy.instance_id = instance_id if keep_id else ""
	copy.name = name
	if data != null:
		copy.data = data.duplicate(true) as PetData
	copy.level = level
	copy.potential = potential
	copy.rarity = rarity
	copy.element_id = element_id
	copy.texture_id = texture_id
	copy.texture_intensity = texture_intensity
	copy.texture_scale = texture_scale
	if aura != null:
		copy.aura = aura.duplicate(true) as PetAuraData
	var copied_mods: Array[PetStatModifier] = []
	for modifier in modifiers:
		if modifier != null:
			copied_mods.append(modifier.duplicate(true) as PetStatModifier)
	copy.modifiers = copied_mods
	return copy


func ensure_own_aura() -> PetAuraData:
	if aura == null:
		aura = PetAuraData.new()
	return aura


static func create_from_species(
	species: PetData,
	p_id: String = "",
	options: Dictionary = {}
) -> PetInstance:
	var pet: PetInstance = PetInstance.new()
	var source: PetData = species if species != null else PetData.new()
	pet.data = source.duplicate(true) as PetData
	pet.instance_id = p_id
	pet.name = String(options.get("name", pet.data.display_name))
	pet.level = maxi(1, int(options.get("level", 1)))
	pet.potential = clampi(int(options.get("potential", 0)), 0, 5)
	pet.rarity = clampi(int(options.get("rarity", Rarity.NORMAL)), 0, Rarity.size() - 1) as Rarity
	pet.element_id = String(options.get("element_id", pet.data.default_element_id))
	pet.texture_id = String(options.get("texture_id", ""))
	pet.texture_intensity = clampf(float(options.get("texture_intensity", 0.6)), 0.0, 1.0)
	pet.texture_scale = clampf(float(options.get("texture_scale", 1.0)), 0.25, 4.0)
	if options.has("aura"):
		var aura_opt: Variant = options["aura"]
		if aura_opt is PetAuraData:
			pet.aura = (aura_opt as PetAuraData).duplicate(true) as PetAuraData
	return pet


func to_dict() -> Dictionary:
	var aura_dict: Dictionary = {}
	if aura != null:
		aura_dict = aura.to_dict()
	var mod_list: Array = []
	for modifier in modifiers:
		if modifier != null:
			mod_list.append(modifier.to_dict())
	return {
		"instance_id": instance_id,
		"name": name,
		"data": data.to_dict() if data != null else {},
		"level": level,
		"potential": potential,
		"rarity": int(rarity),
		"element_id": element_id,
		"texture_id": texture_id,
		"texture_intensity": texture_intensity,
		"texture_scale": texture_scale,
		"aura": aura_dict,
		"modifiers": mod_list,
	}


static func from_dict(saved: Dictionary) -> PetInstance:
	var pet: PetInstance = PetInstance.new()
	pet.instance_id = String(saved.get("instance_id", ""))
	pet.name = String(saved.get("name", "Pet"))
	var data_raw: Variant = saved.get("data", {})
	if typeof(data_raw) == TYPE_DICTIONARY and not (data_raw as Dictionary).is_empty():
		pet.data = PetData.from_dict(data_raw as Dictionary)
	else:
		pet.data = PetData.new()
	pet.level = maxi(1, int(saved.get("level", 1)))
	pet.potential = clampi(int(saved.get("potential", 0)), 0, 5)
	pet.rarity = clampi(int(saved.get("rarity", Rarity.NORMAL)), 0, Rarity.size() - 1) as Rarity
	pet.element_id = String(saved.get("element_id", pet.data.default_element_id))
	pet.texture_id = String(saved.get("texture_id", ""))
	pet.texture_intensity = clampf(float(saved.get("texture_intensity", 0.6)), 0.0, 1.0)
	pet.texture_scale = clampf(float(saved.get("texture_scale", 1.0)), 0.25, 4.0)
	var aura_raw: Variant = saved.get("aura", {})
	if typeof(aura_raw) == TYPE_DICTIONARY and not (aura_raw as Dictionary).is_empty():
		pet.aura = PetAuraData.from_dict(aura_raw as Dictionary)
	var mods_raw: Variant = saved.get("modifiers", [])
	var loaded_mods: Array[PetStatModifier] = []
	if typeof(mods_raw) == TYPE_ARRAY:
		for raw in mods_raw:
			if typeof(raw) == TYPE_DICTIONARY:
				loaded_mods.append(PetStatModifier.from_dict(raw as Dictionary))
	pet.modifiers = loaded_mods
	return pet
