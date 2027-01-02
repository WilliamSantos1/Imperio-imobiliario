class_name PetElementData
extends PetPaletteData
## Elemento de pet e sua paleta de recoloração (aplicada pelo shader de paleta).
## Herda os 5 tons + força da paleta e acrescenta identificação/descrição.
## Novos elementos entram como novos `.tres` em `res://resources/pets/elements/`.

@export var element_id: String = ""
@export var display_name: String = ""
@export_multiline var description: String = ""
