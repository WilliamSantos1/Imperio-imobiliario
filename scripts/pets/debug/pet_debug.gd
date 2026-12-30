class_name PetDebug
extends CanvasLayer
## Debug Mode de Pets (ferramenta de desenvolvedor, atalho F9).
## Edita uma cópia isolada do pet (duplicada antes de editar), atualiza preview/atributos em
## tempo real, compara elementos lado a lado, testa texturas/aura e salva um Resource `.tres`.

const SAVE_DEFAULT_DIR: String = "res://resources/pets/saved"

var _pet_manager: PetManager = null
var _root: Control = null
var _panel: PanelContainer = null
var _working_pet: PetInstance = null

var _preview: PetVisual = null
var _compare_row: HBoxContainer = null
var _compare_items: Array = []

var _name_edit: LineEdit = null
var _level_spin: SpinBox = null
var _hp_spin: SpinBox = null
var _damage_spin: SpinBox = null
var _speed_spin: SpinBox = null
var _potential_spin: SpinBox = null
var _rarity_option: OptionButton = null
var _element_option: OptionButton = null
var _species_label: Label = null
var _skills_label: Label = null
var _stats_label: Label = null
var _breakdown_label: Label = null

var _texture_option: OptionButton = null
var _texture_intensity_slider: HSlider = null
var _texture_intensity_value: Label = null
var _texture_scale_slider: HSlider = null
var _texture_scale_value: Label = null

var _aura_check: CheckBox = null
var _aura_preset_option: OptionButton = null
var _aura_style_option: OptionButton = null
var _aura_color_btn: ColorPickerButton = null
var _aura_intensity_slider: HSlider = null
var _aura_intensity_value: Label = null
var _aura_size_slider: HSlider = null
var _aura_size_value: Label = null

var _save_path_edit: LineEdit = null
var _status_label: Label = null

var _element_ids: Array[String] = []
var _texture_ids: Array[String] = []
var _aura_preset_ids: Array[String] = []
var _last_default_save_path: String = ""
var _syncing: bool = false


func _init() -> void:
	layer = 20


func _ready() -> void:
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_F9:
		toggle_debug()
		get_viewport().set_input_as_handled()
		return
	if is_open() and key_event.keycode == KEY_ESCAPE:
		close_debug()
		get_viewport().set_input_as_handled()


func setup(pet_manager: PetManager) -> void:
	_pet_manager = pet_manager
	_build_ui()


func is_open() -> bool:
	return _root != null and _root.visible


func toggle_debug() -> void:
	if is_open():
		close_debug()
	else:
		open_debug()


func open_debug() -> void:
	if _root == null:
		return
	_ensure_working_pet()
	if _compare_items.is_empty():
		_rebuild_element_comparison()
	_sync_controls_from_pet()
	_refresh_all()
	_root.visible = true


func close_debug() -> void:
	if _root != null:
		_root.visible = false


## Define o pet de origem para edição (sempre duplicado para isolar os dados originais).
func set_source_pet(pet: PetInstance) -> void:
	if pet == null:
		return
	_working_pet = pet.duplicate_for_edit()
	if _root == null:
		return
	if _save_path_edit != null:
		_save_path_edit.text = ""
		_last_default_save_path = ""
		if _status_label != null:
			_status_label.text = ""
	_rebuild_element_comparison()
	_sync_controls_from_pet()
	_refresh_all()


func get_working_pet() -> PetInstance:
	return _working_pet


func save_current_pet(path_override: String = "") -> Dictionary:
	if _working_pet == null:
		return {"ok": false, "error": "Nenhum pet em edição."}
	var target_path: String = path_override.strip_edges()
	if target_path.is_empty() and _save_path_edit != null:
		target_path = _save_path_edit.text.strip_edges()
	var result: Dictionary = PetCatalog.save_pet_resource(_working_pet, target_path)
	if result.get("ok", false):
		if _save_path_edit != null and path_override.strip_edges().is_empty():
			_save_path_edit.text = String(result.get("path", target_path))
		_set_status("Pet salvo em %s" % String(result.get("path", target_path)), HudTheme.TEXT_GREEN)
	else:
		_set_status(String(result.get("error", "Erro ao salvar.")), HudTheme.TEXT_RED)
	return result


# --- Construção da interface ---

func _build_ui() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = -530.0
	_panel.offset_right = 530.0
	_panel.offset_top = -330.0
	_panel.offset_bottom = 330.0
	_panel.add_theme_stylebox_override(
		"panel",
		HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_ACCENT, 12, 2, 16, 12)
	)
	_root.add_child(_panel)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 8)
	_panel.add_child(main_vbox)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	var title: Label = HudTheme.make_label("DEBUG MODE DE PETS", 15, HudTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(HudTheme.make_label("F9 abre/fecha · Esc fecha", 11, HudTheme.TEXT_MUTED))
	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	HudTheme.style_button(close_btn, Color(0, 0, 0, 0), HudTheme.BG_HOVER, HudTheme.TEXT_MUTED, 12, Color(0, 0, 0, 0))
	close_btn.pressed.connect(close_debug)
	header.add_child(close_btn)
	main_vbox.add_child(header)

	main_vbox.add_child(HudTheme.make_label(
		"Edição em cópia isolada: mudanças aqui não alteram outros pets até salvar em .tres.",
		11, HudTheme.TEXT_MUTED, true
	))

	var body: HBoxContainer = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	main_vbox.add_child(body)

	_build_left_column(body)
	_build_right_column(body)
	_populate_catalog_options()
	_ensure_working_pet()
	_rebuild_element_comparison()
	_sync_controls_from_pet()
	_refresh_all()


func _build_left_column(parent: HBoxContainer) -> void:
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size = Vector2(320, 0)
	left.add_theme_constant_override("separation", 6)
	parent.add_child(left)

	_preview = PetVisual.new()
	_preview.custom_minimum_size = Vector2(300, 250)
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	left.add_child(_preview)

	_species_label = HudTheme.make_label("", 11, HudTheme.TEXT_MUTED, true)
	left.add_child(_species_label)
	_skills_label = HudTheme.make_label("", 11, HudTheme.TEXT_MUTED, true)
	left.add_child(_skills_label)
	_stats_label = HudTheme.make_label("", 13, HudTheme.TEXT_GREEN, true)
	left.add_child(_stats_label)
	_breakdown_label = HudTheme.make_label("", 10, HudTheme.TEXT_MUTED, true)
	left.add_child(_breakdown_label)

	left.add_child(HudTheme.make_label("ELEMENTOS — comparação lado a lado", 11, HudTheme.TEXT_GOLD))
	var compare_scroll: ScrollContainer = ScrollContainer.new()
	compare_scroll.custom_minimum_size = Vector2(0, 122)
	compare_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(compare_scroll)
	_compare_row = HBoxContainer.new()
	_compare_row.add_theme_constant_override("separation", 4)
	_compare_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	compare_scroll.add_child(_compare_row)


func _build_right_column(parent: HBoxContainer) -> void:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)

	var right: VBoxContainer = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	scroll.add_child(right)

	# --- Atributos ---
	right.add_child(HudTheme.make_label("ATRIBUTOS", 12, HudTheme.TEXT_GOLD))
	var attr_grid: GridContainer = GridContainer.new()
	attr_grid.columns = 2
	attr_grid.add_theme_constant_override("h_separation", 10)
	attr_grid.add_theme_constant_override("v_separation", 4)
	right.add_child(attr_grid)

	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.text_changed.connect(_on_name_changed)
	_add_grid_row(attr_grid, "Nome", _name_edit)

	_level_spin = _make_spin(1.0, 999.0, 1.0)
	_level_spin.value_changed.connect(_on_level_changed)
	_add_grid_row(attr_grid, "Nível", _level_spin)

	_hp_spin = _make_spin(1.0, 99999.0, 1.0)
	_hp_spin.value_changed.connect(_on_hp_changed)
	_add_grid_row(attr_grid, "HP base", _hp_spin)

	_damage_spin = _make_spin(0.0, 99999.0, 1.0)
	_damage_spin.value_changed.connect(_on_damage_changed)
	_add_grid_row(attr_grid, "Dano base", _damage_spin)

	_speed_spin = _make_spin(0.1, 20.0, 0.05)
	_speed_spin.value_changed.connect(_on_speed_changed)
	_add_grid_row(attr_grid, "Vel. ataque base", _speed_spin)

	_potential_spin = _make_spin(0.0, 5.0, 1.0)
	_potential_spin.value_changed.connect(_on_potential_changed)
	_add_grid_row(attr_grid, "Potencial (0–5 ★)", _potential_spin)

	_rarity_option = OptionButton.new()
	for rarity_label in PetInstance.RARITY_LABELS:
		_rarity_option.add_item(rarity_label)
	_rarity_option.item_selected.connect(_on_rarity_selected)
	_add_grid_row(attr_grid, "Raridade", _rarity_option)

	_element_option = OptionButton.new()
	_element_option.item_selected.connect(_on_element_selected)
	_add_grid_row(attr_grid, "Elemento", _element_option)

	# --- Textura ---
	right.add_child(HudTheme.make_label("TEXTURA", 12, HudTheme.TEXT_GOLD))
	var tex_grid: GridContainer = GridContainer.new()
	tex_grid.columns = 2
	tex_grid.add_theme_constant_override("h_separation", 10)
	tex_grid.add_theme_constant_override("v_separation", 4)
	right.add_child(tex_grid)

	_texture_option = OptionButton.new()
	_texture_option.item_selected.connect(_on_texture_selected)
	_add_grid_row(tex_grid, "Textura", _texture_option)

	var tex_int_row: Array = _make_slider_row(tex_grid, "Intensidade", 0.0, 1.0, 0.01)
	_texture_intensity_slider = tex_int_row[0]
	_texture_intensity_value = tex_int_row[1]
	_texture_intensity_slider.value_changed.connect(_on_texture_intensity_changed)

	var tex_scale_row: Array = _make_slider_row(tex_grid, "Escala", 0.25, 4.0, 0.05)
	_texture_scale_slider = tex_scale_row[0]
	_texture_scale_value = tex_scale_row[1]
	_texture_scale_slider.value_changed.connect(_on_texture_scale_changed)

	# --- Aura ---
	right.add_child(HudTheme.make_label("AURA", 12, HudTheme.TEXT_GOLD))
	var aura_grid: GridContainer = GridContainer.new()
	aura_grid.columns = 2
	aura_grid.add_theme_constant_override("h_separation", 10)
	aura_grid.add_theme_constant_override("v_separation", 4)
	right.add_child(aura_grid)

	_aura_check = CheckBox.new()
	_aura_check.text = "Ativar aura"
	_aura_check.toggled.connect(_on_aura_toggled)
	_add_grid_row(aura_grid, "Estado", _aura_check)

	_aura_preset_option = OptionButton.new()
	_aura_preset_option.item_selected.connect(_on_aura_preset_selected)
	_add_grid_row(aura_grid, "Aura pronta", _aura_preset_option)

	_aura_style_option = OptionButton.new()
	for style_label in PetAuraData.STYLE_LABELS:
		_aura_style_option.add_item(style_label)
	_aura_style_option.item_selected.connect(_on_aura_style_selected)
	_add_grid_row(aura_grid, "Estilo", _aura_style_option)

	_aura_color_btn = ColorPickerButton.new()
	_aura_color_btn.custom_minimum_size = Vector2(70, 26)
	_aura_color_btn.color = Color(1.0, 0.62, 0.22, 1.0)
	_aura_color_btn.color_changed.connect(_on_aura_color_changed)
	_add_grid_row(aura_grid, "Cor", _aura_color_btn)

	var aura_int_row: Array = _make_slider_row(aura_grid, "Intensidade", 0.0, 3.0, 0.05)
	_aura_intensity_slider = aura_int_row[0]
	_aura_intensity_value = aura_int_row[1]
	_aura_intensity_slider.value_changed.connect(_on_aura_intensity_changed)

	var aura_size_row: Array = _make_slider_row(aura_grid, "Tamanho", 0.0, 64.0, 1.0)
	_aura_size_slider = aura_size_row[0]
	_aura_size_value = aura_size_row[1]
	_aura_size_slider.value_changed.connect(_on_aura_size_changed)

	# --- Salvar/exportar ---
	right.add_child(HudTheme.make_label("SALVAR / EXPORTAR", 12, HudTheme.TEXT_GOLD))
	var save_row: HBoxContainer = HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 6)
	right.add_child(save_row)
	_save_path_edit = LineEdit.new()
	_save_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_path_edit.text = ""
	_save_path_edit.text_changed.connect(func(_t: String) -> void: pass)
	save_row.add_child(_save_path_edit)
	var save_btn: Button = Button.new()
	save_btn.text = "Salvar .tres"
	HudTheme.style_button(save_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 12, HudTheme.BORDER_ACCENT)
	save_btn.pressed.connect(_on_save_pressed)
	save_row.add_child(save_btn)

	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 6)
	right.add_child(action_row)
	var reload_btn: Button = Button.new()
	reload_btn.text = "Recarregar do jogo"
	reload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudTheme.style_button(reload_btn)
	reload_btn.pressed.connect(_on_reload_pressed)
	action_row.add_child(reload_btn)
	var add_copy_btn: Button = Button.new()
	add_copy_btn.text = "Adicionar cópia ao jogador"
	add_copy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	HudTheme.style_button(add_copy_btn)
	add_copy_btn.pressed.connect(_on_add_copy_pressed)
	action_row.add_child(add_copy_btn)

	_status_label = HudTheme.make_label("", 11, HudTheme.TEXT_MUTED, true)
	right.add_child(_status_label)


func _make_spin(min_value: float, max_value: float, step: float) -> SpinBox:
	var spin: SpinBox = SpinBox.new()
	spin.min_value = min_value
	spin.max_value = max_value
	spin.step = step
	spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return spin


func _add_grid_row(grid: GridContainer, label_text: String, control: Control) -> void:
	grid.add_child(HudTheme.make_label(label_text, 11, HudTheme.TEXT_MUTED))
	if control.size_flags_horizontal == Control.SIZE_FILL:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(control)


func _make_slider_row(grid: GridContainer, label_text: String, min_value: float, max_value: float, step: float) -> Array:
	var box: HBoxContainer = HBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	var slider: HSlider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(slider)
	var value_label: Label = HudTheme.make_label("0", 11, HudTheme.TEXT_PRIMARY)
	value_label.custom_minimum_size = Vector2(42, 0)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(value_label)
	grid.add_child(HudTheme.make_label(label_text, 11, HudTheme.TEXT_MUTED))
	grid.add_child(box)
	return [slider, value_label]


func _populate_catalog_options() -> void:
	_element_ids.clear()
	_element_option.clear()
	for element in PetCatalog.get_elements():
		_element_ids.append(element.element_id)
		_element_option.add_item(element.display_name)
	if _element_option.item_count == 0:
		_element_ids.append("fogo")
		_element_option.add_item("Fogo")

	_texture_ids.clear()
	_texture_option.clear()
	_texture_ids.append("")
	_texture_option.add_item("Nenhuma")
	for texture_data in PetCatalog.get_textures():
		_texture_ids.append(texture_data.texture_id)
		_texture_option.add_item(texture_data.display_name)

	_aura_preset_ids.clear()
	_aura_preset_option.clear()
	_aura_preset_ids.append("")
	_aura_preset_option.add_item("Personalizada")
	for aura in PetCatalog.get_auras():
		_aura_preset_ids.append(aura.aura_id)
		_aura_preset_option.add_item(aura.display_name)


# --- Sincronização e preview ---

func _ensure_working_pet() -> void:
	if _working_pet != null:
		return
	var source: PetInstance = _pet_manager.get_selected_pet() if _pet_manager != null else null
	if source != null:
		_working_pet = source.duplicate_for_edit()
	else:
		_working_pet = PetInstance.create_from_species(PetCatalog.get_default_species(), "pet_debug")
		var default_element: PetElementData = PetCatalog.get_element(_working_pet.element_id)
		if default_element == null:
			_working_pet.element_id = "fogo"


func _sync_controls_from_pet() -> void:
	if _working_pet == null or _root == null:
		return
	_syncing = true
	var pet: PetInstance = _working_pet
	var data: PetData = pet.data if pet.data != null else PetData.new()
	var balance: PetBalanceConfig = PetCatalog.get_balance_config()

	_name_edit.text = pet.name
	_level_spin.max_value = float(balance.max_level)
	_level_spin.value = float(clampi(pet.level, 1, balance.max_level))
	_hp_spin.value = float(maxi(1, data.base_hp))
	_damage_spin.value = float(maxi(0, data.base_damage))
	_speed_spin.value = float(maxf(0.1, data.base_attack_speed))
	_potential_spin.max_value = float(balance.max_potential)
	_potential_spin.min_value = float(balance.min_potential)
	_potential_spin.value = float(clampi(pet.potential, balance.min_potential, balance.max_potential))
	_rarity_option.select(clampi(int(pet.rarity), 0, _rarity_option.item_count - 1))

	var elem_idx: int = _element_ids.find(pet.element_id)
	if elem_idx >= 0:
		_element_option.select(elem_idx)
	elif _element_option.item_count > 0:
		_element_option.select(0)

	var tex_idx: int = _texture_ids.find(pet.texture_id)
	if tex_idx < 0:
		tex_idx = 0
	_texture_option.select(tex_idx)
	_texture_intensity_slider.value = clampf(pet.texture_intensity, 0.0, 1.0)
	_texture_scale_slider.value = clampf(pet.texture_scale, 0.25, 4.0)
	_update_texture_value_labels()

	var aura: PetAuraData = pet.aura
	_aura_check.button_pressed = aura != null and aura.enabled
	var preset_idx: int = _aura_preset_ids.find(aura.aura_id) if aura != null else 0
	if preset_idx < 0:
		preset_idx = 0
	_aura_preset_option.select(preset_idx)
	if aura != null:
		_aura_style_option.select(clampi(int(aura.style), 0, _aura_style_option.item_count - 1))
		_aura_color_btn.color = aura.color
		_aura_intensity_slider.value = clampf(aura.intensity, 0.0, 3.0)
		_aura_size_slider.value = clampf(aura.size, 0.0, 64.0)
	else:
		_aura_style_option.select(0)
		_aura_color_btn.color = Color(1.0, 0.62, 0.22, 1.0)
		_aura_intensity_slider.value = 1.0
		_aura_size_slider.value = 14.0
	_update_aura_value_labels()

	var default_path: String = _make_default_save_path()
	if _save_path_edit.text.strip_edges().is_empty() or _save_path_edit.text == _last_default_save_path:
		_save_path_edit.text = default_path
	_last_default_save_path = default_path
	_syncing = false


func _make_default_save_path() -> String:
	var slug: String = "pet_debug"
	if _working_pet != null:
		if not _working_pet.instance_id.is_empty():
			slug = _working_pet.instance_id
		elif not _working_pet.get_display_name().is_empty():
			slug = _working_pet.get_display_name().to_lower().replace(" ", "_")
	return "%s/%s.tres" % [SAVE_DEFAULT_DIR, slug]


func _refresh_all() -> void:
	if _working_pet == null or _root == null:
		return
	_preview.apply_pet(_working_pet)
	_update_compare_previews()
	_update_info_labels()


func _update_info_labels() -> void:
	if _working_pet == null:
		return
	var data: PetData = _working_pet.data if _working_pet.data != null else PetData.new()
	var species_name: String = data.display_name if not data.display_name.is_empty() else "Pet"
	_species_label.text = "Espécie: %s (%s) · ID: %s" % [
		species_name,
		data.species_id,
		_working_pet.instance_id if not _working_pet.instance_id.is_empty() else "—",
	]
	var skill_names: PackedStringArray = PackedStringArray()
	for skill in _working_pet.get_skills():
		if skill != null:
			skill_names.append(skill.display_name if not skill.display_name.is_empty() else skill.skill_id)
	_skills_label.text = "Habilidades: %s" % ("nenhuma" if skill_names.is_empty() else ", ".join(skill_names))

	var stats: Dictionary = PetStatCalculator.calculate(_working_pet, PetCatalog.get_balance_config())
	_stats_label.text = "ATRIBUTOS FINAIS\nHP %d · Dano %d · Vel. ataque %.2f/s" % [
		int(stats.get("hp", 0)),
		int(stats.get("damage", 0)),
		float(stats.get("attack_speed", 0.0)),
	]
	var breakdown: Dictionary = PetStatCalculator.get_breakdown(_working_pet, PetCatalog.get_balance_config())
	var hp_b: Dictionary = breakdown.get("hp", {})
	var dmg_b: Dictionary = breakdown.get("damage", {})
	var spd_b: Dictionary = breakdown.get("attack_speed", {})
	_breakdown_label.text = "HP: %d base + %.0f pot + %.0f nv\nDano: %d base + %.1f pot + %.1f nv\nVel.: %.2f base + %.2f pot + %.2f nv" % [
		int(hp_b.get("base", 0)), float(hp_b.get("potential_bonus", 0.0)), float(hp_b.get("level_bonus", 0.0)),
		int(dmg_b.get("base", 0)), float(dmg_b.get("potential_bonus", 0.0)), float(dmg_b.get("level_bonus", 0.0)),
		float(spd_b.get("base", 0.0)), float(spd_b.get("potential_bonus", 0.0)), float(spd_b.get("level_bonus", 0.0)),
	]


func _rebuild_element_comparison() -> void:
	if _compare_row == null:
		return
	for child in _compare_row.get_children():
		_compare_row.remove_child(child)
		child.queue_free()
	_compare_items.clear()
	for element in PetCatalog.get_elements():
		var box: VBoxContainer = VBoxContainer.new()
		box.custom_minimum_size = Vector2(72, 0)
		box.add_theme_constant_override("separation", 2)
		var visual: PetVisual = PetVisual.new()
		visual.custom_minimum_size = Vector2(72, 72)
		box.add_child(visual)
		var lbl: Label = HudTheme.make_label(element.display_name, 9, HudTheme.TEXT_MUTED)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lbl)
		_compare_row.add_child(box)
		_compare_items.append({"visual": visual, "element": element, "label": lbl})
	_update_compare_previews()


func _update_compare_previews() -> void:
	if _working_pet == null:
		return
	var tex_data: PetTextureData = PetCatalog.get_texture(_working_pet.texture_id)
	for item in _compare_items:
		var visual: PetVisual = item["visual"]
		var element: PetElementData = item["element"]
		var lbl: Label = item["label"]
		visual.set_sprite_texture(_working_pet.get_sprite_texture())
		visual.set_element(element)
		visual.set_texture_layer(
			tex_data,
			_working_pet.texture_intensity if tex_data != null else 0.0,
			_working_pet.texture_scale
		)
		visual.set_aura_config(_working_pet.aura)
		lbl.add_theme_color_override(
			"font_color",
			HudTheme.TEXT_GOLD if element.element_id == _working_pet.element_id else HudTheme.TEXT_MUTED
		)


func _update_texture_value_labels() -> void:
	if _texture_intensity_value != null:
		_texture_intensity_value.text = "%.2f" % _texture_intensity_slider.value
	if _texture_scale_value != null:
		_texture_scale_value.text = "%.2f" % _texture_scale_slider.value


func _update_aura_value_labels() -> void:
	if _aura_intensity_value != null:
		_aura_intensity_value.text = "%.2f" % _aura_intensity_slider.value
	if _aura_size_value != null:
		_aura_size_value.text = "%.0f" % _aura_size_slider.value


func _set_status(message: String, color: Color) -> void:
	if _status_label == null:
		return
	_status_label.text = message
	_status_label.add_theme_color_override("font_color", color)


# --- Handlers de edição ao vivo ---

func _on_name_changed(new_text: String) -> void:
	if _syncing or _working_pet == null:
		return
	_working_pet.name = new_text
	_refresh_all()


func _on_level_changed(value: float) -> void:
	if _syncing or _working_pet == null:
		return
	_working_pet.level = maxi(1, int(value))
	_refresh_all()


func _on_hp_changed(value: float) -> void:
	if _syncing or _working_pet == null:
		return
	if _working_pet.data == null:
		_working_pet.data = PetData.new()
	_working_pet.data.base_hp = maxi(1, int(value))
	_refresh_all()


func _on_damage_changed(value: float) -> void:
	if _syncing or _working_pet == null:
		return
	if _working_pet.data == null:
		_working_pet.data = PetData.new()
	_working_pet.data.base_damage = maxi(0, int(value))
	_refresh_all()


func _on_speed_changed(value: float) -> void:
	if _syncing or _working_pet == null:
		return
	if _working_pet.data == null:
		_working_pet.data = PetData.new()
	_working_pet.data.base_attack_speed = maxf(0.1, float(value))
	_refresh_all()


func _on_potential_changed(value: float) -> void:
	if _syncing or _working_pet == null:
		return
	_working_pet.potential = clampi(int(value), 0, 5)
	_refresh_all()


func _on_rarity_selected(index: int) -> void:
	if _syncing or _working_pet == null:
		return
	_working_pet.rarity = clampi(index, 0, PetInstance.Rarity.size() - 1) as PetInstance.Rarity
	_refresh_all()


func _on_element_selected(index: int) -> void:
	if _syncing or _working_pet == null:
		return
	if index < 0 or index >= _element_ids.size():
		return
	_working_pet.element_id = _element_ids[index]
	_refresh_all()


func _on_texture_selected(index: int) -> void:
	if _syncing or _working_pet == null:
		return
	if index < 0 or index >= _texture_ids.size():
		return
	var chosen_id: String = _texture_ids[index]
	var was_empty: bool = _working_pet.texture_id.is_empty()
	_working_pet.texture_id = chosen_id
	if not chosen_id.is_empty() and was_empty:
		var tex_data: PetTextureData = PetCatalog.get_texture(chosen_id)
		if tex_data != null:
			_working_pet.texture_intensity = clampf(tex_data.default_intensity, 0.0, 1.0)
			_working_pet.texture_scale = clampf(tex_data.default_scale, 0.25, 4.0)
	_sync_controls_from_pet()
	_refresh_all()


func _on_texture_intensity_changed(value: float) -> void:
	_update_texture_value_labels()
	if _syncing or _working_pet == null:
		return
	_working_pet.texture_intensity = clampf(value, 0.0, 1.0)
	_refresh_all()


func _on_texture_scale_changed(value: float) -> void:
	_update_texture_value_labels()
	if _syncing or _working_pet == null:
		return
	_working_pet.texture_scale = clampf(value, 0.25, 4.0)
	_refresh_all()


func _on_aura_toggled(pressed: bool) -> void:
	if _syncing or _working_pet == null:
		return
	var aura: PetAuraData = _working_pet.ensure_own_aura()
	aura.enabled = pressed
	_refresh_all()


func _on_aura_preset_selected(index: int) -> void:
	if _syncing or _working_pet == null:
		return
	if index < 0 or index >= _aura_preset_ids.size():
		return
	var preset_id: String = _aura_preset_ids[index]
	if preset_id.is_empty():
		return
	var preset: PetAuraData = PetCatalog.get_aura(preset_id)
	if preset == null:
		return
	var aura: PetAuraData = _working_pet.ensure_own_aura()
	var copy: PetAuraData = preset.duplicate(true) as PetAuraData
	aura.aura_id = copy.aura_id
	aura.display_name = copy.display_name
	aura.enabled = true
	aura.style = copy.style
	aura.color = copy.color
	aura.intensity = copy.intensity
	aura.size = copy.size
	_sync_controls_from_pet()
	_refresh_all()


func _on_aura_style_selected(index: int) -> void:
	if _syncing or _working_pet == null:
		return
	var aura: PetAuraData = _working_pet.ensure_own_aura()
	aura.style = clampi(index, 0, PetAuraData.AuraStyle.size() - 1) as PetAuraData.AuraStyle
	aura.aura_id = ""
	_refresh_all()


func _on_aura_color_changed(color: Color) -> void:
	if _syncing or _working_pet == null:
		return
	var aura: PetAuraData = _working_pet.ensure_own_aura()
	aura.color = color
	aura.aura_id = ""
	_refresh_all()


func _on_aura_intensity_changed(value: float) -> void:
	_update_aura_value_labels()
	if _syncing or _working_pet == null:
		return
	var aura: PetAuraData = _working_pet.ensure_own_aura()
	aura.intensity = clampf(value, 0.0, 3.0)
	aura.aura_id = ""
	_refresh_all()


func _on_aura_size_changed(value: float) -> void:
	_update_aura_value_labels()
	if _syncing or _working_pet == null:
		return
	var aura: PetAuraData = _working_pet.ensure_own_aura()
	aura.size = clampf(value, 0.0, 64.0)
	aura.aura_id = ""
	_refresh_all()


func _on_save_pressed() -> void:
	save_current_pet()


func _on_reload_pressed() -> void:
	_working_pet = null
	_ensure_working_pet()
	_save_path_edit.text = ""
	_last_default_save_path = ""
	_rebuild_element_comparison()
	_sync_controls_from_pet()
	_refresh_all()
	_set_status("Pet recarregado do jogo (cópia isolada).", HudTheme.TEXT_GOLD)


func _on_add_copy_pressed() -> void:
	if _pet_manager == null or _working_pet == null:
		return
	var copy: PetInstance = _working_pet.duplicate_for_edit(false)
	_pet_manager.add_pet(copy)
	_set_status("Cópia adicionada ao jogador como %s." % copy.instance_id, HudTheme.TEXT_GREEN)
