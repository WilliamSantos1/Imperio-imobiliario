class_name PetSkillData
extends Resource
## Habilidade de pet (dados apenas; funcionamento em combate fica para etapa futura).

enum SkillType {
	ATTACK,
	DEFENSE,
	SUPPORT,
	PASSIVE,
}

@export var skill_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var skill_type: SkillType = SkillType.ATTACK
@export var damage: int = 0
@export var element_id: String = ""
@export var special_effects: Dictionary = {}


static func type_label(value: int) -> String:
	match value:
		SkillType.ATTACK:
			return "Ataque"
		SkillType.DEFENSE:
			return "Defesa"
		SkillType.SUPPORT:
			return "Suporte"
		SkillType.PASSIVE:
			return "Passiva"
	return "Ataque"


func to_dict() -> Dictionary:
	return {
		"skill_id": skill_id,
		"display_name": display_name,
		"description": description,
		"skill_type": int(skill_type),
		"damage": damage,
		"element_id": element_id,
		"special_effects": special_effects.duplicate(true),
	}


static func from_dict(saved: Dictionary) -> PetSkillData:
	var skill: PetSkillData = PetSkillData.new()
	skill.skill_id = String(saved.get("skill_id", ""))
	skill.display_name = String(saved.get("display_name", ""))
	skill.description = String(saved.get("description", ""))
	skill.skill_type = clampi(int(saved.get("skill_type", SkillType.ATTACK)), 0, SkillType.size() - 1)
	skill.damage = maxi(0, int(saved.get("damage", 0)))
	skill.element_id = String(saved.get("element_id", ""))
	var effects_raw: Variant = saved.get("special_effects", {})
	if typeof(effects_raw) == TYPE_DICTIONARY:
		skill.special_effects = (effects_raw as Dictionary).duplicate(true)
	return skill
