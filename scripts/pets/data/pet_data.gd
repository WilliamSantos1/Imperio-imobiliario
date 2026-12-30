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


func get_sprite_texture() -> Texture2D:
	var path: String = sprite_path if not sprite_path.is_empty() else "res://sprites/pets/teste.png"
	if ResourceLoader.exists(path):
		var loaded: Resource = load(path)
		if loaded is Texture2D:
			return loaded as Texture2D
	return null


func to_dict() -> Dictionary:
	var skill_list: Array = []
	for skill in skills:
		if skill != null:
			skill_list.append(skill.to_dict())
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
	return data
