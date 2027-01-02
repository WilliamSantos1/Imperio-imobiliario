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
## Cor própria do pet: quando ligada, sobrepõe a paleta do elemento sem apagar a referência.
@export var use_custom_palette: bool = false
@export var custom_palette: PetPaletteData = null
## Cópias dos elementos e texturas usados por este pet (deixam o .tres autocontido).
@export var elements: Array[PetElementData] = []
@export var textures: Array[PetTextureData] = []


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
	copy.use_custom_palette = use_custom_palette
	if custom_palette != null:
		copy.custom_palette = custom_palette.duplicate_for_edit()
	var copied_elements: Array[PetElementData] = []
	for element in elements:
		if element != null:
			copied_elements.append(element.duplicate(true) as PetElementData)
	copy.elements = copied_elements
	var copied_textures: Array[PetTextureData] = []
	for texture_data in textures:
		if texture_data != null:
			copied_textures.append(texture_data.duplicate(true) as PetTextureData)
	copy.textures = copied_textures
	return copy


func ensure_own_aura() -> PetAuraData:
	if aura == null:
		aura = PetAuraData.new()
	return aura


func ensure_own_palette() -> PetPaletteData:
	if custom_palette == null:
		custom_palette = PetPaletteData.new()
	return custom_palette


## Elemento embutido neste pet (para o arquivo não depender do catálogo).
func get_embedded_element(p_element_id: String) -> PetElementData:
	for element in elements:
		if element != null and element.element_id == p_element_id:
			return element
	return null


## Elemento a usar: primeiro a cópia embutida, depois o catálogo do projeto.
func get_element(p_element_id: String) -> PetElementData:
	var embedded: PetElementData = get_embedded_element(p_element_id)
	if embedded != null:
		return embedded
	if typeof(PetCatalog) != TYPE_NIL:
		var catalog_element: PetElementData = PetCatalog.get_element(p_element_id)
		if catalog_element != null:
			return catalog_element
	return null


## Grava/atualiza a cópia embutida de um elemento (usado pelo editor de cores).
func set_embedded_element(element: PetElementData) -> void:
	if element == null:
		return
	for idx in range(elements.size()):
		if elements[idx] != null and elements[idx].element_id == element.element_id:
			elements[idx] = element
			return
	elements.append(element)


func get_embedded_texture(p_texture_id: String) -> PetTextureData:
	for texture_data in textures:
		if texture_data != null and texture_data.texture_id == p_texture_id:
			return texture_data
	return null


func get_texture_data(p_texture_id: String) -> PetTextureData:
	if p_texture_id.is_empty():
		return null
	var embedded: PetTextureData = get_embedded_texture(p_texture_id)
	if embedded != null:
		return embedded
	if typeof(PetCatalog) != TYPE_NIL:
		return PetCatalog.get_texture(p_texture_id)
	return null


func set_embedded_texture(texture_data: PetTextureData) -> void:
	if texture_data == null:
		return
	for idx in range(textures.size()):
		if textures[idx] != null and textures[idx].texture_id == texture_data.texture_id:
			textures[idx] = texture_data
			return
	textures.append(texture_data)


## Paleta efetiva do pet: a própria (se ligada) ou a do elemento.
func get_active_palette(p_element_id: String = "") -> PetPaletteData:
	if use_custom_palette and custom_palette != null:
		return custom_palette
	var target: String = p_element_id if not p_element_id.is_empty() else element_id
	return get_element(target)


func is_element_available(p_element_id: String) -> bool:
	if data == null:
		return true
	return data.is_element_available(p_element_id)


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
