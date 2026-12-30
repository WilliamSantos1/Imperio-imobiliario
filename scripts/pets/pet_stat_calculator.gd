class_name PetStatCalculator
extends RefCounted
## Cálculo centralizado dos atributos finais de um pet.
## Sempre parte dos atributos base da espécie + potencial + level (+ modificadores futuros),
## nunca dos atributos finais anteriores.

const STAT_KEYS: PackedStringArray = ["hp", "damage", "attack_speed"]


static func calculate(
	pet: PetInstance,
	balance: PetBalanceConfig = null,
	modifiers_override: Array[PetStatModifier] = []
) -> Dictionary:
	if pet == null or pet.data == null:
		return {"hp": 0, "damage": 0, "attack_speed": 0.0}
	var cfg: PetBalanceConfig = balance if balance != null else PetBalanceConfig.new()
	var effective_potential: int = clampi(pet.potential, cfg.min_potential, cfg.max_potential)
	var potential_mult: float = cfg.get_potential_multiplier(effective_potential)
	var level_bonus: float = cfg.get_level_bonus(pet.level)
	var modifiers: Array[PetStatModifier] = modifiers_override if not modifiers_override.is_empty() else pet.modifiers

	var hp: float = _calculate_stat(float(pet.data.base_hp), potential_mult, level_bonus, modifiers, "hp")
	var damage: float = _calculate_stat(float(pet.data.base_damage), potential_mult, level_bonus, modifiers, "damage")
	var speed: float = _calculate_stat(float(pet.data.base_attack_speed), potential_mult, level_bonus, modifiers, "attack_speed")
	return {
		"hp": int(round(hp)),
		"damage": int(round(damage)),
		"attack_speed": snappedf(speed, 0.01),
	}


## Detalha base, bônus de potencial, bônus de level e final por atributo (útil ao Debug Mode).
static func get_breakdown(pet: PetInstance, balance: PetBalanceConfig = null) -> Dictionary:
	if pet == null or pet.data == null:
		return {}
	var cfg: PetBalanceConfig = balance if balance != null else PetBalanceConfig.new()
	var potential_mult: float = cfg.get_potential_multiplier(pet.potential)
	var level_bonus: float = cfg.get_level_bonus(pet.level)
	var bases: Dictionary = {
		"hp": float(pet.data.base_hp),
		"damage": float(pet.data.base_damage),
		"attack_speed": float(pet.data.base_attack_speed),
	}
	var finals: Dictionary = calculate(pet, cfg)
	var result: Dictionary = {}
	for stat_key in STAT_KEYS:
		var base_value: float = float(bases[stat_key])
		result[stat_key] = {
			"base": base_value,
			"potential_bonus": base_value * (potential_mult - 1.0),
			"level_bonus": base_value * level_bonus,
			"final": finals[stat_key],
		}
	return result


static func _calculate_stat(
	base_value: float,
	potential_multiplier: float,
	level_bonus: float,
	modifiers: Array[PetStatModifier],
	stat_name: String
) -> float:
	var potential_part: float = base_value * (potential_multiplier - 1.0)
	var level_part: float = base_value * level_bonus
	var raw: float = base_value + potential_part + level_part
	var flat_total: float = 0.0
	var percent_total: float = 0.0
	for modifier in modifiers:
		if modifier == null or modifier.stat != stat_name:
			continue
		flat_total += modifier.flat_bonus
		percent_total += modifier.percent_bonus
	return maxf(0.0, (raw + flat_total) * (1.0 + percent_total))
