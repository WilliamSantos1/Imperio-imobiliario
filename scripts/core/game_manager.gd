class_name GameManager
extends Node
## Orquestrador central: conecta mapa, câmera, economia, tempo, propriedades, inventário,
## desbloqueio de regiões, UI e persistência.

@export var map_config: MapConfig
@export var game_config: GameConfig

@onready var map_manager: MapManager = $MapManager
@onready var chunk_manager: ChunkManager = $ChunkManager
@onready var camera_controller: CameraController = $CameraController
@onready var economy_manager: EconomyManager = $EconomyManager
@onready var property_manager: PropertyManager = $PropertyManager
@onready var inventory_manager: InventoryManager = $InventoryManager
@onready var time_manager: TimeManager = $TimeManager
@onready var unlock_manager: UnlockManager = $UnlockManager
@onready var pet_manager: PetManager = $PetManager
@onready var ui_manager: UIManager = $UIManager
@onready var pet_debug: PetDebug = $PetDebug

var _last_selected_cell: CellData = null
var _last_selected_prop: PropertyData = null
var _pending_monthly_summary: Dictionary = {}


func _ready() -> void:
	_ensure_configs()
	_wire_signals()

	camera_controller.configure(game_config)
	map_manager.setup(chunk_manager, property_manager, map_config.tile_size)
	pet_manager.setup(inventory_manager)
	ui_manager.setup(self)
	pet_debug.setup(pet_manager)

	# Inicia automaticamente uma nova partida (usuário pode carregar save pelo menu da UI)
	start_new_game()


func _ensure_configs() -> void:
	if map_config == null:
		var loaded_map: Resource = load("res://resources/default_map_config.tres")
		map_config = (loaded_map as MapConfig) if loaded_map is MapConfig else MapConfig.new()
	if game_config == null:
		var loaded_game: Resource = load("res://resources/default_game_config.tres")
		game_config = (loaded_game as GameConfig) if loaded_game is GameConfig else GameConfig.new()
	game_config.ensure_defaults()


func _wire_signals() -> void:
	camera_controller.map_clicked.connect(map_manager.handle_click_at_pixel)
	camera_controller.map_hovered.connect(map_manager.set_hovered_pixel)
	camera_controller.zoom_changed.connect(ui_manager.update_zoom_label)
	camera_controller.zoom_changed.connect(func(_z: float) -> void: map_manager.request_overlay_redraw())

	map_manager.cell_clicked.connect(_on_cell_clicked)
	map_manager.locked_frontier_chunk_clicked.connect(_on_locked_frontier_chunk_clicked)
	map_manager.empty_space_clicked.connect(_on_empty_space_clicked)

	chunk_manager.chunk_unlocked.connect(_on_chunk_unlocked)
	chunk_manager.world_rebuilt.connect(_on_world_rebuilt)

	economy_manager.money_changed.connect(_on_money_changed)
	property_manager.properties_changed.connect(_on_properties_changed)
	property_manager.property_updated.connect(_on_property_updated)
	inventory_manager.inventory_changed.connect(ui_manager.refresh_inventory)

	time_manager.date_changed.connect(_on_date_changed)
	time_manager.month_completed.connect(_on_month_completed)
	unlock_manager.objectives_changed.connect(ui_manager.refresh_objectives)


func start_new_game(explicit_seed: int = 0) -> void:
	_last_selected_cell = null
	_last_selected_prop = null

	unlock_manager.configure(game_config)
	economy_manager.reset(game_config.starting_money)
	time_manager.reset(game_config)
	inventory_manager.clear()
	pet_manager.reset()

	chunk_manager.generate_new_world(map_config, explicit_seed)
	unlock_manager.assign_missions_to_chunks(chunk_manager.chunks, chunk_manager.world_seed)
	property_manager.generate_properties_for_world(chunk_manager, game_config, chunk_manager.world_seed, map_config.special_building_bonus_pct)
	inventory_manager.sync_properties(property_manager.get_owned_properties())

	map_manager.redraw_all()
	var bounds: Rect2 = chunk_manager.get_unlocked_world_rect_px(map_config.tile_size)
	camera_controller.configure(game_config)
	camera_controller.set_unlocked_bounds(bounds, true)

	ui_manager.hide_cell_panel()
	ui_manager.refresh_all()
	ui_manager.show_toast("Nova cidade gerada (seed %d). Explore o Setor 01!" % chunk_manager.world_seed, HudTheme.TEXT_GOLD)


func action_buy_property(prop: PropertyData) -> void:
	if prop == null:
		return
	if not property_manager.can_purchase(prop, economy_manager):
		if not prop.is_for_sale():
			ui_manager.show_toast("Esta propriedade já foi adquirida.", HudTheme.TEXT_AMBER)
		else:
			ui_manager.show_toast("Saldo insuficiente para comprar %s." % prop.display_name, HudTheme.TEXT_RED)
		return

	var pt_cfg: PropertyTypeConfig = game_config.get_property_type(prop.property_type_id)
	var days_cost: int = pt_cfg.purchase_days_cost
	var ok: bool = property_manager.purchase_property(prop, economy_manager, time_manager.current_month_index)
	if not ok:
		return

	inventory_manager.sync_properties(property_manager.get_owned_properties())
	ui_manager.show_toast("Comprou %s! (-%d dia(s))" % [prop.display_name, days_cost], HudTheme.TEXT_GREEN)

	# Consome os dias da ação (pode disparar fechamento mensal automático ao passar de 30 dias)
	time_manager.consume_days(days_cost)
	_refresh_selected_panel()
	ui_manager.refresh_objectives()


func action_sell_property(prop: PropertyData) -> void:
	if prop == null or not prop.is_owned_by_player():
		return
	var sale_price: int = property_manager.get_sale_price(prop, game_config)
	var sold: bool = property_manager.sell_property(prop, economy_manager, game_config)
	if not sold:
		return

	inventory_manager.sync_properties(property_manager.get_owned_properties())
	ui_manager.show_toast(
		"Vendeu %s por %s (-%d%% sobre o valor pago)!" % [
			prop.display_name,
			EconomyManager.format_currency(sale_price),
			int(round(game_config.property_sale_loss_pct * 100.0)),
		],
		HudTheme.TEXT_GREEN
	)
	_refresh_selected_panel()
	ui_manager.refresh_objectives()


func action_build_property(prop: PropertyData, target_type_id: String) -> void:
	if prop == null or not prop.is_owned_by_player() or not prop.is_empty_lot():
		return
	var target_cfg: PropertyTypeConfig = game_config.get_property_type(target_type_id)
	if target_cfg == null or target_cfg.house_variant < 0:
		return
	var chunk: ChunkData = chunk_manager.get_chunk_by_id(prop.chunk_id)
	var cost: int = property_manager.get_build_cost(prop, target_cfg, chunk, game_config)
	if not economy_manager.can_afford(cost):
		ui_manager.show_toast(
			"Saldo insuficiente para construir %s (%s)." % [target_cfg.display_name, EconomyManager.format_currency(cost)],
			HudTheme.TEXT_RED
		)
		return

	var days_cost: int = maxi(0, target_cfg.construction_days_cost)
	var built: bool = property_manager.build_property(
		prop, target_cfg, chunk_manager, economy_manager, game_config, map_config.special_building_bonus_pct
	)
	if not built:
		return

	var cell: CellData = chunk_manager.get_cell_at_world(prop.world_pos)
	if cell != null:
		map_manager.refresh_cell(cell)
	inventory_manager.sync_properties(property_manager.get_owned_properties())
	ui_manager.show_toast(
		"Construção concluída: %s em %s! (-%d dia(s) · %s)" % [
			target_cfg.display_name, prop.display_name, days_cost, EconomyManager.format_currency(cost)
		],
		HudTheme.TEXT_GREEN
	)
	# Consome os dias da obra (pode disparar fechamento mensal automático)
	if days_cost > 0:
		time_manager.consume_days(days_cost)
	_refresh_selected_panel()
	ui_manager.refresh_all()
	ui_manager.refresh_objectives()


func action_demolish_property(prop: PropertyData) -> void:
	if prop == null or not prop.is_owned_by_player() or prop.is_empty_lot():
		return
	var demolished: bool = property_manager.demolish_property(
		prop, chunk_manager, game_config, map_config.special_building_bonus_pct
	)
	if not demolished:
		return

	var cell: CellData = chunk_manager.get_cell_at_world(prop.world_pos)
	if cell != null:
		map_manager.refresh_cell(cell)
	inventory_manager.sync_properties(property_manager.get_owned_properties())
	ui_manager.show_toast(
		"Construção de %s demolida: o lote agora é um Terreno Vazio." % prop.display_name,
		HudTheme.TEXT_AMBER
	)
	_refresh_selected_panel()
	ui_manager.refresh_all()
	ui_manager.refresh_objectives()


func action_find_tenant(prop: PropertyData) -> void:
	if prop == null or not prop.is_owned_by_player():
		return
	if prop.occupancy_state != PropertyData.OccupancyState.VACANT:
		return

	var pt_cfg: PropertyTypeConfig = game_config.get_property_type(prop.property_type_id)
	var days_cost: int = pt_cfg.marketing_days_cost
	var rented: bool = property_manager.try_find_tenant(prop, game_config)

	if rented:
		inventory_manager.sync_properties(property_manager.get_owned_properties())
		ui_manager.show_toast("Inquilino encontrado para %s! (-%d dia(s))" % [prop.display_name, days_cost], HudTheme.TEXT_GREEN)
	else:
		ui_manager.show_toast("Nenhum inquilino interessado desta vez. (-%d dia(s))" % days_cost, HudTheme.TEXT_AMBER)

	time_manager.consume_days(days_cost)
	_refresh_selected_panel()
	ui_manager.refresh_objectives()


func action_advance_month_manual() -> void:
	var advanced: bool = time_manager.advance_month_manual()
	if not advanced:
		ui_manager.show_toast("Aguarde a conclusão do mês atual.", HudTheme.TEXT_AMBER)


func action_focus_chunk(chunk_id: int) -> void:
	var chunk: ChunkData = chunk_manager.get_chunk_by_id(chunk_id)
	if chunk == null:
		return
	camera_controller.focus_on_world_pixel(_get_chunk_center_px(chunk))


func _get_chunk_center_px(chunk: ChunkData) -> Vector2:
	var origin: Vector2i = chunk.get_origin_cell()
	return Vector2(
		(origin.x + chunk.cols * 0.5) * map_config.tile_size,
		(origin.y + chunk.rows * 0.5) * map_config.tile_size
	)


func action_unlock_chunk(chunk_id: int) -> void:
	var target_chunk: ChunkData = chunk_manager.get_chunk_by_id(chunk_id)
	if target_chunk == null:
		return
	var ok: bool = unlock_manager.unlock_specific_chunk(
		target_chunk,
		chunk_manager,
		property_manager,
		economy_manager,
		time_manager
	)
	if not ok:
		ui_manager.show_toast("Missão deste setor ainda não concluída.", HudTheme.TEXT_AMBER)
		return

	var obj: UnlockObjectiveConfig = unlock_manager.get_objective_by_id(target_chunk.unlock_objective_id)
	var msg: String = "Região desbloqueada: %s (Tier %d)!" % [target_chunk.display_name, target_chunk.tier]
	if obj != null and obj.reward_bonus_money > 0:
		msg += " (+%s)" % EconomyManager.format_currency(obj.reward_bonus_money)
	ui_manager.show_toast(msg, HudTheme.TEXT_GOLD)

	# Desbloquear setor não consome dias.
	camera_controller.focus_on_world_pixel(_get_chunk_center_px(target_chunk))
	ui_manager.refresh_all()


func action_claim_objective(objective_id: String) -> void:
	var target_obj: UnlockObjectiveConfig = null
	for obj in unlock_manager.objectives:
		if obj.objective_id == objective_id:
			target_obj = obj
			break
	if target_obj == null:
		return

	var unlocked: ChunkData = unlock_manager.claim_objective(
		objective_id,
		chunk_manager,
		property_manager,
		economy_manager,
		time_manager
	)
	if unlocked == null:
		ui_manager.show_toast("Objetivo ainda não concluído ou sem setores bloqueados.", HudTheme.TEXT_AMBER)
		return

	var msg: String = "Região desbloqueada: %s!" % unlocked.display_name
	if target_obj.reward_bonus_money > 0:
		msg += " (+%s)" % EconomyManager.format_currency(target_obj.reward_bonus_money)
	ui_manager.show_toast(msg, HudTheme.TEXT_GOLD)

	# Desbloquear setor não consome dias; foca suavemente no centro do novo setor liberado.
	camera_controller.focus_on_world_pixel(_get_chunk_center_px(unlocked))
	ui_manager.refresh_all()


func action_focus_property(property_id: String) -> void:
	var prop: PropertyData = property_manager.get_property_by_id(property_id)
	if prop == null:
		return
	var center_px: Vector2 = map_manager.world_pos_to_pixel_center(prop.world_pos)
	camera_controller.focus_on_world_pixel(center_px)
	map_manager.select_property(prop)


func action_save_game() -> void:
	var res: Dictionary = SaveManager.save_game(
		chunk_manager,
		economy_manager,
		time_manager,
		property_manager,
		inventory_manager,
		unlock_manager,
		camera_controller,
		map_config,
		SaveManager.DEFAULT_SAVE_PATH,
		pet_manager
	)
	if bool(res.get("ok", false)):
		ui_manager.show_toast("Partida salva com sucesso!", HudTheme.TEXT_GREEN)
	else:
		ui_manager.show_toast(String(res.get("error", "Erro ao salvar.")), HudTheme.TEXT_RED)


func action_load_game() -> void:
	var res: Dictionary = SaveManager.load_game()
	if not bool(res.get("ok", false)):
		ui_manager.show_toast(String(res.get("error", "Erro ao carregar.")), HudTheme.TEXT_RED)
		return

	var data: Dictionary = res["data"]
	var source_version: int = int(res.get("version", 1))
	var saved_map_cfg: Variant = data.get("map_config", {})
	if typeof(saved_map_cfg) == TYPE_DICTIONARY:
		var mc: Dictionary = saved_map_cfg
		map_config.total_chunks = int(mc.get("total_chunks", map_config.total_chunks))
		map_config.chunk_cols = int(mc.get("chunk_cols", map_config.chunk_cols))
		map_config.chunk_rows = int(mc.get("chunk_rows", map_config.chunk_rows))
		map_config.tile_size = int(mc.get("tile_size", map_config.tile_size))

	var saved_seed: int = int(data.get("world_seed", 0))
	var saved_chunks: Array = data.get("chunks", [])
	var saved_props: Array = data.get("properties", [])
	var saved_inv: Array = data.get("inventory", [])
	var saved_pets_raw: Variant = data.get("pets", {})
	var saved_pets: Dictionary = saved_pets_raw if typeof(saved_pets_raw) == TYPE_DICTIONARY else {}
	var saved_econ: Dictionary = data.get("economy", {})
	var saved_time: Dictionary = data.get("time", {})
	var saved_unlocks: Dictionary = data.get("unlocks", {})
	var saved_cam: Dictionary = data.get("camera", {})

	chunk_manager.load_from_data(saved_seed, saved_chunks)
	property_manager.load_from_data(saved_props)
	# Reaplica a regra vigente (base fixa x renda da chunk x prédios especiais); migra saves v1.
	property_manager.refresh_property_values_from_map(
		chunk_manager, game_config, map_config.special_building_bonus_pct
	)
	economy_manager.from_dict(saved_econ)
	time_manager.from_dict(saved_time)
	unlock_manager.configure(game_config)
	unlock_manager.from_dict(saved_unlocks)
	inventory_manager.load_from_data(saved_inv)
	pet_manager.from_dict(saved_pets)
	inventory_manager.sync_properties(property_manager.get_owned_properties())

	map_manager.setup(chunk_manager, property_manager, map_config.tile_size)
	var bounds: Rect2 = chunk_manager.get_unlocked_world_rect_px(map_config.tile_size)
	camera_controller.set_unlocked_bounds(bounds, false)
	camera_controller.set_camera_state(
		Vector2(float(saved_cam.get("x", bounds.get_center().x)), float(saved_cam.get("y", bounds.get_center().y))),
		float(saved_cam.get("zoom", game_config.camera_zoom_initial))
	)

	_last_selected_cell = null
	_last_selected_prop = null
	ui_manager.hide_cell_panel()
	ui_manager.refresh_all()
	var load_msg: String = "Partida carregada (seed %d)!" % saved_seed
	if source_version < SaveManager.SAVE_VERSION:
		load_msg = "Partida carregada (seed %d, save v%d migrado para v%d)!" % [
			saved_seed, source_version, SaveManager.SAVE_VERSION
		]
	ui_manager.show_toast(load_msg, HudTheme.TEXT_GREEN)


func get_property_type_config(type_id: String) -> PropertyTypeConfig:
	return game_config.get_property_type(type_id)


func _on_cell_clicked(cell_data: CellData, property_data: PropertyData) -> void:
	_last_selected_cell = cell_data
	_last_selected_prop = property_data
	var chunk: ChunkData = chunk_manager.get_chunk_by_id(cell_data.chunk_id)
	ui_manager.show_cell_panel(cell_data, property_data, chunk)


func _on_locked_frontier_chunk_clicked(chunk: ChunkData) -> void:
	_last_selected_cell = null
	_last_selected_prop = null
	ui_manager.show_locked_chunk_panel(chunk)


func _on_empty_space_clicked() -> void:
	_last_selected_cell = null
	_last_selected_prop = null
	ui_manager.hide_cell_panel()


func _refresh_selected_panel() -> void:
	if _last_selected_cell != null:
		var chunk: ChunkData = chunk_manager.get_chunk_by_id(_last_selected_cell.chunk_id)
		var prop: PropertyData = property_manager.get_property_by_id(_last_selected_cell.property_id) if _last_selected_cell.has_property() else null
		_last_selected_prop = prop
		ui_manager.show_cell_panel(_last_selected_cell, prop, chunk)


func _on_chunk_unlocked(_chunk: ChunkData) -> void:
	var bounds: Rect2 = chunk_manager.get_unlocked_world_rect_px(map_config.tile_size)
	camera_controller.set_unlocked_bounds(bounds, false)
	ui_manager.refresh_hud_stats()


func _on_world_rebuilt() -> void:
	var bounds: Rect2 = chunk_manager.get_unlocked_world_rect_px(map_config.tile_size)
	camera_controller.set_unlocked_bounds(bounds, true)


func _on_money_changed(_new_balance: int, _delta: int, _reason: String) -> void:
	ui_manager.refresh_hud_stats()
	ui_manager.refresh_objectives()
	if _last_selected_prop != null:
		_refresh_selected_panel()


func _on_properties_changed() -> void:
	ui_manager.refresh_hud_stats()
	ui_manager.refresh_objectives()


func _on_property_updated(prop: PropertyData) -> void:
	if _last_selected_prop != null and prop.property_id == _last_selected_prop.property_id:
		_refresh_selected_panel()


func _on_date_changed(_day: int, _month: int, _year: int, _days_per_month: int) -> void:
	ui_manager.refresh_date()


func _on_month_completed(_completed_month_index: int, completed_label: String) -> void:
	economy_manager.begin_monthly_cycle()
	var summary: Dictionary = property_manager.process_monthly_cycle(economy_manager, game_config)
	summary["month_label"] = completed_label
	_pending_monthly_summary = summary

	inventory_manager.sync_properties(property_manager.get_owned_properties())
	ui_manager.refresh_all()
	ui_manager.show_monthly_summary(_pending_monthly_summary)
	var forced_raw: Array = summary.get("forced_sales", [])
	if not forced_raw.is_empty():
		ui_manager.show_toast(
			"Saldo insuficiente para as taxas: %d imóvel(is) vendido(s) automaticamente." % forced_raw.size(),
			HudTheme.TEXT_AMBER
		)
