class_name UnlockObjectiveConfig
extends Resource
## Definição extensível de um objetivo para desbloquear novas chunks.

enum MetricType {
	PROPERTIES_OWNED,
	RENTED_PROPERTIES,
	TOTAL_RENT_EARNED,
	CURRENT_MONEY,
	MONTHS_PASSED,
}

@export var objective_id: String = ""
@export var tier: int = 1
@export var title: String = ""
@export var description: String = ""
@export var metric: MetricType = MetricType.PROPERTIES_OWNED
@export var target_value: int = 1
@export var unlock_days_cost: int = 0
@export var reward_bonus_money: int = 0


static func create_default(
	p_id: String,
	p_title: String,
	p_desc: String,
	p_metric: MetricType,
	p_target: int,
	p_days_cost: int = 0,
	p_bonus: int = 0,
	p_tier: int = 1
) -> UnlockObjectiveConfig:
	var obj: UnlockObjectiveConfig = UnlockObjectiveConfig.new()
	obj.objective_id = p_id
	obj.tier = p_tier
	obj.title = p_title
	obj.description = p_desc
	obj.metric = p_metric
	obj.target_value = p_target
	obj.unlock_days_cost = p_days_cost
	obj.reward_bonus_money = p_bonus
	return obj
