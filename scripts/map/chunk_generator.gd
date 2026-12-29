class_name ChunkGenerator
extends RefCounted
## Gerador procedural baseado em regras e restrições.
## Ordem estrita:
## 1) Topologia global das chunks (grafo conexo a partir de (0, 0)).
## 2) Portas de conexão de pistas entre chunks vizinhas (ANTES do miolo).
## 3) Rede interna de pistas conectada a todas as portas obrigatórias.
## 4) Propriedades (HOUSE e EMPTY) adjacentes às pistas.
## 5) Grama e água apenas nas áreas livres restantes (sem quebrar conectividade).
## 6) Cálculo de bitmasks de pista + validação formal por BFS.

const STREET_NAMES: Array[String] = [
	"Av. Paulista",
	"Rua das Palmeiras",
	"Av. Beira-Mar",
	"Rua do Comércio",
	"Alameda Santos",
	"Av. Brasil",
	"Rua dos Ipês",
	"Av. Central",
	"Rua da Praia",
	"Av. Atlântica",
	"Rua Boa Vista",
	"Av. Independência",
	"Rua Sete de Setembro",
	"Alameda dos Anjos",
	"Rua das Flores",
	"Av. Presidente Vargas",
]

const REGION_NAMES: Array[String] = [
	"Centro Histórico",
	"Vila das Palmeiras",
	"Bairro Alto",
	"Parque do Lago",
	"Avenida Sul",
	"Jardim Imperial",
	"Colina Dourada",
	"Canal Oeste",
	"Distrito Norte",
	"Porto Novo",
	"Mirante Verde",
	"Alameda Leste",
	"Encosta Bela",
	"Praça Central",
	"Setor Industrial",
	"Vale do Sol",
]

const DIRS: Array[Dictionary] = [
	{"key": "N", "opp": "S", "vec": Vector2i(0, -1)},
	{"key": "E", "opp": "W", "vec": Vector2i(1, 0)},
	{"key": "S", "opp": "N", "vec": Vector2i(0, 1)},
	{"key": "W", "opp": "E", "vec": Vector2i(-1, 0)},
]


static func generate_world(config: MapConfig, world_seed: int) -> Dictionary:
	var cfg: MapConfig = config.sanitized_copy()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = world_seed

	# 1. Gera coordenadas conectadas das chunks (chunk 0 sempre em (0, 0))
	var chunk_coords: Array[Vector2i] = _generate_chunk_layout(cfg, rng)
	var chunks: Array[ChunkData] = []
	var coord_to_chunk: Dictionary = {}

	for i in range(chunk_coords.size()):
		var chunk: ChunkData = ChunkData.new()
		chunk.chunk_id = i
		chunk.grid_pos = chunk_coords[i]
		chunk.cols = cfg.chunk_cols
		chunk.rows = cfg.chunk_rows
		chunk.unlocked = (i == 0)
		chunk.tier = absi(chunk.grid_pos.x) + absi(chunk.grid_pos.y)
		if chunk.tier <= 1:
			chunk.value_tier = ChunkData.ValueTier.LOW_INCOME
		elif chunk.tier <= 3:
			chunk.value_tier = ChunkData.ValueTier.MIDDLE_CLASS
		else:
			chunk.value_tier = ChunkData.ValueTier.HIGH_CLASS
		var base_name: String = REGION_NAMES[i % REGION_NAMES.size()]
		if i >= REGION_NAMES.size():
			base_name = "%s %d" % [base_name, int(i / REGION_NAMES.size()) + 1]
		chunk.display_name = "Setor %02d · %s" % [i + 1, base_name]
		chunk.cells.resize(cfg.chunk_cols * cfg.chunk_rows)
		chunks.append(chunk)
		coord_to_chunk[chunk.grid_pos] = chunk

	# 2. Define TODAS as conexões de borda entre chunks vizinhas ANTES de preencher cada chunk
	_assign_shared_edge_ports(chunks, coord_to_chunk, cfg, rng)

	# 3..5. Gera conteúdo interno de cada chunk respeitando as portas e restrições
	for chunk in chunks:
		_generate_chunk_interior(chunk, cfg, rng)

	# 6. Calcula bitmasks finais e valida conectividade local e global
	for chunk in chunks:
		compute_road_masks(chunk)

	var valid: bool = validate_world(chunks, coord_to_chunk)
	if not valid:
		push_warning("[ChunkGenerator] Validação detectou inconsistência no mapa gerado (seed=%d)." % world_seed)

	return {
		"seed": world_seed,
		"chunks": chunks,
		"valid": valid,
	}


static func _generate_chunk_layout(cfg: MapConfig, rng: RandomNumberGenerator) -> Array[Vector2i]:
	if cfg.world_grid_cols > 0 and cfg.world_grid_rows > 0:
		var grid_coords: Array[Vector2i] = []
		for gy in range(cfg.world_grid_rows):
			for gx in range(cfg.world_grid_cols):
				if grid_coords.size() < cfg.total_chunks:
					grid_coords.append(Vector2i(gx, gy))
		return grid_coords

	var total_chunks: int = cfg.total_chunks
	var placed: Array[Vector2i] = [Vector2i.ZERO]
	var occupied: Dictionary = {Vector2i.ZERO: true}
	var frontier: Array[Vector2i] = []
	_add_neighbors_to_frontier(Vector2i.ZERO, occupied, frontier)

	while placed.size() < total_chunks and not frontier.is_empty():
		# Viés de compacidade para parecer um mapa de cidade (estilo distrito GTA SA)
		var best_idx: int = rng.randi_range(0, frontier.size() - 1)
		var candidate_a: Vector2i = frontier[best_idx]
		var alt_idx: int = rng.randi_range(0, frontier.size() - 1)
		var candidate_b: Vector2i = frontier[alt_idx]

		var score_a: float = _layout_score(candidate_a, occupied)
		var score_b: float = _layout_score(candidate_b, occupied)
		var chosen_idx: int = best_idx if score_a >= score_b else alt_idx
		var chosen: Vector2i = frontier[chosen_idx]
		frontier.remove_at(chosen_idx)

		if occupied.has(chosen):
			continue
		occupied[chosen] = true
		placed.append(chosen)
		_add_neighbors_to_frontier(chosen, occupied, frontier)

	return placed


static func _layout_score(pos: Vector2i, occupied: Dictionary) -> float:
	var adjacent_count: int = 0
	for d in DIRS:
		var vec: Vector2i = d["vec"]
		if occupied.has(pos + vec):
			adjacent_count += 1
	var dist_sq: float = float(pos.x * pos.x + pos.y * pos.y)
	return float(adjacent_count) * 1.6 - dist_sq * 0.25


static func _add_neighbors_to_frontier(pos: Vector2i, occupied: Dictionary, frontier: Array[Vector2i]) -> void:
	for d in DIRS:
		var npos: Vector2i = pos + (d["vec"] as Vector2i)
		if not occupied.has(npos) and not frontier.has(npos):
			frontier.append(npos)


static func _assign_shared_edge_ports(
	chunks: Array[ChunkData],
	coord_to_chunk: Dictionary,
	cfg: MapConfig,
	rng: RandomNumberGenerator
) -> void:
	for chunk in chunks:
		# Apenas avalia Leste e Sul para processar cada par adjacente exatamente uma vez
		var east_coord: Vector2i = chunk.grid_pos + Vector2i(1, 0)
		if coord_to_chunk.has(east_coord):
			var east_chunk: ChunkData = coord_to_chunk[east_coord]
			var row_candidates: Array[int] = _interior_indices(cfg.chunk_rows)
			_shuffle_int_array(row_candidates, rng)
			var first_row: int = row_candidates[0]
			chunk.add_edge_port("E", first_row)
			east_chunk.add_edge_port("W", first_row)

			if row_candidates.size() >= 2 and rng.randf() < cfg.extra_edge_port_chance:
				# Prefere índice separado para não formar duas estradas paralelas coladas
				for cand in row_candidates:
					if absi(cand - first_row) >= 2:
						chunk.add_edge_port("E", cand)
						east_chunk.add_edge_port("W", cand)
						break

		var south_coord: Vector2i = chunk.grid_pos + Vector2i(0, 1)
		if coord_to_chunk.has(south_coord):
			var south_chunk: ChunkData = coord_to_chunk[south_coord]
			var col_candidates: Array[int] = _interior_indices(cfg.chunk_cols)
			_shuffle_int_array(col_candidates, rng)
			var first_col: int = col_candidates[0]
			chunk.add_edge_port("S", first_col)
			south_chunk.add_edge_port("N", first_col)

			if col_candidates.size() >= 2 and rng.randf() < cfg.extra_edge_port_chance:
				for cand in col_candidates:
					if absi(cand - first_col) >= 2:
						chunk.add_edge_port("S", cand)
						south_chunk.add_edge_port("N", cand)
						break


static func _interior_indices(length: int) -> Array[int]:
	var result: Array[int] = []
	if length <= 2:
		for i in range(length):
			result.append(i)
	else:
		for i in range(1, length - 1):
			result.append(i)
	return result


static func _generate_chunk_interior(chunk: ChunkData, cfg: MapConfig, rng: RandomNumberGenerator) -> void:
	var cols: int = chunk.cols
	var rows: int = chunk.rows
	var origin: Vector2i = chunk.get_origin_cell()

	# Grade de trabalho booleana para pistas e tipos atribuídos
	var is_road: Dictionary = {}
	var ports: Array[Vector2i] = chunk.get_all_port_local_positions()

	# Escolhe um nó central (hub) no interior da chunk
	var hub_x: int = rng.randi_range(1, maxi(1, cols - 2)) if cols >= 3 else 0
	var hub_y: int = rng.randi_range(1, maxi(1, rows - 2)) if rows >= 3 else 0
	var hub: Vector2i = Vector2i(hub_x, hub_y)
	is_road[hub] = true

	# Conecta cada porta obrigatória até o hub (primeiro passo sempre para dentro da chunk!)
	for port in ports:
		is_road[port] = true
		var entry: Vector2i = _step_inward_from_port(port, cols, rows)
		is_road[entry] = true
		_carve_interior_manhattan(entry, hub, rng, is_road)

	# Se houver poucas pistas, cria ramal interno conectado SEM tocar em bordas sem porta
	var target_roads: int = cfg.min_road_cells_per_chunk
	if rng.randf() < cfg.extra_road_branch_chance:
		target_roads = mini(target_roads + 1, maxi(2, (cols - 2) * (rows - 2) + ports.size()))

	var attempts: int = 0
	while is_road.size() < target_roads and attempts < 40:
		attempts += 1
		var candidates: Array[Vector2i] = _get_branch_candidates(chunk, is_road)
		if candidates.is_empty():
			break
		var pick: Vector2i = candidates[rng.randi_range(0, candidates.size() - 1)]
		is_road[pick] = true

	# Coleta células livres adjacentes às pistas para propriedades (HOUSE / EMPTY)
	var prop_candidates: Array[Vector2i] = []
	for y in range(rows):
		for x in range(cols):
			var lp: Vector2i = Vector2i(x, y)
			if is_road.has(lp):
				continue
			if _has_adjacent_road(lp, is_road):
				prop_candidates.append(lp)

	_shuffle_vec2i_array(prop_candidates, rng)

	var min_props: int = cfg.min_starting_chunk_properties if chunk.chunk_id == 0 else cfg.min_properties_per_chunk
	min_props = mini(min_props, prop_candidates.size())
	var max_props: int = mini(cfg.max_properties_per_chunk, prop_candidates.size())
	var target_props: int = rng.randi_range(min_props, maxi(min_props, max_props))

	var assigned_types: Dictionary = {}
	for key in is_road.keys():
		assigned_types[key] = CellData.CellType.ROAD

	var placed_house: int = 0
	var placed_empty: int = 0
	for i in range(target_props):
		var lp: Vector2i = prop_candidates[i]
		var chosen_type: CellData.CellType = _choose_property_type(cfg, rng, chunk.chunk_id == 0, placed_house, placed_empty)
		assigned_types[lp] = chosen_type
		if chosen_type == CellData.CellType.HOUSE:
			placed_house += 1
		else:
			placed_empty += 1

	# Prédios especiais (Polícia, Hospital, Bombeiros, Cemitério) também adjacentes às ruas
	var special_pool: Array[CellData.CellType] = [
		CellData.CellType.POLICE,
		CellData.CellType.HOSPITAL,
		CellData.CellType.FIRE_STATION,
		CellData.CellType.CEMETERY,
	]
	var remaining_road_adj: int = maxi(0, prop_candidates.size() - target_props)
	var target_specials: int = mini(
		rng.randi_range(cfg.min_special_buildings_per_chunk, cfg.max_special_buildings_per_chunk),
		remaining_road_adj
	)
	var special_meta: Dictionary = {} # lp -> {"size": 2, "origin": Vector2i}
	var placed_specials: int = 0

	# Tenta colocar 1 prédio especial 2x2 (4 células) se houver bloco livre adjacente à rua
	if target_specials > 0 and rng.randf() < 0.55:
		var blocks_2x2: Array[Vector2i] = []
		for y in range(rows - 1):
			for x in range(cols - 1):
				var p0: Vector2i = Vector2i(x, y)
				var p1: Vector2i = Vector2i(x + 1, y)
				var p2: Vector2i = Vector2i(x, y + 1)
				var p3: Vector2i = Vector2i(x + 1, y + 1)
				if not assigned_types.has(p0) and not assigned_types.has(p1) and not assigned_types.has(p2) and not assigned_types.has(p3):
					if _has_adjacent_road(p0, is_road) or _has_adjacent_road(p1, is_road) or _has_adjacent_road(p2, is_road) or _has_adjacent_road(p3, is_road):
						blocks_2x2.append(p0)
		if not blocks_2x2.is_empty():
			var b_origin: Vector2i = blocks_2x2[rng.randi_range(0, blocks_2x2.size() - 1)]
			var b_type: CellData.CellType = special_pool[rng.randi_range(0, special_pool.size() - 1)]
			for dy in range(2):
				for dx in range(2):
					var bp: Vector2i = b_origin + Vector2i(dx, dy)
					assigned_types[bp] = b_type
					special_meta[bp] = {"size": 2, "origin": origin + b_origin}
			placed_specials += 1

	for s_idx in range(target_specials):
		if placed_specials >= target_specials:
			break
		var lp_s: Vector2i = prop_candidates[target_props + s_idx]
		if assigned_types.has(lp_s):
			continue
		assigned_types[lp_s] = special_pool[rng.randi_range(0, special_pool.size() - 1)]
		placed_specials += 1

	# Áreas restantes: grama ou pequeno corpo de água coerente (sem jamais bloquear pistas!)
	var remaining: Array[Vector2i] = []
	for y in range(rows):
		for x in range(cols):
			var lp: Vector2i = Vector2i(x, y)
			if not assigned_types.has(lp):
				assigned_types[lp] = CellData.CellType.GRASS
				remaining.append(lp)

	_place_water_cluster(remaining, assigned_types, is_road, cfg, rng)

	# Instancia todos os CellData
	var primary_street: String = STREET_NAMES[(chunk.chunk_id * 3 + rng.randi_range(0, 2)) % STREET_NAMES.size()]
	var secondary_street: String = STREET_NAMES[(chunk.chunk_id * 3 + 5) % STREET_NAMES.size()]
	for y in range(rows):
		for x in range(cols):
			var lp: Vector2i = Vector2i(x, y)
			var cell: CellData = CellData.new()
			cell.chunk_id = chunk.chunk_id
			cell.local_pos = lp
			cell.world_pos = origin + lp
			cell.type = assigned_types.get(lp, CellData.CellType.GRASS) as CellData.CellType
			cell.visual_variant = _pick_visual_variant(cell.type, rng)
			if cell.type == CellData.CellType.ROAD:
				cell.street_name = primary_street if (x + y) % 2 == 0 or lp == hub else secondary_street
			elif cell.is_special_building():
				if special_meta.has(lp):
					var sm: Dictionary = special_meta[lp]
					cell.special_size = int(sm["size"])
					cell.special_origin = sm["origin"]
				else:
					cell.special_size = 1
					cell.special_origin = cell.world_pos
			chunk.set_cell(lp, cell)


static func _step_inward_from_port(port: Vector2i, cols: int, rows: int) -> Vector2i:
	if port.x == 0 and cols > 1:
		return Vector2i(1, port.y)
	if port.x == cols - 1 and cols > 1:
		return Vector2i(cols - 2, port.y)
	if port.y == 0 and rows > 1:
		return Vector2i(port.x, 1)
	if port.y == rows - 1 and rows > 1:
		return Vector2i(port.x, rows - 2)
	return port


static func _carve_interior_manhattan(start: Vector2i, goal: Vector2i, rng: RandomNumberGenerator, is_road: Dictionary) -> void:
	var cur: Vector2i = start
	var horizontal_first: bool = rng.randf() < 0.5
	if horizontal_first:
		while cur.x != goal.x:
			cur.x += 1 if goal.x > cur.x else -1
			is_road[cur] = true
		while cur.y != goal.y:
			cur.y += 1 if goal.y > cur.y else -1
			is_road[cur] = true
	else:
		while cur.y != goal.y:
			cur.y += 1 if goal.y > cur.y else -1
			is_road[cur] = true
		while cur.x != goal.x:
			cur.x += 1 if goal.x > cur.x else -1
			is_road[cur] = true


static func _get_branch_candidates(chunk: ChunkData, is_road: Dictionary) -> Array[Vector2i]:
	var preferred: Array[Vector2i] = []
	var fallback: Array[Vector2i] = []

	for y in range(1, chunk.rows - 1):
		for x in range(1, chunk.cols - 1):
			var lp: Vector2i = Vector2i(x, y)
			if is_road.has(lp):
				continue
			var road_neighbors: int = _count_adjacent_roads(lp, is_road)
			if road_neighbors == 0:
				continue
			# Evita formar blocos sólidos 2x2 de asfalto
			if road_neighbors == 1:
				preferred.append(lp)
			else:
				fallback.append(lp)

	if not preferred.is_empty():
		return preferred
	return fallback


static func _count_adjacent_roads(pos: Vector2i, is_road: Dictionary) -> int:
	var count: int = 0
	for d in DIRS:
		if is_road.has(pos + (d["vec"] as Vector2i)):
			count += 1
	return count


static func _has_adjacent_road(pos: Vector2i, is_road: Dictionary) -> bool:
	return _count_adjacent_roads(pos, is_road) > 0


static func _choose_property_type(
	cfg: MapConfig,
	rng: RandomNumberGenerator,
	is_starting_chunk: bool,
	placed_house: int,
	placed_empty: int
) -> CellData.CellType:
	# Garante variedade na chunk inicial (pelo menos 1 casa e 1 terreno vazio)
	if is_starting_chunk:
		if placed_house == 0:
			return CellData.CellType.HOUSE
		if placed_empty == 0:
			return CellData.CellType.EMPTY

	var total_w: float = cfg.house_weight + cfg.empty_weight
	if total_w <= 0.001:
		return CellData.CellType.EMPTY if rng.randf() < 0.5 else CellData.CellType.HOUSE
	if rng.randf() * total_w < cfg.house_weight:
		return CellData.CellType.HOUSE
	return CellData.CellType.EMPTY


static func _place_water_cluster(
	remaining: Array[Vector2i],
	assigned_types: Dictionary,
	is_road: Dictionary,
	cfg: MapConfig,
	rng: RandomNumberGenerator
) -> void:
	if remaining.is_empty() or cfg.water_weight <= 0.001:
		return
	var total_nature_w: float = cfg.grass_weight + cfg.water_weight
	var water_chance: float = cfg.water_weight / maxf(0.001, total_nature_w)
	if rng.randf() > water_chance * 1.45:
		return

	# Prefere células não adjacentes à estrada (fundos / bordas livres) para lago natural
	var far_cells: Array[Vector2i] = []
	for lp in remaining:
		if not _has_adjacent_road(lp, is_road):
			far_cells.append(lp)

	var pool: Array[Vector2i] = far_cells if not far_cells.is_empty() else remaining
	var seed_pos: Vector2i = pool[rng.randi_range(0, pool.size() - 1)]
	assigned_types[seed_pos] = CellData.CellType.WATER

	# Tenta expandir para formar lagos de 3 a 5 células conectadas
	var target_lake: int = rng.randi_range(3, 5)
	var lake_cells: Array[Vector2i] = [seed_pos]
	var frontier: Array[Vector2i] = []
	for d in DIRS:
		var np: Vector2i = seed_pos + (d["vec"] as Vector2i)
		if remaining.has(np) and assigned_types.get(np, CellData.CellType.GRASS) == CellData.CellType.GRASS:
			frontier.append(np)

	while lake_cells.size() < target_lake and not frontier.is_empty():
		var idx: int = rng.randi_range(0, frontier.size() - 1)
		var pick: Vector2i = frontier[idx]
		frontier.remove_at(idx)
		if assigned_types.get(pick, CellData.CellType.GRASS) != CellData.CellType.GRASS:
			continue
		assigned_types[pick] = CellData.CellType.WATER
		lake_cells.append(pick)
		for d in DIRS:
			var np2: Vector2i = pick + (d["vec"] as Vector2i)
			if remaining.has(np2) and assigned_types.get(np2, CellData.CellType.GRASS) == CellData.CellType.GRASS and not frontier.has(np2):
				frontier.append(np2)


static func _pick_visual_variant(cell_type: CellData.CellType, rng: RandomNumberGenerator) -> int:
	match cell_type:
		CellData.CellType.HOUSE:
			return rng.randi_range(0, 3)
		CellData.CellType.GRASS:
			return rng.randi_range(0, 3)
		CellData.CellType.EMPTY:
			return rng.randi_range(0, 2)
		CellData.CellType.WATER:
			return rng.randi_range(0, 2)
	return 0


static func compute_road_masks(chunk: ChunkData) -> void:
	for cell in chunk.cells:
		if cell == null:
			continue
		if cell.type != CellData.CellType.ROAD:
			cell.road_mask = 0
			continue
		var mask: int = 0
		var lp: Vector2i = cell.local_pos

		# Norte
		if lp.y == 0:
			if chunk.has_edge_port("N", lp.x):
				mask |= CellData.DIR_NORTH
		else:
			var n_cell: CellData = chunk.get_cell(lp + Vector2i(0, -1))
			if n_cell != null and n_cell.type == CellData.CellType.ROAD:
				mask |= CellData.DIR_NORTH

		# Leste
		if lp.x == chunk.cols - 1:
			if chunk.has_edge_port("E", lp.y):
				mask |= CellData.DIR_EAST
		else:
			var e_cell: CellData = chunk.get_cell(lp + Vector2i(1, 0))
			if e_cell != null and e_cell.type == CellData.CellType.ROAD:
				mask |= CellData.DIR_EAST

		# Sul
		if lp.y == chunk.rows - 1:
			if chunk.has_edge_port("S", lp.x):
				mask |= CellData.DIR_SOUTH
		else:
			var s_cell: CellData = chunk.get_cell(lp + Vector2i(0, 1))
			if s_cell != null and s_cell.type == CellData.CellType.ROAD:
				mask |= CellData.DIR_SOUTH

		# Oeste
		if lp.x == 0:
			if chunk.has_edge_port("W", lp.y):
				mask |= CellData.DIR_WEST
		else:
			var w_cell: CellData = chunk.get_cell(lp + Vector2i(-1, 0))
			if w_cell != null and w_cell.type == CellData.CellType.ROAD:
				mask |= CellData.DIR_WEST

		cell.road_mask = mask


static func validate_world(chunks: Array[ChunkData], coord_to_chunk: Dictionary) -> bool:
	var all_ok: bool = true
	var global_road_cells: Dictionary = {}

	for chunk in chunks:
		var road_cells: Array[Vector2i] = []
		for cell in chunk.cells:
			if cell == null:
				return false
			if cell.type == CellData.CellType.ROAD:
				road_cells.append(cell.local_pos)
				global_road_cells[cell.world_pos] = true
				# Verifica se nenhuma borda sem porta virou pista
				if chunk.is_border_local(cell.local_pos) and not chunk.is_port_local(cell.local_pos):
					all_ok = false
			elif cell.type == CellData.CellType.HOUSE or cell.type == CellData.CellType.EMPTY or (cell.is_special_building() and cell.special_size == 1):
				# Verifica acessibilidade a uma pista dentro da própria chunk
				var has_road: bool = false
				for d in DIRS:
					var nb: CellData = chunk.get_cell(cell.local_pos + (d["vec"] as Vector2i))
					if nb != null and nb.type == CellData.CellType.ROAD:
						has_road = true
						break
				if not has_road:
					all_ok = false

		# Conectividade interna por BFS
		if not road_cells.is_empty():
			var visited: Dictionary = {road_cells[0]: true}
			var queue: Array[Vector2i] = [road_cells[0]]
			while not queue.is_empty():
				var cur: Vector2i = queue.pop_front()
				for d in DIRS:
					var nxt: Vector2i = cur + (d["vec"] as Vector2i)
					if visited.has(nxt):
						continue
					var nc: CellData = chunk.get_cell(nxt)
					if nc != null and nc.type == CellData.CellType.ROAD:
						visited[nxt] = true
						queue.append(nxt)
			if visited.size() != road_cells.size():
				all_ok = false

		# Verifica correspondência simétrica de portas com vizinhas
		for d in DIRS:
			var dir_key: String = d["key"]
			var opp_key: String = d["opp"]
			var nb_coord: Vector2i = chunk.grid_pos + (d["vec"] as Vector2i)
			var ports: Array = chunk.edge_ports.get(dir_key, [])
			if not coord_to_chunk.has(nb_coord):
				if not ports.is_empty():
					all_ok = false
				continue
			var nb_chunk: ChunkData = coord_to_chunk[nb_coord]
			for p_val in ports:
				var idx: int = int(p_val)
				if not nb_chunk.has_edge_port(opp_key, idx):
					all_ok = false

	# Conectividade global por BFS entre todas as células de pista do mapa
	if not global_road_cells.is_empty():
		var keys: Array = global_road_cells.keys()
		var start_w: Vector2i = keys[0]
		var g_visited: Dictionary = {start_w: true}
		var g_queue: Array[Vector2i] = [start_w]
		while not g_queue.is_empty():
			var cur_w: Vector2i = g_queue.pop_front()
			for d in DIRS:
				var nxt_w: Vector2i = cur_w + (d["vec"] as Vector2i)
				if global_road_cells.has(nxt_w) and not g_visited.has(nxt_w):
					g_visited[nxt_w] = true
					g_queue.append(nxt_w)
		if g_visited.size() != global_road_cells.size():
			all_ok = false

	return all_ok


static func _shuffle_int_array(arr: Array[int], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _shuffle_vec2i_array(arr: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Vector2i = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
