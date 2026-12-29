class_name UnlockManager
extends Node
## Gerencia objetivos progressivos e desbloqueio de chunks vizinhas.

signal objectives_changed()

var objectives: Array[UnlockObjectiveConfig] = []
var completed_ids: Dictionary = {} # objective_id -> true


func configure(cfg: GameConfig) -> void:
	cfg.ensure_defaults()
	objectives.clear()
	completed_ids.clear()
	for obj in cfg.unlock_objectives:
		objectives.append(obj)
	objectives_changed.emit()


func reset() -> void:
	completed_ids.clear()
	objectives_changed.emit()


func assign_missions_to_chunks(chunks: Array[ChunkData], world_seed: int) -> void:
	if objectives.is_empty():
		return
	var max_tier: int = 1
	for obj in objectives:
		max_tier = maxi(max_tier, obj.tier)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = world_seed + 4242

	for chunk in chunks:
		if chunk.tier <= 0:
			chunk.unlock_objective_id = ""
			continue
		var target_tier: int = mini(chunk.tier, max_tier)
		var pool: Array[UnlockObjectiveConfig] = []
		for obj in objectives:
			if obj.tier == target_tier:
				pool.append(obj)
		if pool.is_empty():
			pool = objectives
		var picked: UnlockObjectiveConfig = pool[rng.randi_range(0, pool.size() - 1)]
		chunk.unlock_objective_id = picked.objective_id
	objectives_changed.emit()


func get_objective_by_id(objective_id: String) -> UnlockObjectiveConfig:
	for obj in objectives:
		if obj.objective_id == objective_id:
			return obj
	return null


func can_unlock_chunk(
	chunk: ChunkData,
	property_manager: PropertyManager,
	economy_manager: EconomyManager,
	time_manager: TimeManager
) -> bool:
	if chunk == null or chunk.unlocked:
		return false
	var obj: UnlockObjectiveConfig = get_objective_by_id(chunk.unlock_objective_id)
	if obj == null:
		return true
	var val: int = get_metric_value(obj.metric, property_manager, economy_manager, time_manager)
	return val >= obj.target_value


func unlock_specific_chunk(
	chunk: ChunkData,
	chunk_manager: ChunkManager,
	property_manager: PropertyManager,
	economy_manager: EconomyManager,
	time_manager: TimeManager
) -> bool:
	if not can_unlock_chunk(chunk, property_manager, economy_manager, time_manager):
		return false
	if not chunk_manager.unlock_chunk_by_id(chunk.chunk_id):
		return false
	var obj: UnlockObjectiveConfig = get_objective_by_id(chunk.unlock_objective_id)
	if obj != null and obj.reward_bonus_money > 0:
		economy_manager.add_money(obj.reward_bonus_money, "Bônus: %s" % obj.title, false)
	objectives_changed.emit()
	return true


func get_metric_value(
	metric: UnlockObjectiveConfig.MetricType,
	property_manager: PropertyManager,
	economy_manager: EconomyManager,
	time_manager: TimeManager
) -> int:
	match metric:
		UnlockObjectiveConfig.MetricType.PROPERTIES_OWNED:
			return property_manager.get_owned_count()
		UnlockObjectiveConfig.MetricType.RENTED_PROPERTIES:
			return property_manager.get_rented_count()
		UnlockObjectiveConfig.MetricType.TOTAL_RENT_EARNED:
			return economy_manager.total_rent_earned
		UnlockObjectiveConfig.MetricType.CURRENT_MONEY:
			return economy_manager.balance
		UnlockObjectiveConfig.MetricType.MONTHS_PASSED:
			return time_manager.months_completed
	return 0


func is_completed(objective_id: String) -> bool:
	return completed_ids.has(objective_id)


func can_claim_objective(
	obj: UnlockObjectiveConfig,
	chunk_manager: ChunkManager,
	property_manager: PropertyManager,
	economy_manager: EconomyManager,
	time_manager: TimeManager
) -> bool:
	if obj == null or is_completed(obj.objective_id):
		return false
	if chunk_manager.get_unlockable_frontier_chunks().is_empty():
		return false
	var val: int = get_metric_value(obj.metric, property_manager, economy_manager, time_manager)
	return val >= obj.target_value


func claim_objective(
	objective_id: String,
	chunk_manager: ChunkManager,
	property_manager: PropertyManager,
	economy_manager: EconomyManager,
	time_manager: TimeManager
) -> ChunkData:
	for obj in objectives:
		if obj.objective_id != objective_id:
			continue
		if not can_claim_objective(obj, chunk_manager, property_manager, economy_manager, time_manager):
			return null
		var unlocked_chunk: ChunkData = chunk_manager.unlock_next_frontier_chunk()
		if unlocked_chunk == null:
			return null
		completed_ids[objective_id] = true
		if obj.reward_bonus_money > 0:
			economy_manager.add_money(obj.reward_bonus_money, "Bônus: %s" % obj.title, false)
		objectives_changed.emit()
		return unlocked_chunk
	return null


func to_dict() -> Dictionary:
	return {
		"completed_ids": completed_ids.keys(),
	}


func from_dict(data: Dictionary) -> void:
	completed_ids.clear()
	var arr: Variant = data.get("completed_ids", [])
	if typeof(arr) == TYPE_ARRAY:
		for item in arr:
			completed_ids[String(item)] = true
	objectives_changed.emit()
