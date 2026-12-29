class_name UIManager
extends CanvasLayer
## Constrói e gerencia toda a interface fixa na tela (independente da câmera/zoom).
## Inclui: barra superior (dinheiro, data, passar mês, atalhos), painel de propriedade/célula,
## inventário expansível, painel de objetivos/desbloqueio, controles de zoom, resumo mensal e toasts.

var _game: GameManager

# Referências da barra superior
var _money_label: Label
var _date_label: Label
var _day_progress: ProgressBar
var _regions_label: Label
var _zoom_label: Label
var _pass_month_btn: Button
var _inv_toggle_btn: Button
var _obj_toggle_btn: Button
var _load_btn: Button

# Painéis laterais / contextuais
var _cell_panel: PanelContainer
var _cell_content: VBoxContainer
var _cell_footer: VBoxContainer
var _cell_manage_btn: Button
var _cell_panel_prop_id: String = ""
var _owned_dock: PanelContainer
var _owned_dock_scroll: ScrollContainer
var _owned_dock_list: VBoxContainer
var _owned_total_rent_label: Label
var _owned_dock_min_btn: Button
var _owned_dock_minimized: bool = false
var _legend_panel: PanelContainer
var _legend_content: HBoxContainer
var _legend_min_btn: Button
var _legend_minimized: bool = true
var _inventory_panel: PanelContainer
var _inventory_list: VBoxContainer
var _inventory_summary_label: Label
var _objectives_panel: PanelContainer
var _objectives_list: VBoxContainer

# Popups / feedback
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _monthly_modal: PanelContainer
var _monthly_body: VBoxContainer
var _property_modal_root: Control
var _property_modal: PanelContainer
var _property_modal_body: VBoxContainer
var _property_modal_prop_id: String = ""

var _active_inv_category: String = "property"


func _ready() -> void:
	layer = 10


func _input(event: InputEvent) -> void:
	if _property_modal_root != null and _property_modal_root.visible:
		if event is InputEventKey:
			var key_ev: InputEventKey = event as InputEventKey
			if key_ev.pressed and not key_ev.echo and key_ev.keycode == KEY_ESCAPE:
				close_property_modal()
				get_viewport().set_input_as_handled()
		return
	if _cell_panel != null and _cell_panel.visible and event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		# Só clique esquerdo fora fecha o painel; roda do mouse/scroll não fecha.
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and not _cell_panel.get_global_rect().has_point(mb.position):
			hide_cell_panel()
	if _objectives_panel != null and _objectives_panel.visible and event is InputEventMouseButton:
		var obj_mb: InputEventMouseButton = event as InputEventMouseButton
		if obj_mb.pressed and obj_mb.button_index == MOUSE_BUTTON_LEFT:
			var on_toggle_btn: bool = _obj_toggle_btn != null and _obj_toggle_btn.get_global_rect().has_point(obj_mb.position)
			if not on_toggle_btn and not _objectives_panel.get_global_rect().has_point(obj_mb.position):
				_objectives_panel.visible = false


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func setup(game: GameManager) -> void:
	_game = game
	_clear_children()
	_build_top_bar()
	_build_bottom_controls()
	_build_owned_dock()
	_build_cell_panel()
	_build_inventory_panel()
	_build_objectives_panel()
	_build_property_modal()
	_build_monthly_modal()
	_build_toast()
	refresh_all()


func _clear_children() -> void:
	for child in get_children():
		child.queue_free()


func _build_top_bar() -> void:
	var bar: PanelContainer = PanelContainer.new()
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = 10
	bar.offset_right = -10
	bar.offset_top = 10
	bar.offset_bottom = 66
	bar.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_SUBTLE, 10, 1, 14, 8))
	add_child(bar)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	bar.add_child(hbox)

	# Saldo
	var money_box: VBoxContainer = VBoxContainer.new()
	money_box.add_theme_constant_override("separation", 0)
	money_box.add_child(HudTheme.make_label("CAIXA ATUAL", 10, HudTheme.TEXT_MUTED))
	_money_label = HudTheme.make_label("R$ 0", 17, HudTheme.TEXT_GREEN)
	money_box.add_child(_money_label)
	hbox.add_child(money_box)

	hbox.add_child(_make_vsep())

	# Data e progresso do mês
	var date_box: VBoxContainer = VBoxContainer.new()
	date_box.custom_minimum_size = Vector2(175, 0)
	date_box.add_theme_constant_override("separation", 3)
	_date_label = HudTheme.make_label("Dia 01 · Jan / Ano 1", 13, HudTheme.TEXT_PRIMARY)
	date_box.add_child(_date_label)

	_day_progress = ProgressBar.new()
	_day_progress.min_value = 0
	_day_progress.max_value = 30
	_day_progress.value = 1
	_day_progress.show_percentage = false
	_day_progress.custom_minimum_size = Vector2(170, 6)
	var bg_sb: StyleBoxFlat = StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.18, 0.22, 0.28)
	bg_sb.set_corner_radius_all(3)
	var fill_sb: StyleBoxFlat = StyleBoxFlat.new()
	fill_sb.bg_color = HudTheme.TEXT_GOLD
	fill_sb.set_corner_radius_all(3)
	_day_progress.add_theme_stylebox_override("background", bg_sb)
	_day_progress.add_theme_stylebox_override("fill", fill_sb)
	date_box.add_child(_day_progress)
	hbox.add_child(date_box)

	# Botão Passar Mês
	_pass_month_btn = Button.new()
	_pass_month_btn.text = "Passar Mês ▸"
	HudTheme.style_button(_pass_month_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 13, HudTheme.BORDER_ACCENT)
	_pass_month_btn.pressed.connect(func() -> void: _game.action_advance_month_manual())
	hbox.add_child(_pass_month_btn)

	hbox.add_child(_make_vsep())

	# Indicador de setores desbloqueados
	var reg_box: VBoxContainer = VBoxContainer.new()
	reg_box.add_theme_constant_override("separation", 0)
	reg_box.add_child(HudTheme.make_label("SETORES", 10, HudTheme.TEXT_MUTED))
	_regions_label = HudTheme.make_label("1 / 10", 14, HudTheme.TEXT_GOLD)
	reg_box.add_child(_regions_label)
	hbox.add_child(reg_box)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# Botões de painéis e persistência
	_inv_toggle_btn = Button.new()
	_inv_toggle_btn.text = "Inventário (0)"
	HudTheme.style_button(_inv_toggle_btn)
	_inv_toggle_btn.pressed.connect(_toggle_inventory_panel)
	hbox.add_child(_inv_toggle_btn)

	_obj_toggle_btn = Button.new()
	_obj_toggle_btn.text = "Objetivos"
	HudTheme.style_button(_obj_toggle_btn)
	_obj_toggle_btn.pressed.connect(_toggle_objectives_panel)
	hbox.add_child(_obj_toggle_btn)

	var save_btn: Button = Button.new()
	save_btn.text = "Salvar"
	HudTheme.style_button(save_btn, HudTheme.BTN_GREEN_BG, HudTheme.BTN_GREEN_HOVER, HudTheme.TEXT_PRIMARY, 12, Color(0.32, 0.78, 0.45, 0.6))
	save_btn.pressed.connect(func() -> void: _game.action_save_game())
	hbox.add_child(save_btn)

	_load_btn = Button.new()
	_load_btn.text = "Carregar"
	HudTheme.style_button(_load_btn, HudTheme.BTN_NEUTRAL_BG, HudTheme.BTN_NEUTRAL_HOVER, HudTheme.TEXT_PRIMARY, 12)
	_load_btn.pressed.connect(func() -> void: _game.action_load_game())
	hbox.add_child(_load_btn)

	var new_btn: Button = Button.new()
	new_btn.text = "Novo Mapa"
	HudTheme.style_button(new_btn, Color(0.28, 0.21, 0.22), Color(0.39, 0.27, 0.28), HudTheme.TEXT_PRIMARY, 12, Color(0.65, 0.36, 0.36, 0.6))
	new_btn.pressed.connect(func() -> void: _game.start_new_game())
	hbox.add_child(new_btn)


func _build_bottom_controls() -> void:
	# Legenda compacta minimizável no canto inferior esquerdo
	_legend_panel = PanelContainer.new()
	_legend_panel.anchor_left = 0.0
	_legend_panel.anchor_right = 0.0
	_legend_panel.anchor_top = 1.0
	_legend_panel.anchor_bottom = 1.0
	_legend_panel.offset_left = 10
	_legend_panel.offset_right = 56
	_legend_panel.offset_top = -54
	_legend_panel.offset_bottom = -10
	_legend_panel.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_SUBTLE, 8, 1, 10, 6))
	add_child(_legend_panel)

	var lh_root: HBoxContainer = HBoxContainer.new()
	lh_root.add_theme_constant_override("separation", 10)
	_legend_panel.add_child(lh_root)

	_legend_min_btn = Button.new()
	_legend_min_btn.text = "?"
	HudTheme.style_button(_legend_min_btn, HudTheme.BTN_NEUTRAL_BG, HudTheme.BTN_NEUTRAL_HOVER, HudTheme.TEXT_GOLD, 12)
	_legend_min_btn.pressed.connect(_toggle_legend_minimized)
	lh_root.add_child(_legend_min_btn)

	_legend_content = HBoxContainer.new()
	_legend_content.visible = false
	_legend_content.add_theme_constant_override("separation", 12)
	lh_root.add_child(_legend_content)
	_legend_content.add_child(_make_legend_chip(Cell.COLOR_AVAILABLE, "À venda"))
	_legend_content.add_child(_make_legend_chip(Cell.COLOR_OWNED_RENTED, "Alugada"))
	_legend_content.add_child(_make_legend_chip(Cell.COLOR_OWNED_VACANT, "Desocupada"))
	_legend_content.add_child(HudTheme.make_label("WASD/Setas · Arraste · Scroll", 11, HudTheme.TEXT_MUTED))

	# Controles de zoom no canto inferior direito
	var zoom_panel: PanelContainer = PanelContainer.new()
	zoom_panel.anchor_left = 1.0
	zoom_panel.anchor_right = 1.0
	zoom_panel.anchor_top = 1.0
	zoom_panel.anchor_bottom = 1.0
	zoom_panel.offset_left = -152
	zoom_panel.offset_right = -10
	zoom_panel.offset_top = -54
	zoom_panel.offset_bottom = -10
	zoom_panel.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_SUBTLE, 8, 1, 8, 5))
	add_child(zoom_panel)

	var zh: HBoxContainer = HBoxContainer.new()
	zh.add_theme_constant_override("separation", 6)
	zoom_panel.add_child(zh)

	var z_out: Button = Button.new()
	z_out.text = "−"
	z_out.custom_minimum_size = Vector2(30, 28)
	HudTheme.style_button(z_out, HudTheme.BTN_NEUTRAL_BG, HudTheme.BTN_NEUTRAL_HOVER, HudTheme.TEXT_PRIMARY, 15)
	z_out.pressed.connect(func() -> void: _game.camera_controller.zoom_out())
	zh.add_child(z_out)

	_zoom_label = HudTheme.make_label("145%", 12, HudTheme.TEXT_PRIMARY)
	_zoom_label.custom_minimum_size = Vector2(46, 0)
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zh.add_child(_zoom_label)

	var z_in: Button = Button.new()
	z_in.text = "+"
	z_in.custom_minimum_size = Vector2(30, 28)
	HudTheme.style_button(z_in, HudTheme.BTN_NEUTRAL_BG, HudTheme.BTN_NEUTRAL_HOVER, HudTheme.TEXT_PRIMARY, 15)
	z_in.pressed.connect(func() -> void: _game.camera_controller.zoom_in())
	zh.add_child(z_in)


func _build_cell_panel() -> void:
	_cell_panel = PanelContainer.new()
	_cell_panel.anchor_left = 0.0
	_cell_panel.anchor_right = 0.0
	_cell_panel.anchor_top = 0.0
	_cell_panel.anchor_bottom = 0.0
	_cell_panel.offset_left = 10
	_cell_panel.offset_right = 310
	_cell_panel.offset_top = 78
	_cell_panel.offset_bottom = 420
	_cell_panel.visible = false
	_cell_panel.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_PANEL, HudTheme.BORDER_ACCENT, 10, 1, 14, 12))
	add_child(_cell_panel)

	var wrapper: VBoxContainer = VBoxContainer.new()
	wrapper.add_theme_constant_override("separation", 8)
	_cell_panel.add_child(wrapper)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = HudTheme.make_label("INFORMAÇÕES DO LOCAL", 11, HudTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_cell_manage_btn = Button.new()
	_cell_manage_btn.text = "⚙"
	_cell_manage_btn.tooltip_text = "Gerenciar lote"
	_cell_manage_btn.custom_minimum_size = Vector2(28, 0)
	_cell_manage_btn.visible = false
	HudTheme.style_button(_cell_manage_btn, Color(0, 0, 0, 0), HudTheme.BG_HOVER, HudTheme.TEXT_GOLD, 14, Color(0, 0, 0, 0))
	_cell_manage_btn.pressed.connect(_on_manage_lot_pressed)
	header.add_child(_cell_manage_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	HudTheme.style_button(close_btn, Color(0, 0, 0, 0), HudTheme.BG_HOVER, HudTheme.TEXT_MUTED, 12, Color(0, 0, 0, 0))
	close_btn.pressed.connect(func() -> void:
		hide_cell_panel()
		_game.map_manager.clear_selection()
	)
	header.add_child(close_btn)
	wrapper.add_child(header)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wrapper.add_child(scroll)

	_cell_content = VBoxContainer.new()
	_cell_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cell_content.add_theme_constant_override("separation", 6)
	scroll.add_child(_cell_content)

	_cell_footer = VBoxContainer.new()
	_cell_footer.add_theme_constant_override("separation", 4)
	wrapper.add_child(_cell_footer)


func _build_owned_dock() -> void:
	_owned_dock = PanelContainer.new()
	_owned_dock.anchor_left = 1.0
	_owned_dock.anchor_right = 1.0
	_owned_dock.anchor_top = 0.0
	_owned_dock.anchor_bottom = 1.0
	_owned_dock.offset_left = -268
	_owned_dock.offset_right = -10
	_owned_dock.offset_top = 78
	_owned_dock.offset_bottom = -64
	_owned_dock.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_PANEL, HudTheme.BORDER_SUBTLE, 10, 1, 10, 10))
	add_child(_owned_dock)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	_owned_dock.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = HudTheme.make_label("MINHAS PROPRIEDADES", 12, HudTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_owned_dock_min_btn = Button.new()
	_owned_dock_min_btn.text = "−"
	_owned_dock_min_btn.custom_minimum_size = Vector2(24, 22)
	HudTheme.style_button(_owned_dock_min_btn, HudTheme.BTN_NEUTRAL_BG, HudTheme.BTN_NEUTRAL_HOVER, HudTheme.TEXT_PRIMARY, 12)
	_owned_dock_min_btn.pressed.connect(_toggle_owned_dock_minimized)
	header.add_child(_owned_dock_min_btn)
	vbox.add_child(header)

	_owned_total_rent_label = HudTheme.make_label("Renda mensal: R$ 0/mês", 12, HudTheme.TEXT_GREEN)
	vbox.add_child(_owned_total_rent_label)

	_owned_dock_scroll = ScrollContainer.new()
	_owned_dock_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_owned_dock_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(_owned_dock_scroll)

	_owned_dock_list = VBoxContainer.new()
	_owned_dock_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_owned_dock_list.add_theme_constant_override("separation", 6)
	_owned_dock_scroll.add_child(_owned_dock_list)


func _build_inventory_panel() -> void:
	_inventory_panel = PanelContainer.new()
	_inventory_panel.anchor_left = 1.0
	_inventory_panel.anchor_right = 1.0
	_inventory_panel.anchor_top = 0.0
	_inventory_panel.anchor_bottom = 1.0
	_inventory_panel.offset_left = -332
	_inventory_panel.offset_right = -10
	_inventory_panel.offset_top = 78
	_inventory_panel.offset_bottom = -64
	_inventory_panel.visible = false
	_inventory_panel.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_PANEL, HudTheme.BORDER_SUBTLE, 10, 1, 12, 10))
	add_child(_inventory_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_inventory_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = HudTheme.make_label("INVENTÁRIO", 13, HudTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	HudTheme.style_button(close_btn, Color(0, 0, 0, 0), HudTheme.BG_HOVER, HudTheme.TEXT_MUTED, 12, Color(0, 0, 0, 0))
	close_btn.pressed.connect(func() -> void: _inventory_panel.visible = false)
	header.add_child(close_btn)
	vbox.add_child(header)

	# Barra de categorias expansível
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	var prop_tab: Button = Button.new()
	prop_tab.text = "Propriedades"
	HudTheme.style_button(prop_tab, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 12, HudTheme.BORDER_ACCENT)
	prop_tab.pressed.connect(func() -> void:
		_active_inv_category = "property"
		refresh_inventory()
	)
	tabs.add_child(prop_tab)
	var future_tab: Button = Button.new()
	future_tab.text = "Outros (Em breve)"
	future_tab.disabled = true
	HudTheme.style_button(future_tab)
	tabs.add_child(future_tab)
	vbox.add_child(tabs)

	_inventory_summary_label = HudTheme.make_label("0 propriedades · Renda atual: R$ 0/mês", 12, HudTheme.TEXT_MUTED, true)
	vbox.add_child(_inventory_summary_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_inventory_list = VBoxContainer.new()
	_inventory_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inventory_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_inventory_list)


func _build_objectives_panel() -> void:
	_objectives_panel = PanelContainer.new()
	_objectives_panel.anchor_left = 1.0
	_objectives_panel.anchor_right = 1.0
	_objectives_panel.anchor_top = 0.0
	_objectives_panel.anchor_bottom = 1.0
	_objectives_panel.offset_left = -352
	_objectives_panel.offset_right = -10
	_objectives_panel.offset_top = 78
	_objectives_panel.offset_bottom = -64
	_objectives_panel.visible = false
	_objectives_panel.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_PANEL, HudTheme.BORDER_SUBTLE, 10, 1, 12, 10))
	add_child(_objectives_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_objectives_panel.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = HudTheme.make_label("OBJETIVOS & EXPANSÃO", 13, HudTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	HudTheme.style_button(close_btn, Color(0, 0, 0, 0), HudTheme.BG_HOVER, HudTheme.TEXT_MUTED, 12, Color(0, 0, 0, 0))
	close_btn.pressed.connect(func() -> void: _objectives_panel.visible = false)
	header.add_child(close_btn)
	vbox.add_child(header)

	vbox.add_child(HudTheme.make_label("Conclua objetivos para liberar setores vizinhos no mapa.", 11, HudTheme.TEXT_MUTED, true))

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_objectives_list = VBoxContainer.new()
	_objectives_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_objectives_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_objectives_list)


func _build_property_modal() -> void:
	_property_modal_root = Control.new()
	_property_modal_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_property_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_property_modal_root.visible = false
	add_child(_property_modal_root)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:
		# Só fecha em clique esquerdo no fundo; roda do mouse/scroll não pode fechar o modal.
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_property_modal()
	)
	_property_modal_root.add_child(dim)

	_property_modal = PanelContainer.new()
	_property_modal.anchor_left = 0.5
	_property_modal.anchor_right = 0.5
	_property_modal.anchor_top = 0.5
	_property_modal.anchor_bottom = 0.5
	_property_modal.offset_left = -280
	_property_modal.offset_right = 280
	_property_modal.offset_top = -280
	_property_modal.offset_bottom = 280
	_property_modal.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_ACCENT, 12, 2, 18, 16))
	_property_modal_root.add_child(_property_modal)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_property_modal.add_child(vbox)

	var header: HBoxContainer = HBoxContainer.new()
	var title: Label = HudTheme.make_label("OPÇÕES DO LOTE", 13, HudTheme.TEXT_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	HudTheme.style_button(close_btn, Color(0, 0, 0, 0), HudTheme.BG_HOVER, HudTheme.TEXT_MUTED, 12, Color(0, 0, 0, 0))
	close_btn.pressed.connect(close_property_modal)
	header.add_child(close_btn)
	vbox.add_child(header)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_property_modal_body = VBoxContainer.new()
	_property_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_property_modal_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_property_modal_body)


func _build_monthly_modal() -> void:
	_monthly_modal = PanelContainer.new()
	_monthly_modal.anchor_left = 0.5
	_monthly_modal.anchor_right = 0.5
	_monthly_modal.anchor_top = 0.5
	_monthly_modal.anchor_bottom = 0.5
	_monthly_modal.offset_left = -190
	_monthly_modal.offset_right = 190
	_monthly_modal.offset_top = -125
	_monthly_modal.offset_bottom = 125
	_monthly_modal.visible = false
	_monthly_modal.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_ACCENT, 12, 2, 18, 16))
	add_child(_monthly_modal)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_monthly_modal.add_child(vbox)

	_monthly_body = VBoxContainer.new()
	_monthly_body.add_theme_constant_override("separation", 6)
	vbox.add_child(_monthly_body)

	var ok_btn: Button = Button.new()
	ok_btn.text = "Continuar"
	HudTheme.style_button(ok_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 13, HudTheme.BORDER_ACCENT)
	ok_btn.pressed.connect(func() -> void: _monthly_modal.visible = false)
	vbox.add_child(ok_btn)


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -220
	_toast_panel.offset_right = 220
	_toast_panel.offset_top = 78
	_toast_panel.offset_bottom = 116
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_DARK, HudTheme.BORDER_ACCENT, 8, 1, 14, 7))
	add_child(_toast_panel)

	_toast_label = HudTheme.make_label("", 13, HudTheme.TEXT_GOLD)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_child(_toast_label)


func refresh_all() -> void:
	refresh_hud_stats()
	refresh_date()
	refresh_inventory()
	refresh_objectives()
	_refresh_property_modal_if_open()
	update_zoom_label(_game.camera_controller.get_zoom_level())


func refresh_hud_stats() -> void:
	if _money_label == null:
		return
	_money_label.text = EconomyManager.format_currency(_game.economy_manager.balance)
	var unlocked_count: int = _game.chunk_manager.get_unlocked_chunks().size()
	var total_count: int = _game.chunk_manager.chunks.size()
	_regions_label.text = "%d / %d" % [unlocked_count, total_count]
	_inv_toggle_btn.text = "Inventário (%d)" % _game.property_manager.get_owned_count()
	_load_btn.disabled = not SaveManager.has_save_file()

	# Destaca botão de objetivos se houver setor adjacente pronto para desbloquear
	var has_claimable: bool = false
	for f_chunk in _game.chunk_manager.get_unlockable_frontier_chunks():
		if _game.unlock_manager.can_unlock_chunk(
			f_chunk, _game.property_manager, _game.economy_manager, _game.time_manager
		):
			has_claimable = true
			break
	if has_claimable:
		_obj_toggle_btn.text = "Objetivos ★"
		HudTheme.style_button(_obj_toggle_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 13, HudTheme.BORDER_ACCENT)
	else:
		_obj_toggle_btn.text = "Objetivos"
		HudTheme.style_button(_obj_toggle_btn)


func refresh_date() -> void:
	if _date_label == null:
		return
	_date_label.text = _game.time_manager.get_date_short()
	_day_progress.max_value = _game.time_manager.days_per_month
	_day_progress.value = _game.time_manager.day


func update_zoom_label(zoom_value: float) -> void:
	if _zoom_label != null:
		_zoom_label.text = "%d%%" % int(round(zoom_value * 100.0))


func show_cell_panel(cell: CellData, prop: PropertyData, chunk: ChunkData) -> void:
	for c in _cell_content.get_children():
		_cell_content.remove_child(c)
		c.queue_free()
	for c in _cell_footer.get_children():
		_cell_footer.remove_child(c)
		c.queue_free()

	_cell_panel_prop_id = prop.property_id if prop != null else ""
	if _cell_manage_btn != null:
		_cell_manage_btn.visible = prop != null and prop.is_owned_by_player()

	var region_label: String = chunk.display_name if chunk != null else "Região"

	if prop != null:
		var pt_cfg: PropertyTypeConfig = _game.get_property_type_config(prop.property_type_id)
		var income_label: String = chunk.get_value_tier_label() if chunk != null else "Sem setor"
		var chunk_mult: float = chunk.get_value_multiplier() if chunk != null else 1.0
		var special_count: int = prop.adjacent_special_buildings
		if special_count <= 0 and prop.special_bonus_pct > 0.001:
			var per_building: float = _game.map_config.special_building_bonus_pct
			if per_building > 0.001:
				special_count = int(round(prop.special_bonus_pct / per_building))
		_cell_content.add_child(HudTheme.make_label(prop.display_name, 16, HudTheme.TEXT_PRIMARY))
		_cell_content.add_child(HudTheme.make_label("%s · %s" % [pt_cfg.display_name, income_label], 12, HudTheme.TEXT_MUTED, true))
		_cell_content.add_child(_make_hsep())

		var status_col: Color = HudTheme.TEXT_GOLD
		if prop.is_owned_by_player():
			status_col = HudTheme.TEXT_GREEN if prop.is_rented() else HudTheme.TEXT_AMBER

		_cell_content.add_child(_make_kv_row("Estado", prop.get_status_label(), status_col))

		# Fatores externos exibidos: renda da chunk e, se houver, prédios especiais adjacentes.
		_cell_content.add_child(HudTheme.make_label("FATORES DE VALORIZAÇÃO", 10, HudTheme.TEXT_GOLD))
		_cell_content.add_child(_make_kv_row(
			"Renda do setor",
			"%s · %s" % [income_label, _format_multiplier(chunk_mult)],
			HudTheme.TEXT_AMBER
		))
		if special_count > 0:
			_cell_content.add_child(_make_kv_row(
				"Prédios especiais (%d)" % special_count,
				"+%d%%" % int(round(prop.special_bonus_pct * 100.0)),
				HudTheme.TEXT_GOLD
			))
		_cell_content.add_child(_make_kv_row("Preço final", EconomyManager.format_currency(prop.price), HudTheme.TEXT_PRIMARY))
		_cell_content.add_child(_make_kv_row("Aluguel mensal", EconomyManager.format_currency(prop.monthly_rent), HudTheme.TEXT_GREEN))

		if prop.is_for_sale():
			var can_buy: bool = _game.property_manager.can_purchase(prop, _game.economy_manager)
			_cell_content.add_child(_make_kv_row("Tempo da ação", "%d dia(s)" % pt_cfg.purchase_days_cost, HudTheme.TEXT_GOLD))

			var buy_btn: Button = Button.new()
			buy_btn.text = "Comprar (%s)" % EconomyManager.format_currency(prop.price) if can_buy else "Saldo insuficiente"
			buy_btn.disabled = not can_buy
			HudTheme.style_button(
				buy_btn,
				HudTheme.BTN_GREEN_BG if can_buy else HudTheme.BTN_NEUTRAL_BG,
				HudTheme.BTN_GREEN_HOVER,
				HudTheme.TEXT_PRIMARY,
				13,
				Color(0.32, 0.78, 0.45, 0.7) if can_buy else HudTheme.BORDER_SUBTLE
			)
			buy_btn.pressed.connect(func() -> void: _game.action_buy_property(prop))
			_cell_footer.add_child(buy_btn)
		else:
			var monthly_tax: int = _game.property_manager.get_monthly_tax(prop, _game.game_config)
			_cell_content.add_child(_make_hsep())
			_cell_content.add_child(_make_kv_row("Valor pago", EconomyManager.format_currency(prop.get_paid_value()), HudTheme.TEXT_MUTED))
			_cell_content.add_child(_make_kv_row(
				"Taxa mensal (-%s)" % _format_percent(_game.game_config.monthly_property_tax_rate * 100.0),
				EconomyManager.format_currency(monthly_tax),
				HudTheme.TEXT_AMBER
			))
			_cell_content.add_child(_make_kv_row("Total ganho", EconomyManager.format_currency(prop.total_earned), HudTheme.TEXT_GOLD))
			_cell_content.add_child(_make_kv_row("Meses em posse", str(prop.months_owned), HudTheme.TEXT_PRIMARY))

			if prop.occupancy_state == PropertyData.OccupancyState.VACANT:
				var rent_btn: Button = Button.new()
				rent_btn.text = "Buscar Inquilino (-%d dias)" % pt_cfg.marketing_days_cost
				HudTheme.style_button(rent_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 13, HudTheme.BORDER_ACCENT)
				rent_btn.pressed.connect(func() -> void: _game.action_find_tenant(prop))
				_cell_footer.add_child(rent_btn)
			else:
				_cell_content.add_child(HudTheme.make_label("Esta propriedade está gerando aluguel todo fim de mês.", 11, HudTheme.TEXT_GREEN, true))
	else:
		var title_text: String = CellData.type_display_name(cell.type)
		var sub_text: String = region_label
		if cell.type == CellData.CellType.ROAD and not cell.street_name.is_empty():
			title_text = cell.street_name
			sub_text = "Via Urbana · %s" % region_label
		_cell_content.add_child(HudTheme.make_label(title_text, 16, HudTheme.TEXT_PRIMARY))
		_cell_content.add_child(HudTheme.make_label(sub_text, 12, HudTheme.TEXT_MUTED, true))
		_cell_content.add_child(_make_hsep())
		var desc: String = "Área não comprável. Você pode continuar navegando pelo mapa."
		match cell.type:
			CellData.CellType.ROAD:
				desc = "Via urbana conectada à rede da cidade. Garante acesso às propriedades."
			CellData.CellType.GRASS:
				desc = "Vegetação e área verde livre do setor."
			CellData.CellType.WATER:
				desc = "Corpo d'água natural. Não interfere na conectividade das ruas."
			CellData.CellType.POLICE, CellData.CellType.HOSPITAL, CellData.CellType.FIRE_STATION, CellData.CellType.CEMETERY:
				desc = "Prédio especial. Aumenta o valor e o aluguel das propriedades nas células adjacentes (área 3x3)."
		_cell_content.add_child(HudTheme.make_label(desc, 12, HudTheme.TEXT_MUTED, true))

	_cell_panel.visible = true
	var max_h: float = maxf(220.0, get_viewport().get_visible_rect().size.y - 144.0)
	_cell_panel.offset_bottom = minf(620.0, 78.0 + max_h)
	_refresh_property_modal_if_open()


func show_locked_chunk_panel(chunk: ChunkData) -> void:
	for c in _cell_content.get_children():
		_cell_content.remove_child(c)
		c.queue_free()
	for c in _cell_footer.get_children():
		_cell_footer.remove_child(c)
		c.queue_free()
	_cell_panel_prop_id = ""
	if _cell_manage_btn != null:
		_cell_manage_btn.visible = false
	close_property_modal()

	_cell_content.add_child(HudTheme.make_label(chunk.display_name, 16, HudTheme.TEXT_GOLD))
	_cell_content.add_child(HudTheme.make_label("Tier %d · %s (Bloqueado)" % [chunk.tier, chunk.get_value_tier_label()], 12, HudTheme.TEXT_AMBER))
	_cell_content.add_child(_make_hsep())

	var obj: UnlockObjectiveConfig = _game.unlock_manager.get_objective_by_id(chunk.unlock_objective_id)
	if obj == null:
		_cell_content.add_child(HudTheme.make_label("Pronto para desbloqueio.", 12, HudTheme.TEXT_MUTED, true))
	else:
		var cur_val: int = _game.unlock_manager.get_metric_value(
			obj.metric, _game.property_manager, _game.economy_manager, _game.time_manager
		)
		var claimable: bool = _game.unlock_manager.can_unlock_chunk(
			chunk, _game.property_manager, _game.economy_manager, _game.time_manager
		)
		_cell_content.add_child(HudTheme.make_label("Missão de desbloqueio:", 11, HudTheme.TEXT_MUTED))
		_cell_content.add_child(HudTheme.make_label(obj.title, 14, HudTheme.TEXT_PRIMARY))
		_cell_content.add_child(HudTheme.make_label(obj.description, 12, HudTheme.TEXT_MUTED, true))
		_cell_content.add_child(_make_kv_row("Progresso", "%d / %d" % [mini(cur_val, obj.target_value), obj.target_value], HudTheme.TEXT_GOLD))
		if obj.reward_bonus_money > 0:
			_cell_content.add_child(_make_kv_row("Bônus", "+%s" % EconomyManager.format_currency(obj.reward_bonus_money), HudTheme.TEXT_GREEN))

		if claimable:
			var claim_btn: Button = Button.new()
			claim_btn.text = "Desbloquear Setor"
			HudTheme.style_button(claim_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 13, HudTheme.BORDER_ACCENT)
			var cid: int = chunk.chunk_id
			claim_btn.pressed.connect(func() -> void:
				_game.action_unlock_chunk(cid)
				hide_cell_panel()
			)
			_cell_content.add_child(claim_btn)

	_cell_panel.visible = true
	var max_h: float = maxf(220.0, get_viewport().get_visible_rect().size.y - 144.0)
	_cell_panel.offset_bottom = minf(420.0, 78.0 + max_h)


func hide_cell_panel() -> void:
	close_property_modal()
	if _cell_panel != null:
		_cell_panel.visible = false


func _on_manage_lot_pressed() -> void:
	var prop: PropertyData = _game.property_manager.get_property_by_id(_cell_panel_prop_id)
	if prop != null and prop.is_owned_by_player():
		open_property_modal(prop)


func open_property_modal(prop: PropertyData) -> void:
	if _property_modal_root == null or prop == null or not prop.is_owned_by_player():
		return
	_property_modal_prop_id = prop.property_id
	_property_modal_root.visible = true
	_refresh_property_modal()


func close_property_modal() -> void:
	_property_modal_prop_id = ""
	if _property_modal_root != null:
		_property_modal_root.visible = false


func _refresh_property_modal_if_open() -> void:
	if _property_modal_root == null or not _property_modal_root.visible:
		return
	_refresh_property_modal()


func _refresh_property_modal() -> void:
	if _property_modal_body == null:
		return
	var prop: PropertyData = _game.property_manager.get_property_by_id(_property_modal_prop_id)
	if prop == null or not prop.is_owned_by_player():
		close_property_modal()
		return
	for c in _property_modal_body.get_children():
		_property_modal_body.remove_child(c)
		c.queue_free()

	var pt_cfg: PropertyTypeConfig = _game.get_property_type_config(prop.property_type_id)
	var chunk: ChunkData = _game.chunk_manager.get_chunk_by_id(prop.chunk_id)
	var region_label: String = chunk.display_name if chunk != null else prop.region_name
	var pid: String = prop.property_id

	_property_modal_body.add_child(HudTheme.make_label(prop.display_name, 16, HudTheme.TEXT_PRIMARY))
	_property_modal_body.add_child(HudTheme.make_label("%s · %s" % [pt_cfg.display_name, region_label], 12, HudTheme.TEXT_MUTED, true))
	_property_modal_body.add_child(_make_hsep())

	# Vender lote: disponível para qualquer lote possuído.
	var sale_price: int = _game.property_manager.get_sale_price(prop, _game.game_config)
	_property_modal_body.add_child(HudTheme.make_label("VENDER LOTE", 10, HudTheme.TEXT_GOLD))
	var sell_btn: Button = Button.new()
	sell_btn.text = "Vender lote (%s)" % EconomyManager.format_currency(sale_price)
	HudTheme.style_button(
		sell_btn,
		Color(0.42, 0.20, 0.20),
		Color(0.56, 0.26, 0.26),
		HudTheme.TEXT_PRIMARY,
		13,
		Color(0.80, 0.38, 0.38, 0.7)
	)
	sell_btn.pressed.connect(func() -> void: _on_modal_sell_pressed(pid))
	_property_modal_body.add_child(sell_btn)

	_property_modal_body.add_child(_make_hsep())
	if prop.is_empty_lot():
		# Terreno vazio: lista de modelos disponíveis para construção.
		_property_modal_body.add_child(HudTheme.make_label("CONSTRUIR NO LOTE", 10, HudTheme.TEXT_GOLD))
		var pct: int = int(round(clampf(_game.game_config.construction_cost_pct, 0.0, 1.0) * 100.0))
		_property_modal_body.add_child(HudTheme.make_label(
			"Escolha um modelo para construir. Custo = %d%% do valor de mercado do modelo neste lote; a obra consome os dias indicados." % pct,
			11, HudTheme.TEXT_MUTED, true
		))
		for build_cfg in _game.game_config.get_house_prefabs():
			_property_modal_body.add_child(_make_build_card(prop, build_cfg))
	else:
		_property_modal_body.add_child(HudTheme.make_label("DEMOLIR LOTE", 10, HudTheme.TEXT_GOLD))
		_property_modal_body.add_child(HudTheme.make_label(
			"Remove a construção e deixa o lote como Terreno Vazio, sem reembolso.",
			11, HudTheme.TEXT_MUTED, true
		))
		var demolish_btn: Button = Button.new()
		demolish_btn.text = "Demolir lote"
		HudTheme.style_button(
			demolish_btn,
			HudTheme.BTN_NEUTRAL_BG,
			HudTheme.BTN_NEUTRAL_HOVER,
			HudTheme.TEXT_AMBER,
			13
		)
		demolish_btn.pressed.connect(func() -> void: _on_modal_demolish_pressed(pid))
		_property_modal_body.add_child(demolish_btn)


func _on_modal_sell_pressed(property_id: String) -> void:
	var prop: PropertyData = _game.property_manager.get_property_by_id(property_id)
	if prop == null:
		return
	close_property_modal()
	_game.action_sell_property(prop)


func _on_modal_demolish_pressed(property_id: String) -> void:
	var prop: PropertyData = _game.property_manager.get_property_by_id(property_id)
	if prop == null:
		return
	_game.action_demolish_property(prop)
	_refresh_property_modal_if_open()


func _on_modal_build_pressed(property_id: String, type_id: String) -> void:
	var prop: PropertyData = _game.property_manager.get_property_by_id(property_id)
	if prop == null:
		return
	_game.action_build_property(prop, type_id)
	_refresh_property_modal_if_open()


func refresh_inventory() -> void:
	if _inventory_list == null:
		return
	for c in _inventory_list.get_children():
		c.queue_free()

	var owned: Array[PropertyData] = _game.property_manager.get_owned_properties()
	var monthly_active: int = _game.property_manager.get_monthly_rent_potential()
	var monthly_taxes: int = _game.property_manager.get_total_monthly_taxes(_game.game_config)
	_inventory_summary_label.text = "%d propriedade(s) · Renda ativa: %s/mês · Taxas: %s/mês" % [
		owned.size(),
		EconomyManager.format_currency(monthly_active),
		EconomyManager.format_currency(monthly_taxes),
	]

	var items: Array[InventoryItemData] = _game.inventory_manager.get_items_by_category(_active_inv_category)
	_refresh_owned_dock(owned)
	if items.is_empty():
		_inventory_list.add_child(HudTheme.make_label("Você ainda não possui propriedades.\nClique em uma casa ou terreno com borda dourada para comprar!", 12, HudTheme.TEXT_MUTED, true))
		return

	for item in items:
		var prop: PropertyData = _game.property_manager.get_property_by_id(item.reference_id)
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_CARD, HudTheme.BORDER_SUBTLE, 8, 1, 10, 8))
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var top: HBoxContainer = HBoxContainer.new()
		var t_lbl: Label = HudTheme.make_label(item.title, 13, HudTheme.TEXT_PRIMARY)
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(t_lbl)
		if prop != null:
			var status_col: Color = HudTheme.TEXT_GREEN if prop.is_rented() else HudTheme.TEXT_AMBER
			top.add_child(HudTheme.make_label(prop.get_status_label(), 11, status_col))
		v.add_child(top)

		v.add_child(HudTheme.make_label(item.subtitle, 11, HudTheme.TEXT_MUTED, true))
		if prop != null:
			var monthly_tax: int = _game.property_manager.get_monthly_tax(prop, _game.game_config)
			var sale_price: int = _game.property_manager.get_sale_price(prop, _game.game_config)
			v.add_child(HudTheme.make_label("Aluguel: %s/mês · Taxa: %s/mês · Ganho total: %s" % [
				EconomyManager.format_currency(prop.monthly_rent),
				EconomyManager.format_currency(monthly_tax),
				EconomyManager.format_currency(prop.total_earned),
			], 11, HudTheme.TEXT_GOLD))

			var action_row: HBoxContainer = HBoxContainer.new()
			action_row.add_theme_constant_override("separation", 4)
			v.add_child(action_row)

			var focus_btn: Button = Button.new()
			focus_btn.text = "Localizar"
			focus_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			HudTheme.style_button(focus_btn, HudTheme.BTN_NEUTRAL_BG, HudTheme.BTN_NEUTRAL_HOVER, HudTheme.TEXT_PRIMARY, 11)
			var pid: String = prop.property_id
			focus_btn.pressed.connect(func() -> void: _game.action_focus_property(pid))
			action_row.add_child(focus_btn)

			var sell_btn: Button = Button.new()
			sell_btn.text = "Vender %s" % EconomyManager.format_currency(sale_price)
			sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			HudTheme.style_button(
				sell_btn,
				Color(0.36, 0.19, 0.20),
				Color(0.49, 0.25, 0.26),
				HudTheme.TEXT_PRIMARY,
				11,
				Color(0.72, 0.35, 0.35, 0.6)
			)
			var sell_pid: String = prop.property_id
			sell_btn.pressed.connect(func() -> void:
				var target: PropertyData = _game.property_manager.get_property_by_id(sell_pid)
				if target != null:
					_game.action_sell_property(target)
			)
			action_row.add_child(sell_btn)

		_inventory_list.add_child(card)


func refresh_objectives() -> void:
	if _objectives_list == null:
		return
	for c in _objectives_list.get_children():
		_objectives_list.remove_child(c)
		c.queue_free()

	var frontier: Array[ChunkData] = _game.chunk_manager.get_unlockable_frontier_chunks()
	if frontier.is_empty():
		_objectives_list.add_child(HudTheme.make_label("Todos os setores do mapa já foram desbloqueados!", 12, HudTheme.TEXT_GREEN, true))
		return

	for chunk in frontier:
		var obj: UnlockObjectiveConfig = _game.unlock_manager.get_objective_by_id(chunk.unlock_objective_id)
		var claimable: bool = _game.unlock_manager.can_unlock_chunk(
			chunk, _game.property_manager, _game.economy_manager, _game.time_manager
		)
		var cur_val: int = 0
		var target_val: int = 1
		if obj != null:
			cur_val = _game.unlock_manager.get_metric_value(
				obj.metric, _game.property_manager, _game.economy_manager, _game.time_manager
			)
			target_val = obj.target_value

		var border_col: Color = HudTheme.BORDER_ACCENT if claimable else HudTheme.BORDER_SUBTLE
		var card: PanelContainer = PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.tooltip_text = "Clique para focar a câmera neste setor"
		card.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_CARD, border_col, 8, 1, 10, 8))
		var chunk_id: int = chunk.chunk_id
		card.gui_input.connect(func(event: InputEvent) -> void:
			if event is InputEventMouseButton:
				var mb: InputEventMouseButton = event as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_game.action_focus_chunk(chunk_id)
					card.accept_event()
		)
		var v: VBoxContainer = VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 4)
		card.add_child(v)

		var head: HBoxContainer = HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t_lbl: Label = HudTheme.make_label("%s (Tier %d)" % [chunk.display_name, chunk.tier], 13, HudTheme.TEXT_PRIMARY)
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(t_lbl)
		var badge: String = "%d / %d" % [mini(cur_val, target_val), target_val]
		var badge_lbl: Label = HudTheme.make_label(badge, 11, HudTheme.TEXT_GREEN if claimable else HudTheme.TEXT_GOLD)
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(badge_lbl)
		v.add_child(head)

		var tier_lbl: Label = HudTheme.make_label("Nível: %s" % chunk.get_value_tier_label(), 11, HudTheme.TEXT_AMBER)
		tier_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(tier_lbl)
		if obj != null:
			var desc_lbl: Label = HudTheme.make_label("%s — %s" % [obj.title, obj.description], 11, HudTheme.TEXT_MUTED, true)
			desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(desc_lbl)
			if obj.reward_bonus_money > 0:
				var bonus_lbl: Label = HudTheme.make_label("Bônus: +%s" % EconomyManager.format_currency(obj.reward_bonus_money), 11, HudTheme.TEXT_GOLD)
				bonus_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				v.add_child(bonus_lbl)

		if claimable:
			var claim_btn: Button = Button.new()
			claim_btn.text = "Desbloquear Setor"
			HudTheme.style_button(claim_btn, HudTheme.BTN_PRIMARY_BG, HudTheme.BTN_PRIMARY_HOVER, Color(0.08, 0.09, 0.11), 12, HudTheme.BORDER_ACCENT)
			claim_btn.pressed.connect(func() -> void:
				_game.action_unlock_chunk(chunk_id)
				_objectives_panel.visible = false
			)
			v.add_child(claim_btn)

		_objectives_list.add_child(card)


func show_monthly_summary(summary: Dictionary) -> void:
	for c in _monthly_body.get_children():
		c.queue_free()

	var m_label: String = String(summary.get("month_label", "Mês"))
	var rent_received: int = int(summary.get("rent_received", 0))
	var paid_count: int = int(summary.get("paid_count", 0))
	var rented_raw: Array = summary.get("newly_rented", [])
	var vacated_raw: Array = summary.get("newly_vacated", [])
	var taxes_paid: int = int(summary.get("taxes_paid", 0))
	var taxed_count: int = int(summary.get("taxed_count", 0))
	var forced_raw: Array = summary.get("forced_sales", [])

	_monthly_body.add_child(HudTheme.make_label("Fechamento — %s" % m_label, 17, HudTheme.TEXT_GOLD))
	_monthly_body.add_child(_make_hsep())
	_monthly_body.add_child(_make_kv_row("Aluguéis recebidos", EconomyManager.format_currency(rent_received), HudTheme.TEXT_GREEN))
	_monthly_body.add_child(_make_kv_row("Imóveis que pagaram", str(paid_count), HudTheme.TEXT_PRIMARY))
	_monthly_body.add_child(_make_kv_row("Taxas pagas", "-%s" % EconomyManager.format_currency(taxes_paid), HudTheme.TEXT_AMBER if taxes_paid > 0 else HudTheme.TEXT_MUTED))
	_monthly_body.add_child(_make_kv_row("Imóveis taxados", str(taxed_count), HudTheme.TEXT_PRIMARY))
	_monthly_body.add_child(_make_kv_row("Novos contratos", str(rented_raw.size()), HudTheme.TEXT_GREEN))
	_monthly_body.add_child(_make_kv_row("Desocupações", str(vacated_raw.size()), HudTheme.TEXT_AMBER if vacated_raw.size() > 0 else HudTheme.TEXT_MUTED))
	if not forced_raw.is_empty():
		_monthly_body.add_child(_make_hsep())
		_monthly_body.add_child(HudTheme.make_label(
			"Saldo insuficiente para as taxas: venda automática de imóveis",
			12, HudTheme.TEXT_RED, true
		))
		for item in forced_raw:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var sale_dict: Dictionary = item
			_monthly_body.add_child(_make_kv_row(
				String(sale_dict.get("name", "Imóvel")),
				"+%s" % EconomyManager.format_currency(int(sale_dict.get("sale_price", 0))),
				HudTheme.TEXT_GOLD
			))
	_monthly_body.add_child(_make_hsep())
	_monthly_body.add_child(_make_kv_row("Saldo em caixa", EconomyManager.format_currency(_game.economy_manager.balance), HudTheme.TEXT_GOLD))

	_monthly_modal.visible = true


func show_toast(message: String, color: Color = HudTheme.TEXT_GOLD) -> void:
	if _toast_panel == null:
		return
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", color)
	_toast_panel.visible = true
	_toast_timer = 3.2


func _refresh_owned_dock(owned: Array[PropertyData]) -> void:
	if _owned_dock_list == null:
		return
	if _owned_total_rent_label != null:
		var total_rent: int = _game.property_manager.get_monthly_rent_potential()
		_owned_total_rent_label.text = "Renda mensal: %s/mês" % EconomyManager.format_currency(total_rent)
	for c in _owned_dock_list.get_children():
		c.queue_free()

	if owned.is_empty():
		_set_owned_dock_minimized(true)
		_owned_dock_list.add_child(HudTheme.make_label("Nenhuma propriedade adquirida.", 11, HudTheme.TEXT_MUTED, true))
		return

	var atlas_tex: Texture2D = null
	if _game.map_manager.tile_map_layer != null and _game.map_manager.tile_map_layer.tile_set != null:
		var src: TileSetAtlasSource = _game.map_manager.tile_map_layer.tile_set.get_source(TilesetBuilder.SOURCE_ID) as TileSetAtlasSource
		if src != null:
			atlas_tex = src.texture

	var ts: int = _game.map_config.tile_size
	for prop in owned:
		var btn: Button = Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 48)
		var prop_chunk: ChunkData = _game.chunk_manager.get_chunk_by_id(prop.chunk_id)
		var card_bg: Color = HudTheme.BG_CARD
		if prop_chunk != null:
			match prop_chunk.value_tier:
				ChunkData.ValueTier.LOW_INCOME:
					card_bg = Color(0.21, 0.18, 0.16, 0.94)
				ChunkData.ValueTier.MIDDLE_CLASS:
					card_bg = Color(0.15, 0.20, 0.27, 0.94)
				ChunkData.ValueTier.HIGH_CLASS:
					card_bg = Color(0.23, 0.21, 0.13, 0.95)
		HudTheme.style_button(btn, card_bg, card_bg.lightened(0.08), HudTheme.TEXT_PRIMARY, 11, HudTheme.BORDER_SUBTLE)
		var pid: String = prop.property_id
		btn.pressed.connect(func() -> void: _game.action_focus_property(pid))

		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6
		row.offset_right = -6
		row.offset_top = 4
		row.offset_bottom = -4
		btn.add_child(row)

		var cell: CellData = _game.chunk_manager.get_cell_at_world(prop.world_pos)
		if atlas_tex != null and cell != null:
			var icon_rect: TextureRect = TextureRect.new()
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_rect.custom_minimum_size = Vector2(36, 36)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var atlas_coords: Vector2i = TilesetBuilder.get_atlas_coords(cell.type, cell.road_mask, cell.visual_variant)
			var at: AtlasTexture = AtlasTexture.new()
			at.atlas = atlas_tex
			at.region = Rect2(atlas_coords.x * ts, atlas_coords.y * ts, ts, ts)
			icon_rect.texture = at
			row.add_child(icon_rect)

		var info_v: VBoxContainer = VBoxContainer.new()
		info_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_v.add_theme_constant_override("separation", 1)
		var name_lbl: Label = HudTheme.make_label(prop.display_name, 11, HudTheme.TEXT_PRIMARY)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_v.add_child(name_lbl)
		var st_col: Color = HudTheme.TEXT_GREEN if prop.is_rented() else HudTheme.TEXT_AMBER
		var st_lbl: Label = HudTheme.make_label("%s · %s/mês" % [prop.get_status_label(), EconomyManager.format_currency(prop.monthly_rent)], 10, st_col)
		st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_v.add_child(st_lbl)
		row.add_child(info_v)

		_owned_dock_list.add_child(btn)


func _toggle_owned_dock_minimized() -> void:
	_set_owned_dock_minimized(not _owned_dock_minimized)


func _set_owned_dock_minimized(minimized: bool) -> void:
	_owned_dock_minimized = minimized
	if _owned_dock_scroll != null:
		_owned_dock_scroll.visible = not _owned_dock_minimized
	if _owned_dock_min_btn != null:
		_owned_dock_min_btn.text = "+" if _owned_dock_minimized else "−"
	if _owned_dock != null:
		if _owned_dock_minimized:
			_owned_dock.anchor_bottom = 0.0
			_owned_dock.offset_bottom = 138
		else:
			_owned_dock.anchor_bottom = 1.0
			_owned_dock.offset_bottom = -64


func _toggle_legend_minimized() -> void:
	_legend_minimized = not _legend_minimized
	_legend_content.visible = not _legend_minimized
	_legend_min_btn.text = "?" if _legend_minimized else "✕"
	_legend_panel.offset_right = 56 if _legend_minimized else 480


func _toggle_inventory_panel() -> void:
	_inventory_panel.visible = not _inventory_panel.visible
	if _inventory_panel.visible:
		_objectives_panel.visible = false
		refresh_inventory()


func _toggle_objectives_panel() -> void:
	_objectives_panel.visible = not _objectives_panel.visible
	if _objectives_panel.visible:
		_inventory_panel.visible = false
		refresh_objectives()


func _format_multiplier(mult: float) -> String:
	return ("×%.2f" % mult).replace(".", ",")


func _format_percent(value: float) -> String:
	if absf(value - round(value)) < 0.05:
		return "%d%%" % int(round(value))
	return ("%.1f%%" % value).replace(".", ",")


func _make_build_card(prop: PropertyData, build_cfg: PropertyTypeConfig) -> PanelContainer:
	var chunk: ChunkData = _game.chunk_manager.get_chunk_by_id(prop.chunk_id)
	var build_cost: int = _game.property_manager.get_build_cost(prop, build_cfg, chunk, _game.game_config)
	var build_rent: int = _game.property_manager.get_build_rent(prop, build_cfg, chunk)
	var build_days: int = maxi(0, build_cfg.construction_days_cost)
	var can_build: bool = _game.economy_manager.can_afford(build_cost)

	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", HudTheme.make_panel_style(HudTheme.BG_CARD, HudTheme.BORDER_SUBTLE, 8, 1, 10, 8))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var preview: TextureRect = _make_prefab_preview(build_cfg.house_variant, 56)
	if preview != null:
		row.add_child(preview)

	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	info.add_child(HudTheme.make_label(build_cfg.display_name, 13, HudTheme.TEXT_PRIMARY))
	info.add_child(HudTheme.make_label("Custo: %s · Obra: %d dia(s)" % [
		EconomyManager.format_currency(build_cost),
		build_days,
	], 11, HudTheme.TEXT_GOLD))
	info.add_child(HudTheme.make_label("Aluguel previsto: %s/mês" % EconomyManager.format_currency(build_rent), 11, HudTheme.TEXT_GREEN))
	row.add_child(info)

	var build_btn: Button = Button.new()
	build_btn.text = "Construir" if can_build else "Sem saldo"
	build_btn.disabled = not can_build
	build_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	HudTheme.style_button(
		build_btn,
		HudTheme.BTN_GREEN_BG if can_build else HudTheme.BTN_NEUTRAL_BG,
		HudTheme.BTN_GREEN_HOVER,
		HudTheme.TEXT_PRIMARY,
		11,
		Color(0.32, 0.78, 0.45, 0.7) if can_build else HudTheme.BORDER_SUBTLE
	)
	var pid: String = prop.property_id
	var tid: String = build_cfg.type_id
	build_btn.pressed.connect(func() -> void: _on_modal_build_pressed(pid, tid))
	row.add_child(build_btn)
	return card


func _make_prefab_preview(house_variant: int, size_px: int) -> TextureRect:
	if _game.map_manager.tile_map_layer == null or _game.map_manager.tile_map_layer.tile_set == null:
		return null
	var src: TileSetAtlasSource = _game.map_manager.tile_map_layer.tile_set.get_source(TilesetBuilder.SOURCE_ID) as TileSetAtlasSource
	if src == null or src.texture == null:
		return null
	var ts: int = _game.map_config.tile_size
	var atlas_coords: Vector2i = TilesetBuilder.get_atlas_coords(CellData.CellType.HOUSE, 0, house_variant)
	var at: AtlasTexture = AtlasTexture.new()
	at.atlas = src.texture
	at.region = Rect2(atlas_coords.x * ts, atlas_coords.y * ts, ts, ts)
	var preview: TextureRect = TextureRect.new()
	preview.custom_minimum_size = Vector2(size_px, size_px)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.texture = at
	return preview


func _make_kv_row(key: String, value: String, value_color: Color) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	var k_lbl: Label = HudTheme.make_label(key, 12, HudTheme.TEXT_MUTED)
	k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(k_lbl)
	row.add_child(HudTheme.make_label(value, 12, value_color))
	return row


func _make_vsep() -> VSeparator:
	var sep: VSeparator = VSeparator.new()
	sep.modulate = Color(1, 1, 1, 0.25)
	return sep


func _make_hsep() -> HSeparator:
	var sep: HSeparator = HSeparator.new()
	sep.modulate = Color(1, 1, 1, 0.20)
	return sep


func _make_legend_chip(dot_color: Color, label_text: String) -> HBoxContainer:
	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	var dot: ColorRect = ColorRect.new()
	dot.color = dot_color
	dot.custom_minimum_size = Vector2(9, 9)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(dot)
	hb.add_child(HudTheme.make_label(label_text, 11, HudTheme.TEXT_PRIMARY))
	return hb
