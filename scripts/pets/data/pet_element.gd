class_name PetElementData
extends Resource
## Elemento de pet e sua paleta de recoloração (aplicada pelo shader de paleta).
## Novos elementos entram como novos `.tres` em `res://resources/pets/elements/`.

@export var element_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""

@export_group("Paleta (escuro para claro)")
@export var shadow_color: Color = Color(0.16, 0.14, 0.18)
@export var primary_color: Color = Color(0.55, 0.22, 0.18)
@export var secondary_color: Color = Color(0.85, 0.36, 0.16)
@export var accent_color: Color = Color(0.98, 0.68, 0.22)
@export var highlight_color: Color = Color(1.0, 0.94, 0.66)
@export_range(0.0, 1.0, 0.01) var palette_strength: float = 1.0
