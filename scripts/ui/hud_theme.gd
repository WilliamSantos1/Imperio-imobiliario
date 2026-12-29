class_name HudTheme
extends RefCounted
## Utilitários de estilo visual para a UI (paleta escura limpa inspirada no radar de GTA San Andreas).

const BG_DARK: Color = Color(0.09, 0.11, 0.15, 0.94)
const BG_PANEL: Color = Color(0.11, 0.14, 0.19, 0.95)
const BG_CARD: Color = Color(0.15, 0.19, 0.25, 0.92)
const BG_HOVER: Color = Color(0.20, 0.25, 0.33, 0.98)

const BORDER_SUBTLE: Color = Color(0.28, 0.34, 0.43, 0.75)
const BORDER_ACCENT: Color = Color(0.92, 0.75, 0.30, 0.88)

const TEXT_PRIMARY: Color = Color(0.95, 0.96, 0.97)
const TEXT_MUTED: Color = Color(0.68, 0.73, 0.80)
const TEXT_GOLD: Color = Color(0.95, 0.79, 0.33)
const TEXT_GREEN: Color = Color(0.35, 0.84, 0.49)
const TEXT_AMBER: Color = Color(0.97, 0.68, 0.21)
const TEXT_RED: Color = Color(0.93, 0.37, 0.37)

const BTN_PRIMARY_BG: Color = Color(0.84, 0.65, 0.18)
const BTN_PRIMARY_HOVER: Color = Color(0.93, 0.74, 0.25)
const BTN_GREEN_BG: Color = Color(0.21, 0.62, 0.35)
const BTN_GREEN_HOVER: Color = Color(0.26, 0.72, 0.41)
const BTN_NEUTRAL_BG: Color = Color(0.18, 0.23, 0.30)
const BTN_NEUTRAL_HOVER: Color = Color(0.25, 0.31, 0.40)


static func make_panel_style(
	bg_color: Color = BG_PANEL,
	border_color: Color = BORDER_SUBTLE,
	radius: int = 8,
	border_width: int = 1,
	pad_h: int = 12,
	pad_v: int = 10
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 2)
	return sb


static func make_button_style(
	bg_color: Color,
	border_color: Color = Color(0, 0, 0, 0),
	radius: int = 6,
	pad_h: int = 12,
	pad_v: int = 7
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(1 if border_color.a > 0.01 else 0)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_button(
	btn: Button,
	bg: Color = BTN_NEUTRAL_BG,
	hover_bg: Color = BTN_NEUTRAL_HOVER,
	text_col: Color = TEXT_PRIMARY,
	font_size: int = 13,
	border_col: Color = BORDER_SUBTLE
) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(bg, border_col))
	btn.add_theme_stylebox_override("hover", make_button_style(hover_bg, border_col))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.15), BORDER_ACCENT))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.16, 0.19, 0.23, 0.65), Color(0.24, 0.27, 0.32, 0.45)))
	btn.add_theme_stylebox_override("focus", make_button_style(hover_bg, BORDER_ACCENT))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.54, 0.60))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_label(
	text: String,
	font_size: int = 13,
	color: Color = TEXT_PRIMARY,
	autowrap: bool = false
) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_font_size_override("font_size", font_size)
	if autowrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl
