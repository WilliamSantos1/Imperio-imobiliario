class_name PetCatalog
extends RefCounted
## Catálogo de recursos de pets: carrega `.tres` das pastas em `res://resources/pets/`.
## Adicionar um novo elemento/textura/aura/espécie = criar um `.tres` na pasta
## correspondente, sem alterar código de renderização nem este catálogo.

const PETS_ROOT: String = "res://resources/pets"
const ELEMENTS_DIR: String = "res://resources/pets/elements"
const TEXTURES_DIR: String = "res://resources/pets/textures"
const AURAS_DIR: String = "res://resources/pets/auras"
const SPECIES_DIR: String = "res://resources/pets/species"
const SAVED_DIR: String = "res://resources/pets/saved"
const SKILLS_DIR: String = "res://resources/pets/skills"
const BALANCE_PATH: String = "res://resources/pets/pet_balance.tres"


static func get_elements() -> Array[PetElementData]:
	var result: Array[PetElementData] = []
	for res in _load_dir(ELEMENTS_DIR):
		if res is PetElementData:
			result.append(res as PetElementData)
	result.sort_custom(func(a: PetElementData, b: PetElementData) -> bool:
		return a.element_id < b.element_id
	)
	return result


static func get_element(element_id: String) -> PetElementData:
	for element in get_elements():
		if element.element_id == element_id:
			return element
	return null


static func get_textures() -> Array[PetTextureData]:
	var result: Array[PetTextureData] = []
	for res in _load_dir(TEXTURES_DIR):
		if res is PetTextureData:
			result.append(res as PetTextureData)
	result.sort_custom(func(a: PetTextureData, b: PetTextureData) -> bool:
		return a.texture_id < b.texture_id
	)
	return result


static func get_texture(texture_id: String) -> PetTextureData:
	if texture_id.is_empty():
		return null
	for texture in get_textures():
		if texture.texture_id == texture_id:
			return texture
	return null


static func get_auras() -> Array[PetAuraData]:
	var result: Array[PetAuraData] = []
	for res in _load_dir(AURAS_DIR):
		if res is PetAuraData:
			result.append(res as PetAuraData)
	result.sort_custom(func(a: PetAuraData, b: PetAuraData) -> bool:
		return a.aura_id < b.aura_id
	)
	return result


static func get_aura(aura_id: String) -> PetAuraData:
	if aura_id.is_empty():
		return null
	for aura in get_auras():
		if aura.aura_id == aura_id:
			return aura
	return null


static func get_species() -> Array[PetData]:
	var result: Array[PetData] = []
	for res in _load_dir(SPECIES_DIR):
		if res is PetData:
			result.append(res as PetData)
	result.sort_custom(func(a: PetData, b: PetData) -> bool:
		return a.species_id < b.species_id
	)
	return result


static func get_species_by_id(species_id: String) -> PetData:
	for species in get_species():
		if species.species_id == species_id:
			return species
	return null


static func get_default_species() -> PetData:
	var placeholder: PetData = get_species_by_id("pet_placeholder")
	if placeholder != null:
		return placeholder
	var all_species: Array[PetData] = get_species()
	if not all_species.is_empty():
		return all_species[0]
	return PetData.new()


static func get_skills() -> Array[PetSkillData]:
	var result: Array[PetSkillData] = []
	for res in _load_dir(SKILLS_DIR):
		if res is PetSkillData:
			result.append(res as PetSkillData)
	result.sort_custom(func(a: PetSkillData, b: PetSkillData) -> bool:
		return a.skill_id < b.skill_id
	)
	return result


static func get_saved_pets() -> Array[PetInstance]:
	var result: Array[PetInstance] = []
	for res in _load_dir(SAVED_DIR):
		if res is PetInstance:
			result.append(res as PetInstance)
	return result


## Carrega a configuração de balanceamento centralizada; usa defaults da classe se ausente.
static func get_balance_config() -> PetBalanceConfig:
	if ResourceLoader.exists(BALANCE_PATH):
		var res: Resource = load(BALANCE_PATH)
		if res is PetBalanceConfig:
			return res as PetBalanceConfig
	return PetBalanceConfig.new()


## Salva uma instância de pet como `.tres` reutilizável. Cria a pasta de destino se preciso.
static func save_pet_resource(pet: PetInstance, path: String) -> Dictionary:
	if pet == null:
		return {"ok": false, "error": "Nenhum pet para salvar."}
	var target_path: String = path.strip_edges()
	if target_path.is_empty():
		return {"ok": false, "error": "Caminho de destino vazio."}
	if not target_path.begins_with("res://") and not target_path.begins_with("user://"):
		return {"ok": false, "error": "Use um caminho res:// ou user://."}
	if not target_path.ends_with(".tres"):
		target_path += ".tres"
	var dir_path: String = target_path.get_base_dir()
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(abs_dir):
		var mk_err: Error = DirAccess.make_dir_recursive_absolute(abs_dir)
		if mk_err != OK:
			return {"ok": false, "error": "Falha ao criar pasta %s (%d)." % [dir_path, mk_err]}
	var save_err: Error = ResourceSaver.save(pet, target_path)
	if save_err != OK:
		return {"ok": false, "error": "Falha ao salvar %s (%d)." % [target_path, save_err]}
	return {"ok": true, "path": target_path}


## Salva um pet em um único `.tres` autocontido: imagens (bytes do PNG), cores, aura,
## elementos e texturas usados viajam dentro do próprio arquivo, sem depender do catálogo.
static func save_pet_autocontained(pet: PetInstance, path: String) -> Dictionary:
	if pet == null:
		return {"ok": false, "error": "Nenhum pet para salvar."}
	var export_pet: PetInstance = pet.duplicate_for_edit(true)
	prepare_self_contained(export_pet)
	return save_pet_resource(export_pet, path)


## Deixa a árvore de recursos do pet independente de qualquer `.tres` externo.
static func prepare_self_contained(pet: PetInstance) -> void:
	if pet == null:
		return
	if pet.data == null:
		pet.data = PetData.new()
	var data: PetData = pet.data

	# 1) Imagens: garante ao menos uma camada e embute os bytes do PNG.
	if data.images.is_empty():
		var legacy: PetImageData = PetImageData.new()
		legacy.image_id = "sprite"
		legacy.label = "Sprite"
		legacy.image_path = data.sprite_path if not data.sprite_path.is_empty() else PetImageData.PLACEHOLDER_PATH
		var legacy_list: Array[PetImageData] = [legacy]
		data.images = legacy_list
	for image in data.images:
		if image != null:
			image.embed_image_bytes()
	if not data.images.is_empty():
		data.base_image_index = clampi(data.base_image_index, 0, data.images.size() - 1)

	# 2) Elementos usados pelo pet entram embutidos (cópias, sem caminho de arquivo).
	var used_element_ids: Array[String] = []
	_append_unique_id(used_element_ids, pet.element_id)
	_append_unique_id(used_element_ids, data.default_element_id)
	for element_id in data.available_element_ids:
		_append_unique_id(used_element_ids, element_id)
	for element_id in used_element_ids:
		if pet.get_embedded_element(element_id) == null:
			var source: PetElementData = get_element(element_id)
			if source != null:
				pet.set_embedded_element(source.duplicate(true) as PetElementData)
	for index in range(pet.elements.size()):
		var element: PetElementData = pet.elements[index]
		if element != null and not element.resource_path.is_empty():
			pet.elements[index] = element.duplicate(true) as PetElementData

	# 3) Textura ativa embutida (padrão procedural vira sub-recurso sem caminho).
	if not pet.texture_id.is_empty() and pet.get_embedded_texture(pet.texture_id) == null:
		var texture_source: PetTextureData = get_texture(pet.texture_id)
		if texture_source != null:
			pet.set_embedded_texture(texture_source.duplicate(true) as PetTextureData)
	for index in range(pet.textures.size()):
		var texture_data: PetTextureData = pet.textures[index]
		if texture_data == null:
			continue
		if texture_data.pattern_texture != null and not texture_data.pattern_texture.resource_path.is_empty():
			var pattern_image: Image = texture_data.pattern_texture.get_image()
			if pattern_image != null:
				if pattern_image.is_compressed() and pattern_image.decompress() != OK:
					continue
				texture_data.pattern_texture = ImageTexture.create_from_image(pattern_image)
		if not texture_data.resource_path.is_empty():
			pet.textures[index] = texture_data.duplicate(true) as PetTextureData

	# 4) Aura, modificadores, habilidades e base: cópias já isoladas por duplicate_for_edit;
	#    garante apenas que nenhuma sub-árvore volte a apontar para um .tres do catálogo.
	if pet.aura != null and not pet.aura.resource_path.is_empty():
		pet.aura = pet.aura.duplicate(true) as PetAuraData
	if data != null:
		for index in range(data.skills.size()):
			var skill: PetSkillData = data.skills[index]
			if skill != null and not skill.resource_path.is_empty():
				data.skills[index] = skill.duplicate(true) as PetSkillData
	for index in range(pet.modifiers.size()):
		var modifier: PetStatModifier = pet.modifiers[index]
		if modifier != null and not modifier.resource_path.is_empty():
			pet.modifiers[index] = modifier.duplicate(true) as PetStatModifier


## Lista os `.tres` de pets abríveis no editor (species/ e saved/).
static func list_pet_files() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var groups: Array = [
		[SPECIES_DIR, "Espécie"],
		[SAVED_DIR, "Salvo"],
	]
	for group in groups:
		var dir_path: String = group[0]
		var kind: String = group[1]
		if not DirAccess.dir_exists_absolute(dir_path):
			continue
		var dir: DirAccess = DirAccess.open(dir_path)
		if dir == null:
			continue
		var files: PackedStringArray = dir.get_files()
		files.sort()
		for file_name in files:
			if not file_name.ends_with(".tres"):
				continue
			var full_path: String = "%s/%s" % [dir_path, file_name]
			if not ResourceLoader.exists(full_path):
				continue
			var res: Resource = load(full_path)
			var label: String = file_name
			var kind_id: String = "species"
			if res is PetInstance:
				label = (res as PetInstance).get_display_name()
				kind_id = "instance"
			elif res is PetData:
				label = (res as PetData).display_name
			result.append({
				"path": full_path,
				"label": "%s · %s" % [kind, label],
				"kind": kind,
				"kind_id": kind_id,
			})
	return result


## Abre um `.tres` de pet para edição, sempre devolvendo uma cópia isolada.
static func load_pet_file(path: String) -> Dictionary:
	var target_path: String = path.strip_edges()
	if target_path.is_empty():
		return {"ok": false, "error": "Caminho vazio."}
	if not ResourceLoader.exists(target_path):
		return {"ok": false, "error": "Arquivo não encontrado: %s" % target_path}
	var res: Resource = load(target_path)
	if res is PetInstance:
		return {"ok": true, "pet": (res as PetInstance).duplicate_for_edit(), "path": target_path}
	if res is PetData:
		return {"ok": true, "pet": PetInstance.create_from_species(res as PetData), "path": target_path}
	return {"ok": false, "error": "Arquivo não é um pet: %s" % target_path}


static func _append_unique_id(list: Array[String], value: String) -> void:
	var trimmed: String = value.strip_edges()
	if trimmed.is_empty() or trimmed in list:
		return
	list.append(trimmed)


static func _load_dir(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	if not DirAccess.dir_exists_absolute(dir_path):
		return result
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return result
	var files: PackedStringArray = dir.get_files()
	files.sort()
	for file_name in files:
		if not file_name.ends_with(".tres"):
			continue
		var full_path: String = "%s/%s" % [dir_path, file_name]
		if not ResourceLoader.exists(full_path):
			continue
		var res: Resource = load(full_path)
		if res != null:
			result.append(res)
	return result
