class_name PetStatModifier
extends Resource
## Modificador futuro de atributo (equipamentos, buffs, habilidades).
## Aplicado por PetStatCalculator sempre sobre o cálculo base + potencial + level.

@export_enum("hp", "damage", "attack_speed") var stat: String = "hp"
@export var flat_bonus: float = 0.0
@export_range(-1.0, 10.0, 0.01) var percent_bonus: float = 0.0


func to_dict() -> Dictionary:
	return {
		"stat": stat,
		"flat_bonus": flat_bonus,
		"percent_bonus": percent_bonus,
	}


static func from_dict(saved: Dictionary) -> PetStatModifier:
	var modifier: PetStatModifier = PetStatModifier.new()
	var raw_stat: String = String(saved.get("stat", "hp"))
	if raw_stat in ["hp", "damage", "attack_speed"]:
		modifier.stat = raw_stat
	modifier.flat_bonus = float(saved.get("flat_bonus", 0.0))
	modifier.percent_bonus = clampf(float(saved.get("percent_bonus", 0.0)), -1.0, 10.0)
	return modifier
