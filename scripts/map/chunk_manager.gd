class_name ChunkManager
extends Node
## Gerencia criação, armazenamento, consultas e desbloqueio das chunks do mapa.

signal chunk_unlocked(chunk: ChunkData)
signal world_rebuilt()

var world_seed: int = 0
var chunks: Array[ChunkData] = []
var _id_to_chunk: Dictionary = {}
var _coord_to_chunk: Dictionary = {}
var _world_cell_to_cell: Dictionary = {}


func generate_new_world(config: MapConfig, explicit_seed: int = 0) -> void:
	var use_seed: int = explicit_seed
	if use_seed == 0:
		if config.world_seed != 0:
			use_seed = config.world_seed
		else:
			var rng: RandomNumberGenerator = RandomNumberGenerator.new()
			rng.randomize()
			use_seed = rng.randi_range(100000, 999999999)

	world_seed = use_seed
	var generated: Dictionary = ChunkGenerator.generate_world(config, world_seed)
	var gen_chunks: Array = generated["chunks"]
	_index_chunks(gen_chunks)
	world_rebuilt.emit()


func load_from_data(saved_seed: int, saved_chunks: Array) -> void:
	world_seed = saved_seed
	var loaded: Array[ChunkData] = []
	for item in saved_chunks:
		if typeof(item) == TYPE_DICTIONARY:
			var chunk: ChunkData = ChunkData.from_dict(item)
			loaded.append(chunk)
	_index_chunks(loaded)
	world_rebuilt.emit()


func _index_chunks(list: Array) -> void:
	chunks.clear()
	_id_to_chunk.clear()
	_coord_to_chunk.clear()
	_world_cell_to_cell.clear()

	for raw in list:
		var chunk: ChunkData = raw as ChunkData
		if chunk == null:
			continue
		chunks.append(chunk)
		_id_to_chunk[chunk.chunk_id] = chunk
		_coord_to_chunk[chunk.grid_pos] = chunk
		for cell in chunk.cells:
			if cell != null:
				_world_cell_to_cell[cell.world_pos] = cell

	# Recalcula bitmasks caso venham de save antigo
	for chunk in chunks:
		ChunkGenerator.compute_road_masks(chunk)


func get_chunk_by_id(chunk_id: int) -> ChunkData:
	if _id_to_chunk.has(chunk_id):
		return _id_to_chunk[chunk_id] as ChunkData
	return null


func get_chunk_at_grid(grid_pos: Vector2i) -> ChunkData:
	if _coord_to_chunk.has(grid_pos):
		return _coord_to_chunk[grid_pos] as ChunkData
	return null


func get_cell_at_world(world_pos: Vector2i) -> CellData:
	if _world_cell_to_cell.has(world_pos):
		return _world_cell_to_cell[world_pos] as CellData
	return null


func is_world_cell_unlocked(world_pos: Vector2i) -> bool:
	var cell: CellData = get_cell_at_world(world_pos)
	if cell == null:
		return false
	var chunk: ChunkData = get_chunk_by_id(cell.chunk_id)
	return chunk != null and chunk.unlocked


func get_unlocked_chunks() -> Array[ChunkData]:
	var result: Array[ChunkData] = []
	for chunk in chunks:
		if chunk.unlocked:
			result.append(chunk)
	return result


func get_locked_chunks() -> Array[ChunkData]:
	var result: Array[ChunkData] = []
	for chunk in chunks:
		if not chunk.unlocked:
			result.append(chunk)
	return result


func get_unlocked_chunk_ids() -> Array[int]:
	var ids: Array[int] = []
	for chunk in chunks:
		if chunk.unlocked:
			ids.append(chunk.chunk_id)
	return ids


## Retorna todas as chunks bloqueadas que são vizinhas de pelo menos uma chunk desbloqueada.
func get_unlockable_frontier_chunks() -> Array[ChunkData]:
	var frontier: Array[ChunkData] = []
	var seen: Dictionary = {}
	var offsets: Array[Vector2i] = [
		Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)
	]
	for chunk in chunks:
		if not chunk.unlocked:
			continue
		for off in offsets:
			var nb: ChunkData = get_chunk_at_grid(chunk.grid_pos + off)
			if nb != null and not nb.unlocked and not seen.has(nb.chunk_id):
				seen[nb.chunk_id] = true
				frontier.append(nb)
	frontier.sort_custom(func(a: ChunkData, b: ChunkData) -> bool:
		var dist_a: int = absi(a.grid_pos.x) + absi(a.grid_pos.y)
		var dist_b: int = absi(b.grid_pos.x) + absi(b.grid_pos.y)
		if dist_a != dist_b:
			return dist_a < dist_b
		return a.chunk_id < b.chunk_id
	)
	return frontier


func unlock_next_frontier_chunk() -> ChunkData:
	var frontier: Array[ChunkData] = get_unlockable_frontier_chunks()
	if frontier.is_empty():
		return null
	var target: ChunkData = frontier[0]
	target.unlocked = true
	chunk_unlocked.emit(target)
	return target


func unlock_chunk_by_id(chunk_id: int) -> bool:
	var chunk: ChunkData = get_chunk_by_id(chunk_id)
	if chunk == null or chunk.unlocked:
		return false
	chunk.unlocked = true
	chunk_unlocked.emit(chunk)
	return true


## Calcula o retângulo em pixels que envolve todas as chunks desbloqueadas.
func get_unlocked_world_rect_px(tile_size: int) -> Rect2:
	var unlocked: Array[ChunkData] = get_unlocked_chunks()
	if unlocked.is_empty():
		return Rect2(0, 0, tile_size * 5, tile_size * 4)

	var first_origin: Vector2i = unlocked[0].get_origin_cell()
	var min_x: int = first_origin.x
	var min_y: int = first_origin.y
	var max_x: int = first_origin.x + unlocked[0].cols
	var max_y: int = first_origin.y + unlocked[0].rows

	for chunk in unlocked:
		var o: Vector2i = chunk.get_origin_cell()
		min_x = mini(min_x, o.x)
		min_y = mini(min_y, o.y)
		max_x = maxi(max_x, o.x + chunk.cols)
		max_y = maxi(max_y, o.y + chunk.rows)

	return Rect2(
		Vector2(min_x * tile_size, min_y * tile_size),
		Vector2((max_x - min_x) * tile_size, (max_y - min_y) * tile_size)
	)


func serialize_chunks() -> Array:
	var data: Array = []
	for chunk in chunks:
		data.append(chunk.to_dict())
	return data
