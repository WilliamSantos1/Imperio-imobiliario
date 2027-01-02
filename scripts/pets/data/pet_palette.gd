class_name PetPaletteData
extends Resource
## Paleta de 5 tons (escuro → claro) usada pela recoloração.
## Serve de base para os elementos e para a cor própria do pet, que sobrepõe a do elemento.

@export var shadow_color: Color = Color(0.16, 0.14, 0.18)
@export var primary_color: Color = Color(0.55, 0.22, 0.18)
@export var secondary_color: Color = Color(0.85, 0.36, 0.16)
@export var accent_color: Color = Color(0.98, 0.68, 0.22)
@export var highlight_color: Color = Color(1.0, 0.94, 0.66)
@export_range(0.0, 1.0, 0.01) var palette_strength: float = 1.0


func copy_from_element(element: PetPaletteData) -> void:
	copy_from(element)


func copy_from(other: PetPaletteData) -> void:
	if other == null:
		return
	shadow_color = other.shadow_color
	primary_color = other.primary_color
	secondary_color = other.secondary_color
	accent_color = other.accent_color
	highlight_color = other.highlight_color
	palette_strength = other.palette_strength


func get_color(slot: int) -> Color:
	match clampi(slot, 0, 4):
		0:
			return shadow_color
		1:
			return primary_color
		2:
			return secondary_color
		3:
			return accent_color
		_:
			return highlight_color


func set_color(slot: int, color: Color) -> void:
	match clampi(slot, 0, 4):
		0:
			shadow_color = color
		1:
			primary_color = color
		2:
			secondary_color = color
		3:
			accent_color = color
		_:
			highlight_color = color


func duplicate_for_edit() -> PetPaletteData:
	return duplicate(true) as PetPaletteData


func to_dict() -> Dictionary:
	return {
		"shadow_color": [shadow_color.r, shadow_color.g, shadow_color.b, shadow_color.a],
		"primary_color": [primary_color.r, primary_color.g, primary_color.b, primary_color.a],
		"secondary_color": [secondary_color.r, secondary_color.g, secondary_color.b, secondary_color.a],
		"accent_color": [accent_color.r, accent_color.g, accent_color.b, accent_color.a],
		"highlight_color": [highlight_color.r, highlight_color.g, highlight_color.b, highlight_color.a],
		"palette_strength": palette_strength,
	}


static func from_dict(saved: Dictionary) -> PetPaletteData:
	var palette: PetPaletteData = PetPaletteData.new()
	palette.shadow_color = _read_color(saved.get("shadow_color", [0.16, 0.14, 0.18, 1.0]), palette.shadow_color)
	palette.primary_color = _read_color(saved.get("primary_color", [0.55, 0.22, 0.18, 1.0]), palette.primary_color)
	palette.secondary_color = _read_color(saved.get("secondary_color", [0.85, 0.36, 0.16, 1.0]), palette.secondary_color)
	palette.accent_color = _read_color(saved.get("accent_color", [0.98, 0.68, 0.22, 1.0]), palette.accent_color)
	palette.highlight_color = _read_color(saved.get("highlight_color", [1.0, 0.94, 0.66, 1.0]), palette.highlight_color)
	palette.palette_strength = clampf(float(saved.get("palette_strength", 1.0)), 0.0, 1.0)
	return palette


static func _read_color(raw: Variant, fallback: Color) -> Color:
	if typeof(raw) != TYPE_ARRAY or (raw as Array).size() < 3:
		return fallback
	var arr: Array = raw
	return Color(
		float(arr[0]),
		float(arr[1]),
		float(arr[2]),
		float(arr[3]) if arr.size() > 3 else 1.0
	)
