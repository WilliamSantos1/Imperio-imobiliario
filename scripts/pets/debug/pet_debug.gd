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

# Imagens do pet (camadas sobrepostas)
var _image_option: OptionButton = null
var _image_path_edit: LineEdit = null
var _image_base_check: CheckBox = null
var _image_tint_color: ColorPickerButton = null
var _image_tint_amount_slider: HSlider = null
var _image_tint_amount_value: Label = null
var _image_labels: Array[String] = []

# Cores (paleta do pet e paleta de cada elemento)
var _custom_palette_check: CheckBox = null
var _pet_color_buttons: Array[ColorPickerButton] = []
var _pet_strength_slider: HSlider = null
var _pet_strength_value: Label = null
var _element_edit_option: OptionButton = null
var _element_restore_btn: Button = null
var _element_color_buttons: Array[ColorPickerButton] = []
var _element_strength_slider: HSlider = null
var _element_strength_value: Label = null
var _element_edit_ids: Array[String] = []

# Elementos disponíveis por pet
var _all_elements_check: CheckBox = null
var _element_enable_row: HBoxContainer = null
var _element_enable_checks: Array = []

# Abrir .tres existente
var _open_option: OptionButton = null
var _open_path_edit: LineEdit = null
var _open_paths: Array[String] = []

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
	var result: Dictionary = PetCatalog.save_pet_autocontained(_working_pet, target_path)
	if result.get("ok", false):
		if _save_path_edit != null and path_override.strip_edges().is_empty():
			_save_path_edit.text = String(result.get("path", target_path))
		_rebuild_open_file_options()
		_set_status(
			"Pet salvo autocontido em %s (imagens, cores e elementos embutidos)" % String(result.get("path", target_path)),
			HudTheme.TEXT_GREEN
		)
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

	# --- Imagens do pet ---
	right.add_child(HudTheme.make_label("IMAGENS DO PET (camadas sobrepostas)", 12, HudTheme.TEXT_GOLD))
	var image_row: HBoxContainer = HBoxContainer.new()
	image_row.add_theme_constant_override("separation", 6)
	right.add_child(image_row)
	_image_option = OptionButton.new()
	_image_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_image_option.item_selected.connect(_on_image_selected)
	image_row.add_child(_image_option)
	image_row.add_child(_make_small_button("+", _on_image_add_pressed, "Adicionar imagem"))
	image_row.add_child(_make_small_button("−", _on_image_remove_pressed, "Remover imagem"))
	image_row.add_child(_make_small_button("▲", _on_image_move_up_pressed, "Subir camada"))
	image_row.add_child(_make_small_button("▼", _on_image_move_down_pressed, "Descer camada"))

	var image_grid: GridContainer = GridContainer.new()
	image_grid.columns = 2
	image_grid.add_theme_constant_override("h_separation", 10)
	image_grid.add_theme_constant_override("v_separation", 4)
	right.add_child(image_grid)

	var image_path_row: HBoxContainer = HBoxContainer.new()
	image_path_row.add_theme_constant_override("separation", 6)
	_image_path_edit = LineEdit.new()
	_image_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_image_path_edit.placeholder_text = "res://sprites/... .png"
	_image_path_edit.text_submitted.connect(func(_t: String) -> void: _on_image_path_apply_pressed())
	image_path_row.add_child(_image_path_edit)
	var image_path_btn: Button = Button.new()
	image_path_btn.text = "Usar"
	HudTheme.style_button(image_path_btn)
	image_path_btn.pressed.connect(_on_image_path_apply_pressed)
	image_path_row.add_child(image_path_btn)
	_add_grid_row(image_grid, "Arquivo", image_path_row)

	_image_base_check = CheckBox.new()
	_image_base_check.text = "Usar esta imagem como base da aura"
	_image_base_check.toggled.connect(_on_image_base_toggled)
	_add_grid_row(image_grid, "Base da aura", _image_base_check)

	_image_tint_color = ColorPickerButton.new()
	_image_tint_color.custom_minimum_size = Vector2(70, 26)
	_image_tint_color.color = Color(1, 1, 1, 1)
	_image_tint_color.color_changed.connect(_on_image_tint_color_changed)
	_add_grid_row(image_grid, "Cor da imagem", _image_tint_color)

	var image_tint_row: Array = _make_slider_row(image_grid, "Força da cor", 0.0, 1.0, 0.01)
	_image_tint_amount_slider = image_tint_row[0]
	_image_tint_amount_value = image_tint_row[1]
	_image_tint_amount_slider.value_changed.connect(_on_image_tint_amount_changed)

	# --- Cores ---
	right.add_child(HudTheme.make_label("CORES", 12, HudTheme.TEXT_GOLD))
	_custom_palette_check = CheckBox.new()
	_custom_palette_check.text = "Cor própria do pet (sobrepõe a cor do elemento)"
	_custom_palette_check.toggled.connect(_on_custom_palette_toggled)
	right.add_child(_custom_palette_check)

	right.add_child(HudTheme.make_label("Paleta do pet (5 tons)", 11, HudTheme.TEXT_MUTED))
	_pet_color_buttons = _build_color_row(right, _on_pet_color_changed)
	var pet_strength_box: GridContainer = GridContainer.new()
	pet_strength_box.columns = 2
	pet_strength_box.add_theme_constant_override("h_separation", 10)
	pet_strength_box.add_theme_constant_override("v_separation", 4)
	right.add_child(pet_strength_box)
	var pet_strength_row: Array = _make_slider_row(pet_strength_box, "Força da paleta", 0.0, 1.0, 0.01)
	_pet_strength_slider = pet_strength_row[0]
	_pet_strength_value = pet_strength_row[1]
	_pet_strength_slider.value_changed.connect(_on_pet_strength_changed)

	right.add_child(HudTheme.make_label("Editar elemento (paleta base)", 11, HudTheme.TEXT_GOLD))
	var element_edit_row: HBoxContainer = HBoxContainer.new()
	element_edit_row.add_theme_constant_override("separation", 6)
	right.add_child(element_edit_row)
	_element_edit_option = OptionButton.new()
	_element_edit_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_element_edit_option.item_selected.connect(_on_element_edit_selected)
	element_edit_row.add_child(_element_edit_option)
	_element_restore_btn = Button.new()
	_element_restore_btn.text = "Restaurar do catálogo"
	HudTheme.style_button(_element_restore_btn)
	_element_restore_btn.pressed.connect(_on_element_restore_pressed)
	element_edit_row.add_child(_element_restore_btn)

	_element_color_buttons = _build_color_row(right, _on_element_color_changed)
	var element_strength_box: GridContainer = GridContainer.new()
	element_strength_box.columns = 2
	element_strength_box.add_theme_constant_override("h_separation", 10)
	element_strength_box.add_theme_constant_override("v_separation", 4)
	right.add_child(element_strength_box)
	var element_strength_row: Array = _make_slider_row(element_strength_box, "Força da paleta", 0.0, 1.0, 0.01)
	_element_strength_slider = element_strength_row[0]
	_element_strength_value = element_strength_row[1]
	_element_strength_slider.value_changed.connect(_on_element_strength_changed)

	# --- Elementos disponíveis por pet ---
	right.add_child(HudTheme.make_label("ELEMENTOS DISPONÍVEIS", 12, HudTheme.TEXT_GOLD))
	_all_elements_check = CheckBox.new()
	_all_elements_check.text = "Todos os elementos"
	_all_elements_check.toggled.connect(_on_all_elements_toggled)
	right.add_child(_all_elements_check)
	_element_enable_row = HBoxContainer.new()
	_element_enable_row.add_theme_constant_override("separation", 8)
	right.add_child(_element_enable_row)
	right.add_child(HudTheme.make_label(
		"Lista vazia = todos disponíveis. O seletor de elemento e a comparação seguem esta lista.",
		10, HudTheme.TEXT_MUTED, true
	))

	# --- Abrir .tres existente ---
	right.add_child(HudTheme.make_label("ABRIR ARQUIVO .TRES", 12, HudTheme.TEXT_GOLD))
	var open_row: HBoxContainer = HBoxContainer.new()
	open_row.add_theme_constant_override("separation", 6)
	right.add_child(open_row)
	_open_option = OptionButton.new()
	_open_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_row.add_child(_open_option)
	var open_btn: Button = Button.new()
	open_btn.text = "Abrir"
	HudTheme.style_button(open_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 12, HudTheme.BORDER_ACCENT)
	open_btn.pressed.connect(_on_open_file_pressed)
	open_row.add_child(open_btn)

	var open_path_row: HBoxContainer = HBoxContainer.new()
	open_path_row.add_theme_constant_override("separation", 6)
	right.add_child(open_path_row)
	_open_path_edit = LineEdit.new()
	_open_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_open_path_edit.placeholder_text = "res://resources/pets/saved/meu_pet.tres"
	_open_path_edit.text_submitted.connect(func(_t: String) -> void: _on_open_path_pressed())
	open_path_row.add_child(_open_path_edit)
	var open_path_btn: Button = Button.new()
	open_path_btn.text = "Abrir caminho"
	HudTheme.style_button(open_path_btn)
	open_path_btn.pressed.connect(_on_open_path_pressed)
	open_path_row.add_child(open_path_btn)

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
	save_btn.text = "Salvar .tres autocontido"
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


func _make_small_button(text: String, handler: Callable, tooltip: String = "") -> Button:
	var button: Button = Button.new()
	button.text = text
	button.tooltip_text = tooltip
	button.custom_minimum_size = Vector2(30, 26)
	HudTheme.style_button(button)
	button.pressed.connect(handler)
	return button


## Linha com 5 seletores de cor (Sombra → Realce) e rótulo embaixo de cada um.
func _build_color_row(parent: Node, handler: Callable) -> Array[ColorPickerButton]:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var names: Array[String] = ["Sombra", "Base", "Secun.", "Dest.", "Realce"]
	var buttons: Array[ColorPickerButton] = []
	for index in range(5):
		var wrap: VBoxContainer = VBoxContainer.new()
		wrap.add_theme_constant_override("separation", 1)
		var button: ColorPickerButton = ColorPickerButton.new()
		button.custom_minimum_size = Vector2(48, 26)
		button.color = Color(1, 1, 1, 1)
		button.color_changed.connect(handler.bind(index))
		wrap.add_child(button)
		var label: Label = HudTheme.make_label(names[index], 8, HudTheme.TEXT_MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wrap.add_child(label)
		row.add_child(wrap)
		buttons.append(button)
	parent.add_child(row)
	return buttons


func _populate_catalog_options() -> void:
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

	_element_edit_ids.clear()
	_element_edit_option.clear()
	for element in PetCatalog.get_elements():
		_element_edit_ids.append(element.element_id)
		_element_edit_option.add_item(element.display_name)
	if _element_edit_option.item_count > 0:
		_element_edit_option.select(0)

	_rebuild_element_selector()
	_rebuild_element_enable_checks()
	_rebuild_open_file_options()


## Preenche o seletor de elemento apenas com os elementos habilitados neste pet.
func _rebuild_element_selector() -> void:
	if _element_option == null:
		return
	var previous: String = _working_pet.element_id if _working_pet != null else ""
	_element_ids.clear()
	_element_option.clear()
	for element in PetCatalog.get_elements():
		if _working_pet != null and _working_pet.data != null:
			if not _working_pet.data.is_element_available(element.element_id):
				continue
		_element_ids.append(element.element_id)
		_element_option.add_item(element.display_name)
	if _element_ids.is_empty():
		_element_ids.append("fogo")
		_element_option.add_item("Fogo")
	var idx: int = _element_ids.find(previous)
	_element_option.select(idx if idx >= 0 else 0)


func _rebuild_element_enable_checks() -> void:
	if _element_enable_row == null:
		return
	for child in _element_enable_row.get_children():
		_element_enable_row.remove_child(child)
		child.queue_free()
	_element_enable_checks.clear()
	for element in PetCatalog.get_elements():
		var check: CheckBox = CheckBox.new()
		check.text = element.display_name
		check.button_pressed = true
		check.toggled.connect(_on_element_enabled_toggled.bind(element.element_id))
		_element_enable_row.add_child(check)
		_element_enable_checks.append({"id": element.element_id, "check": check})


func _rebuild_open_file_options() -> void:
	if _open_option == null:
		return
	_open_option.clear()
	_open_paths.clear()
	for entry in PetCatalog.list_pet_files():
		_open_option.add_item(String(entry.get("label", entry.get("path", "?"))))
		_open_paths.append(String(entry.get("path", "")))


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

	_rebuild_element_selector()
	_sync_image_controls()
	_sync_color_controls()
	_sync_element_enable_checks()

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
	_apply_pet_to_visual(_preview, _working_pet.get_element(_working_pet.element_id))
	_update_compare_previews()
	_update_info_labels()
	_sync_image_controls()


## Aplica imagens, cores, textura e aura do pet em edição num preview qualquer.
func _apply_pet_to_visual(visual: PetVisual, element: PetElementData) -> void:
	if visual == null or _working_pet == null:
		return
	var images: Array = []
	var base_index: int = 0
	if _working_pet.data != null:
		images = _working_pet.data.images
		base_index = _working_pet.data.base_image_index
	visual.set_image_layers(images, base_index)
	if images.is_empty():
		visual.set_sprite_texture(_working_pet.get_sprite_texture())
	visual.set_element(element)
	visual.set_custom_palette(_working_pet.custom_palette if _working_pet.use_custom_palette else null)
	var tex_data: PetTextureData = _working_pet.get_texture_data(_working_pet.texture_id)
	visual.set_texture_layer(
		tex_data,
		_working_pet.texture_intensity if tex_data != null else 0.0,
		_working_pet.texture_scale
	)
	visual.set_aura_config(_working_pet.aura)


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
		if _working_pet != null and _working_pet.data != null:
			if not _working_pet.data.is_element_available(element.element_id):
				continue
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
	for item in _compare_items:
		var visual: PetVisual = item["visual"]
		var element: PetElementData = item["element"]
		var lbl: Label = item["label"]
		_apply_pet_to_visual(visual, element)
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


# --- Sincronização das novas seções ---

func _get_working_images() -> Array:
	if _working_pet == null or _working_pet.data == null:
		return []
	return _working_pet.data.images


func _get_selected_image() -> PetImageData:
	var images: Array = _get_working_images()
	if _image_option == null:
		return null
	var index: int = _image_option.selected
	if index < 0 or index >= images.size():
		return null
	return images[index]


func _current_element_edit_id() -> String:
	if _element_edit_option == null or _element_edit_option.selected < 0:
		return ""
	var index: int = _element_edit_option.selected
	if index < 0 or index >= _element_edit_ids.size():
		return ""
	return _element_edit_ids[index]


func _sync_image_controls() -> void:
	if _root == null or _image_option == null:
		return
	var previous_syncing: bool = _syncing
	_syncing = true

	var images: Array = _get_working_images()
	var labels: Array[String] = []
	for index in range(images.size()):
		var image: PetImageData = images[index]
		if image == null:
			labels.append("%d. (vazia)" % (index + 1))
			continue
		var file_name: String = image.get_file_name()
		labels.append("%d. %s" % [index + 1, file_name if not file_name.is_empty() else "imagem"])

	var changed: bool = labels.size() != _image_labels.size()
	if not changed:
		for index in range(labels.size()):
			if labels[index] != _image_labels[index]:
				changed = true
				break
	if changed:
		var selected: int = _image_option.selected
		_image_option.clear()
		_image_labels = labels
		for label in labels:
			_image_option.add_item(label)
		if _image_labels.is_empty():
			_image_option.add_item("(sem imagem)")
		if selected < 0 or selected >= _image_labels.size():
			selected = 0
		_image_option.select(selected)
	if _image_option.selected < 0 and _image_option.item_count > 0:
		_image_option.select(0)

	var image: PetImageData = _get_selected_image()
	var selected_index: int = _image_option.selected
	if image != null:
		_image_path_edit.text = image.image_path
		_image_tint_color.color = image.tint_color
		_image_tint_amount_slider.value = image.tint_amount
	else:
		_image_path_edit.text = ""
		_image_tint_color.color = Color(1, 1, 1, 1)
		_image_tint_amount_slider.value = 0.0
	var base_index: int = -1
	if _working_pet != null and _working_pet.data != null:
		base_index = _working_pet.data.base_image_index
	_image_base_check.button_pressed = image != null and selected_index == base_index
	_image_base_check.disabled = image == null
	_update_image_value_label()

	_syncing = previous_syncing


func _sync_color_controls() -> void:
	if _root == null or _working_pet == null:
		return
	var previous_syncing: bool = _syncing
	_syncing = true

	_custom_palette_check.button_pressed = _working_pet.use_custom_palette
	var pet_palette: PetPaletteData = null
	if _working_pet.use_custom_palette and _working_pet.custom_palette != null:
		pet_palette = _working_pet.custom_palette
	else:
		pet_palette = _working_pet.get_element(_working_pet.element_id)
	if pet_palette != null:
		for index in range(_pet_color_buttons.size()):
			_pet_color_buttons[index].color = pet_palette.get_color(index)
		_pet_strength_slider.value = pet_palette.palette_strength
	_update_pet_strength_label()

	var edit_id: String = _current_element_edit_id()
	var element: PetElementData = _working_pet.get_embedded_element(edit_id)
	var from_catalog: bool = element == null
	if from_catalog:
		element = PetCatalog.get_element(edit_id)
	if element != null:
		for index in range(_element_color_buttons.size()):
			_element_color_buttons[index].color = element.get_color(index)
		_element_strength_slider.value = element.palette_strength
	_element_restore_btn.disabled = from_catalog or edit_id.is_empty()
	_update_element_strength_label()

	_syncing = previous_syncing


func _sync_element_enable_checks() -> void:
	if _root == null or _element_enable_row == null:
		return
	var previous_syncing: bool = _syncing
	_syncing = true

	var all_enabled: bool = _working_pet == null or _working_pet.data == null \
		or _working_pet.data.is_all_elements_available()
	_all_elements_check.button_pressed = all_enabled
	for item in _element_enable_checks:
		var element_id: String = item["id"]
		var check: CheckBox = item["check"]
		if all_enabled:
			check.button_pressed = true
		elif _working_pet != null and _working_pet.data != null:
			check.button_pressed = element_id in _working_pet.data.available_element_ids

	_syncing = previous_syncing


func _update_image_value_label() -> void:
	if _image_tint_amount_value != null and _image_tint_amount_slider != null:
		_image_tint_amount_value.text = "%.2f" % _image_tint_amount_slider.value


func _update_pet_strength_label() -> void:
	if _pet_strength_value != null and _pet_strength_slider != null:
		_pet_strength_value.text = "%.2f" % _pet_strength_slider.value


func _update_element_strength_label() -> void:
	if _element_strength_value != null and _element_strength_slider != null:
		_element_strength_value.text = "%.2f" % _element_strength_slider.value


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


# --- Handlers: imagens ---

func _on_image_selected(_index: int) -> void:
	if _syncing:
		return
	_sync_image_controls()


func _on_image_add_pressed() -> void:
	if _syncing or _working_pet == null:
		return
	if _working_pet.data == null:
		_working_pet.data = PetData.new()
	var data: PetData = _working_pet.data
	var image: PetImageData = PetImageData.new()
	image.image_id = "img_%d" % (data.images.size() + 1)
	image.label = "Camada %d" % (data.images.size() + 1)
	image.image_path = PetImageData.PLACEHOLDER_PATH
	data.images.append(image)
	if data.base_image_index < 0:
		data.base_image_index = data.images.size() - 1
	_set_status("Camada adicionada. Escolha o PNG no campo Arquivo.", HudTheme.TEXT_GOLD)
	_refresh_all()


func _on_image_remove_pressed() -> void:
	if _syncing or _working_pet == null or _working_pet.data == null:
		return
	var data: PetData = _working_pet.data
	if data.images.size() <= 1:
		_set_status("O pet precisa de ao menos uma imagem.", HudTheme.TEXT_GOLD)
		return
	var index: int = _image_option.selected
	if index < 0 or index >= data.images.size():
		return
	data.images.remove_at(index)
	if data.images.is_empty():
		data.base_image_index = -1
	elif data.base_image_index == index:
		data.base_image_index = 0
	elif data.base_image_index > index:
		data.base_image_index -= 1
	_set_status("Camada removida.", HudTheme.TEXT_GOLD)
	_refresh_all()


func _on_image_move_up_pressed() -> void:
	_move_image(-1)


func _on_image_move_down_pressed() -> void:
	_move_image(1)


func _move_image(step: int) -> void:
	if _syncing or _working_pet == null or _working_pet.data == null or _image_option == null:
		return
	var data: PetData = _working_pet.data
	var index: int = _image_option.selected
	var target: int = index + step
	if index < 0 or index >= data.images.size() or target < 0 or target >= data.images.size():
		return
	var moved: PetImageData = data.images[index]
	data.images[index] = data.images[target]
	data.images[target] = moved
	if data.base_image_index == index:
		data.base_image_index = target
	elif data.base_image_index == target:
		data.base_image_index = index
	_image_option.select(target)
	_refresh_all()


func _on_image_path_apply_pressed() -> void:
	if _syncing or _working_pet == null:
		return
	var image: PetImageData = _get_selected_image()
	if image == null:
		_set_status("Selecione uma camada primeiro.", HudTheme.TEXT_GOLD)
		return
	var path: String = _image_path_edit.text.strip_edges()
	if path.is_empty():
		_set_status("Caminho de imagem vazio.", HudTheme.TEXT_RED)
		return
	image.image_path = path
	image.invalidate_cache()
	if not ResourceLoader.exists(path):
		_set_status("Arquivo não encontrado: %s (a camada fica com o placeholder)." % path, HudTheme.TEXT_RED)
	else:
		_set_status("Imagem %s aplicada na camada." % path.get_file(), HudTheme.TEXT_GREEN)
	_refresh_all()


func _on_image_base_toggled(pressed: bool) -> void:
	if _syncing or _working_pet == null or _working_pet.data == null or _image_option == null:
		return
	var index: int = _image_option.selected
	if index < 0 or index >= _working_pet.data.images.size():
		return
	_working_pet.data.base_image_index = index if pressed else -1
	_refresh_all()


func _on_image_tint_color_changed(color: Color) -> void:
	if _syncing or _working_pet == null:
		return
	var image: PetImageData = _get_selected_image()
	if image == null:
		return
	image.tint_color = color
	_refresh_all()


func _on_image_tint_amount_changed(value: float) -> void:
	_update_image_value_label()
	if _syncing or _working_pet == null:
		return
	var image: PetImageData = _get_selected_image()
	if image == null:
		return
	image.tint_amount = clampf(value, 0.0, 1.0)
	_refresh_all()


# --- Handlers: cores ---

func _on_custom_palette_toggled(pressed: bool) -> void:
	if _syncing or _working_pet == null:
		return
	_working_pet.use_custom_palette = pressed
	if pressed and _working_pet.custom_palette == null:
		_seed_custom_palette_from_element()
	_refresh_all()


func _seed_custom_palette_from_element() -> void:
	if _working_pet == null:
		return
	var palette: PetPaletteData = _working_pet.ensure_own_palette()
	var element: PetElementData = _working_pet.get_element(_working_pet.element_id)
	if element != null:
		palette.copy_from_element(element)


func _on_pet_color_changed(color: Color, index: int) -> void:
	if _syncing or _working_pet == null:
		return
	if not _working_pet.use_custom_palette:
		_working_pet.use_custom_palette = true
		if _working_pet.custom_palette == null:
			_seed_custom_palette_from_element()
		_custom_palette_check.set_pressed_no_signal(true)
	_working_pet.ensure_own_palette().set_color(index, color)
	_refresh_all()


func _on_pet_strength_changed(value: float) -> void:
	_update_pet_strength_label()
	if _syncing or _working_pet == null:
		return
	if not _working_pet.use_custom_palette:
		_working_pet.use_custom_palette = true
		if _working_pet.custom_palette == null:
			_seed_custom_palette_from_element()
		_custom_palette_check.set_pressed_no_signal(true)
	_working_pet.ensure_own_palette().palette_strength = clampf(value, 0.0, 1.0)
	_refresh_all()


func _on_element_edit_selected(_index: int) -> void:
	if _syncing:
		return
	_sync_color_controls()


func _on_element_restore_pressed() -> void:
	if _syncing or _working_pet == null:
		return
	var element_id: String = _current_element_edit_id()
	if element_id.is_empty():
		return
	for index in range(_working_pet.elements.size()):
		var embedded: PetElementData = _working_pet.elements[index]
		if embedded != null and embedded.element_id == element_id:
			_working_pet.elements.remove_at(index)
			break
	_sync_color_controls()
	_refresh_all()
	_set_status("Paleta de %s restaurada do catálogo." % element_id, HudTheme.TEXT_GOLD)


func _on_element_color_changed(color: Color, index: int) -> void:
	if _syncing or _working_pet == null:
		return
	var element: PetElementData = _ensure_editable_element()
	if element == null:
		return
	element.set_color(index, color)
	_element_restore_btn.disabled = false
	_refresh_all()


func _on_element_strength_changed(value: float) -> void:
	_update_element_strength_label()
	if _syncing or _working_pet == null:
		return
	var element: PetElementData = _ensure_editable_element()
	if element == null:
		return
	element.palette_strength = clampf(value, 0.0, 1.0)
	_element_restore_btn.disabled = false
	_refresh_all()


## Garante uma cópia própria do elemento em edição (nunca edita o catálogo).
func _ensure_editable_element() -> PetElementData:
	var element_id: String = _current_element_edit_id()
	if element_id.is_empty():
		return null
	var embedded: PetElementData = _working_pet.get_embedded_element(element_id)
	if embedded != null:
		return embedded
	var source: PetElementData = PetCatalog.get_element(element_id)
	if source == null:
		return null
	var copy: PetElementData = source.duplicate(true) as PetElementData
	_working_pet.set_embedded_element(copy)
	return copy


# --- Handlers: elementos disponíveis ---

func _on_all_elements_toggled(pressed: bool) -> void:
	if _syncing or _working_pet == null:
		return
	if _working_pet.data == null:
		_working_pet.data = PetData.new()
	if pressed:
		_working_pet.data.set_all_elements_available()
	else:
		var full: Array[String] = []
		for element in PetCatalog.get_elements():
			full.append(element.element_id)
		_working_pet.data.available_element_ids = full
	_apply_element_restriction()


func _on_element_enabled_toggled(pressed: bool, element_id: String) -> void:
	if _syncing or _working_pet == null:
		return
	if _working_pet.data == null:
		_working_pet.data = PetData.new()
	var data: PetData = _working_pet.data
	if data.is_all_elements_available():
		var full: Array[String] = []
		for element in PetCatalog.get_elements():
			full.append(element.element_id)
		data.available_element_ids = full
	if pressed:
		if not (element_id in data.available_element_ids):
			data.available_element_ids.append(element_id)
	else:
		if data.available_element_ids.size() <= 1:
			_set_status("O pet precisa de ao menos um elemento.", HudTheme.TEXT_GOLD)
			_sync_element_enable_checks()
			return
		data.available_element_ids.erase(element_id)
	_apply_element_restriction()


func _apply_element_restriction() -> void:
	if _working_pet == null or _working_pet.data == null:
		return
	var data: PetData = _working_pet.data
	if not data.is_element_available(_working_pet.element_id):
		var replacement: String = data.default_element_id
		if not data.is_element_available(replacement) and not data.available_element_ids.is_empty():
			replacement = data.available_element_ids[0]
		if not data.is_element_available(replacement):
			replacement = "fogo"
		_working_pet.element_id = replacement
	_rebuild_element_selector()
	_rebuild_element_comparison()
	_sync_element_enable_checks()
	_sync_controls_from_pet()
	_refresh_all()


# --- Handlers: abrir .tres ---

func _on_open_file_pressed() -> void:
	if _open_option == null or _open_paths.is_empty() or _open_option.selected < 0:
		_rebuild_open_file_options()
		if _open_paths.is_empty():
			_set_status("Nenhum .tres de pet encontrado em species/ ou saved/.", HudTheme.TEXT_RED)
			return
		_open_option.select(0)
	_open_path_edit.text = _open_paths[_open_option.selected]
	_on_open_path_pressed()


func _on_open_path_pressed() -> void:
	if _open_path_edit == null:
		return
	var path: String = _open_path_edit.text.strip_edges()
	var result: Dictionary = PetCatalog.load_pet_file(path)
	if not bool(result.get("ok", false)):
		_set_status(String(result.get("error", "Falha ao abrir o arquivo.")), HudTheme.TEXT_RED)
		return
	_working_pet = result["pet"] as PetInstance
	_save_path_edit.text = path
	_rebuild_element_comparison()
	_sync_controls_from_pet()
	_refresh_all()
	_set_status("Editando cópia de %s — o original não foi alterado." % path, HudTheme.TEXT_GREEN)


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
