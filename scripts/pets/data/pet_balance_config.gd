class_name PetBalanceConfig
extends Resource
## Configuração centralizada da progressão de atributos de pets.
## Fórmula (sempre a partir do valor base, nunca do resultado anterior):
##   final = round(max(0, (base + base × (potencial_mult - 1) + base × crescimento_nivel × (level - 1)
##       + bônus_flat) × (1 + bônus_percentual)))
## `potential_multipliers` é indexado pelas estrelas de potencial (0..5).

@export var potential_multipliers: PackedFloat32Array = PackedFloat32Array([1.0, 1.05, 1.12, 1.20, 1.32, 1.50])
@export_range(0.0, 0.5, 0.005) var level_growth_per_level: float = 0.05
@export_range(1, 999, 1) var max_level: int = 100
@export_range(0, 5, 1) var min_potential: int = 0
@export_range(0, 5, 1) var max_potential: int = 5


## Multiplicador de potencial para a quantidade de estrelas (clampada pela faixa configurada).
func get_potential_multiplier(stars: int) -> float:
	if potential_multipliers.is_empty():
		return 1.0
	var clamped: int = clampi(stars, min_potential, max_potential)
	var idx: int = clampi(clamped, 0, potential_multipliers.size() - 1)
	return maxf(0.0, potential_multipliers[idx])


## Fração adicionada ao valor base por nível acima do nível 1.
func get_level_bonus(level: int) -> float:
	var effective_level: int = clampi(level, 1, max_level)
	return maxf(0.0, level_growth_per_level) * float(effective_level - 1)


func get_effective_level(level: int) -> int:
	return clampi(level, 1, max_level)
