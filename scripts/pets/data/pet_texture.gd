class_name PetTextureData
extends Resource
## Textura aplicável sobre o sprite do pet (camada adicional, combina com qualquer elemento).
## Use `pattern_texture` para uma imagem própria (PNG/tile) ou um dos estilos procedurais
## built-in (`pattern_style`). Novos recursos entram como `.tres` em `resources/pets/textures/`.

@export var texture_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export_enum("Escamas", "Pelagem", "Cristal", "Rochas", "Metal", "Manchas") var pattern_style: int = 0
@export var pattern_texture: Texture2D = null
@export_range(0.0, 1.0, 0.01) var default_intensity: float = 0.6
@export_range(0.25, 4.0, 0.05) var default_scale: float = 1.0
