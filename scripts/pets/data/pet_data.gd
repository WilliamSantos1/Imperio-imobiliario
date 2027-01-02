class_name PetData
extends Resource
## Definição base de uma espécie/modelo de pet: atributos base, sprite e habilidades.
## Atributos finais nunca são gravados aqui; são calculados por PetStatCalculator.

@export var species_id: String = "pet_placeholder"
@export var display_name: String = "Pet"
@export_multiline var description: String = ""
@export_file("*.png") var sprite_path: String = "res://sprites/pets/teste.png"
@export var base_hp: int = 100
@export var base_damage: int = 20
@export var base_attack_speed: float = 1.0
@export var default_element_id: String = "fogo"
@export var skills: Array[PetSkillData] = []
## Camadas de imagem do pet, desenhadas na ordem do array.
@export var images: Array[PetImageData] = []
## Índice da imagem usada como silhueta da aura (-1 = aura desligada).
@export var base_image_index: int = 0
## Elementos que este pet pode usar. Vazio = todos do catálogo.
@export var available_element_ids: Array[String] = []


func get_sprite_texture() -> Texture2D:
	var path: String = sprite_path if not sprite_path.is_empty() else "res://sprites/pets/teste.png"
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	return null


## Imagem exibida quando não há nenhuma camada (compatibilidade com .tres antigos).
func get_base_image() -> PetImageData:
	if not images.is_empty():
		var index: int = clampi(base_image_index, 0, images.size() - 1)
		return images[index]
	var legacy: PetImageData = PetImageData.new()
	legacy.image_id = "sprite"
	legacy.image_path = sprite_path
	return legacy


func is_element_available(element_id: String) -> bool:
	if available_element_ids.is_empty():
		return true
	return element_id in available_element_ids


func is_all_elements_available() -> bool:
	return available_element_ids.is_empty()


func set_all_elements_available() -> void:
	var empty_list: Array[String] = []
	available_element_ids = empty_list


func to_dict() -> Dictionary:
	var skill_list: Array = []
	for skill in skills:
		if skill != null:
			skill_list.append(skill.to_dict())
	var image_list: Array = []
	for image in images:
		if image != null:
			image_list.append(image.to_dict())
	return {
		"species_id": species_id,
		"display_name": display_name,
		"description": description,
		"sprite_path": sprite_path,
		"base_hp": base_hp,
		"base_damage": base_damage,
		"base_attack_speed": base_attack_speed,
		"default_element_id": default_element_id,
		"skills": skill_list,
		"images": image_list,
		"base_image_index": base_image_index,
		"available_element_ids": Array(available_element_ids),
	}


static func from_dict(saved: Dictionary) -> PetData:
	var data: PetData = PetData.new()
	data.species_id = String(saved.get("species_id", "pet_placeholder"))
	data.display_name = String(saved.get("display_name", "Pet"))
	data.description = String(saved.get("description", ""))
	data.sprite_path = String(saved.get("sprite_path", "res://sprites/pets/teste.png"))
	data.base_hp = maxi(1, int(saved.get("base_hp", 100)))
	data.base_damage = maxi(0, int(saved.get("base_damage", 20)))
	data.base_attack_speed = maxf(0.1, float(saved.get("base_attack_speed", 1.0)))
	data.default_element_id = String(saved.get("default_element_id", "fogo"))
	var skills_raw: Variant = saved.get("skills", [])
	var loaded_skills: Array[PetSkillData] = []
	if typeof(skills_raw) == TYPE_ARRAY:
		for raw in skills_raw:
			if typeof(raw) == TYPE_DICTIONARY:
				loaded_skills.append(PetSkillData.from_dict(raw as Dictionary))
	data.skills = loaded_skills
	var images_raw: Variant = saved.get("images", [])
	var loaded_images: Array[PetImageData] = []
	if typeof(images_raw) == TYPE_ARRAY:
		for raw in images_raw:
			if typeof(raw) == TYPE_DICTIONARY:
				loaded_images.append(PetImageData.from_dict(raw as Dictionary))
	data.images = loaded_images
	data.base_image_index = int(saved.get("base_image_index", 0 if loaded_images.is_empty() else -1))
	var elements_raw: Variant = saved.get("available_element_ids", [])
	var loaded_elements: Array[String] = []
	if typeof(elements_raw) == TYPE_ARRAY:
		for raw in elements_raw:
			loaded_elements.append(String(raw))
	data.available_element_ids = loaded_elements
	return data
