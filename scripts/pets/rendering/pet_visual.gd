class_name PetVisual
extends Control
## Componente reutilizável de visualização de pet.
## O pet é composto por uma ou várias camadas de imagem (corpo, olhos, acessórios...),
## cada uma com sua cor própria (tint). A aura usa a silhueta de uma camada escolhida.
## Ordem de desenho: aura (fundo) → imagem 0 → imagem 1 → … → textura (topo).
## A lógica de shaders fica centralizada aqui; qualquer Texture2D pode ser usada.

const PALETTE_SHADER: Shader = preload("res://scripts/pets/rendering/shaders/pet_palette.gdshader")
const TEXTURE_SHADER: Shader = preload("res://scripts/pets/rendering/shaders/pet_texture.gdshader")
const AURA_SHADER: Shader = preload("res://scripts/pets/rendering/shaders/pet_aura.gdshader")
const PLACEHOLDER_TEXTURE_PATH: String = "res://sprites/pets/teste.png"

var _layers_ready: bool = false
var _aura_rect: TextureRect = null
var _texture_rect: TextureRect = null

# Camadas de imagem (par base + paleta por camada), na ordem de desenho.
var _image_base_rects: Array[TextureRect] = []
var _image_palette_rects: Array[TextureRect] = []
var _image_materials: Array[ShaderMaterial] = []

# Atalhos para a camada 0 (compatibilidade com o formato de 4 camadas).
var _base_rect: TextureRect = null
var _palette_rect: TextureRect = null
var _palette_material: ShaderMaterial = null

var _texture_material: ShaderMaterial = null
var _aura_material: ShaderMaterial = null
var _default_pattern_texture: Texture2D = null
var _current_texture: Texture2D = null
var _current_element: PetElementData = null
var _current_texture_data: PetTextureData = null
var _texture_intensity: float = 0.0
var _texture_scale: float = 1.0
var _current_aura: PetAuraData = null
var _custom_palette: PetPaletteData = null
var _use_custom_palette: bool = false
var _base_image_index: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(128, 128)
	clip_contents = false
	_ensure_layers()


func _ready() -> void:
	_ensure_layers()


func _ensure_layers() -> void:
	if _layers_ready:
		return
	_layers_ready = true

	_default_pattern_texture = _make_white_texture()

	# Ordem das camadas (de baixo para cima): imagens, textura, aura.
	_add_image_layer()

	_texture_rect = _make_layer_rect()
	_texture_material = ShaderMaterial.new()
	_texture_material.shader = TEXTURE_SHADER
	_texture_rect.material = _texture_material
	_texture_material.set_shader_parameter("pattern_texture", _default_pattern_texture)
	_texture_material.set_shader_parameter("use_pattern_texture", false)
	_texture_material.set_shader_parameter("texture_intensity", 0.0)
	_texture_material.set_shader_parameter("texture_scale", 1.0)
	_texture_rect.visible = false
	add_child(_texture_rect)

	_aura_rect = _make_layer_rect()
	_aura_material = ShaderMaterial.new()
	_aura_material.shader = AURA_SHADER
	_aura_rect.material = _aura_material
	_aura_rect.visible = false
	add_child(_aura_rect)

	set_element(null)
	set_sprite_texture(_load_placeholder_texture())
	set_aura_config(null)


func _make_layer_rect() -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.offset_left = 0.0
	rect.offset_top = 0.0
	rect.offset_right = 0.0
	rect.offset_bottom = 0.0
	return rect


func _make_white_texture() -> Texture2D:
	var img: Image = Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.5, 1.0))
	return ImageTexture.create_from_image(img)


func _load_placeholder_texture() -> Texture2D:
	if ResourceLoader.exists(PLACEHOLDER_TEXTURE_PATH):
		var res: Resource = load(PLACEHOLDER_TEXTURE_PATH)
		if res is Texture2D:
			return res as Texture2D
	return null


# --- Camadas de imagem ---

## Cria uma nova camada de imagem antes da camada de textura/aura.
func _add_image_layer() -> int:
	var base_rect: TextureRect = _make_layer_rect()
	var palette_rect: TextureRect = _make_layer_rect()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = PALETTE_SHADER
	palette_rect.material = material

	var anchor: int = _texture_rect.get_index() if _texture_rect != null else get_child_count()
	add_child(base_rect)
	move_child(base_rect, anchor)
	add_child(palette_rect)
	move_child(palette_rect, anchor + 1)

	_image_base_rects.append(base_rect)
	_image_palette_rects.append(palette_rect)
	_image_materials.append(material)
	if _image_base_rects.size() == 1:
		_base_rect = base_rect
		_palette_rect = palette_rect
		_palette_material = material
		_apply_palette_source()
	return _image_base_rects.size() - 1


func _remove_image_layer(index: int) -> void:
	if index < 0 or index >= _image_base_rects.size():
		return
	var base_rect: TextureRect = _image_base_rects[index]
	var palette_rect: TextureRect = _image_palette_rects[index]
	remove_child(base_rect)
	base_rect.queue_free()
	remove_child(palette_rect)
	palette_rect.queue_free()
	_image_base_rects.remove_at(index)
	_image_palette_rects.remove_at(index)
	_image_materials.remove_at(index)
	if _image_base_rects.is_empty():
		_add_image_layer()
	_base_rect = _image_base_rects[0]
	_palette_rect = _image_palette_rects[0]
	_palette_material = _image_materials[0]


func _sync_image_layer_count(count: int) -> void:
	var target: int = maxi(1, count)
	while _image_base_rects.size() < target:
		_add_image_layer()
	while _image_base_rects.size() > target:
		_remove_image_layer(_image_base_rects.size() - 1)


## Aplica as camadas de imagem do pet (vazio = sprite único de compatibilidade).
func set_image_layers(images: Array, base_index: int = 0) -> void:
	_ensure_layers()
	if images == null or images.is_empty():
		_sync_image_layer_count(1)
		var fallback: Texture2D = _current_texture if _current_texture != null else _load_placeholder_texture()
		_apply_layer_texture(0, fallback)
		_aura_rect.texture = fallback
		_texture_rect.texture = fallback
		_base_image_index = 0
		return
	_sync_image_layer_count(images.size())
	for index in range(images.size()):
		var image: PetImageData = images[index]
		if image == null:
			continue
		_apply_layer_texture(index, image.get_texture())
		_set_layer_tint(index, image.tint_color, image.tint_amount)
	_base_image_index = clampi(base_index, 0, images.size() - 1) if base_index >= 0 else -1
	_texture_rect.texture = _image_base_rects[0].texture
	if _base_image_index < 0:
		_aura_rect.texture = null
	else:
		_aura_rect.texture = _image_base_rects[_base_image_index].texture


func _apply_layer_texture(index: int, texture: Texture2D) -> void:
	if index < 0 or index >= _image_base_rects.size():
		return
	var resolved: Texture2D = texture if texture != null else _load_placeholder_texture()
	_image_base_rects[index].texture = resolved
	_image_palette_rects[index].texture = resolved
	_image_base_rects[index].visible = resolved != null
	_image_palette_rects[index].visible = resolved != null
	if index == 0:
		_current_texture = resolved


func _set_layer_tint(index: int, color: Color, amount: float) -> void:
	if index < 0 or index >= _image_materials.size():
		return
	var material: ShaderMaterial = _image_materials[index]
	material.set_shader_parameter("tint_color", color)
	material.set_shader_parameter("tint_amount", clampf(amount, 0.0, 1.0))


## Cor aplicada somente na camada indicada (não afeta as outras imagens).
func set_image_tint(index: int, color: Color, amount: float) -> void:
	_ensure_layers()
	_set_layer_tint(index, color, amount)


func get_image_layer_count() -> int:
	return _image_base_rects.size()


func get_image_layer_texture(index: int) -> Texture2D:
	if index < 0 or index >= _image_base_rects.size():
		return null
	return _image_base_rects[index].texture


func get_image_layer_tint(index: int) -> Dictionary:
	if index < 0 or index >= _image_materials.size():
		return {"color": Color.WHITE, "amount": 0.0}
	var material: ShaderMaterial = _image_materials[index]
	return {
		"color": material.get_shader_parameter("tint_color"),
		"amount": float(material.get_shader_parameter("tint_amount")),
	}


func get_base_image_index() -> int:
	return _base_image_index


## Aplica toda a configuração de um PetInstance no componente visual.
func apply_pet(pet: PetInstance) -> void:
	_ensure_layers()
	if pet == null:
		set_image_layers([])
		set_element(null)
		set_custom_palette(null)
		set_texture_layer(null, 0.0, 1.0)
		set_aura_config(null)
		return
	var images: Array = []
	var base_index: int = 0
	if pet.data != null:
		images = pet.data.images
		base_index = pet.data.base_image_index
	set_image_layers(images, base_index)
	if images.is_empty():
		set_sprite_texture(pet.get_sprite_texture())
	set_element(pet.get_element(pet.element_id))
	set_custom_palette(pet.custom_palette if pet.use_custom_palette else null)
	var tex_data: PetTextureData = pet.get_texture_data(pet.texture_id)
	set_texture_layer(tex_data, pet.texture_intensity if tex_data != null else 0.0, pet.texture_scale)
	set_aura_config(pet.aura)


## Define o PNG/sprite base da camada 0. Aceita qualquer Texture2D (placeholder se nulo).
func set_sprite_texture(texture: Texture2D) -> void:
	_ensure_layers()
	var resolved: Texture2D = texture if texture != null else _load_placeholder_texture()
	_apply_layer_texture(0, resolved)
	_aura_rect.texture = resolved
	_texture_rect.texture = resolved


## Troca a paleta do elemento sem alterar textura nem aura.
func set_element(element: PetElementData) -> void:
	_ensure_layers()
	_current_element = element if element != null else _make_neutral_element()
	_apply_palette_source()


## Cor própria do pet: sobrepõe a paleta do elemento sem apagar a referência dele.
func set_custom_palette(palette: PetPaletteData) -> void:
	_ensure_layers()
	_custom_palette = palette
	_use_custom_palette = palette != null
	_apply_palette_source()


func clear_custom_palette() -> void:
	set_custom_palette(null)


func _apply_palette_source() -> void:
	if _current_element == null:
		_current_element = _make_neutral_element()
	var source: PetPaletteData = _current_element
	if _use_custom_palette and _custom_palette != null:
		source = _custom_palette
	for material in _image_materials:
		material.set_shader_parameter("shadow_color", source.shadow_color)
		material.set_shader_parameter("primary_color", source.primary_color)
		material.set_shader_parameter("secondary_color", source.secondary_color)
		material.set_shader_parameter("accent_color", source.accent_color)
		material.set_shader_parameter("highlight_color", source.highlight_color)
		material.set_shader_parameter("palette_strength", clampf(source.palette_strength, 0.0, 1.0))


## Aplica/remove/altera a camada de textura sem tocar em elemento ou aura.
func set_texture_layer(texture_data: PetTextureData, intensity: float, scale: float) -> void:
	_ensure_layers()
	_current_texture_data = texture_data
	_texture_intensity = clampf(intensity, 0.0, 1.0)
	_texture_scale = clampf(scale, 0.25, 4.0)
	var has_texture: bool = texture_data != null and _texture_intensity > 0.0
	_texture_rect.visible = has_texture
	if texture_data == null:
		_texture_material.set_shader_parameter("use_pattern_texture", false)
		_texture_material.set_shader_parameter("pattern_texture", _default_pattern_texture)
		_texture_material.set_shader_parameter("texture_intensity", 0.0)
		_texture_material.set_shader_parameter("texture_scale", 1.0)
		return
	_texture_material.set_shader_parameter("pattern_style", texture_data.pattern_style)
	_texture_material.set_shader_parameter("use_pattern_texture", texture_data.pattern_texture != null)
	_texture_material.set_shader_parameter(
		"pattern_texture",
		texture_data.pattern_texture if texture_data.pattern_texture != null else _default_pattern_texture
	)
	_texture_material.set_shader_parameter("texture_intensity", _texture_intensity)
	_texture_material.set_shader_parameter("texture_scale", _texture_scale)


func clear_texture_layer() -> void:
	set_texture_layer(null, 0.0, 1.0)


## Aplica/remove/altera a aura sem tocar em elemento ou textura.
func set_aura_config(aura: PetAuraData) -> void:
	_ensure_layers()
	_current_aura = aura
	var active: bool = aura != null and aura.enabled and aura.intensity > 0.0 and aura.size > 0.0
	_aura_rect.visible = active
	if aura == null:
		_aura_material.set_shader_parameter("aura_intensity", 0.0)
		_aura_material.set_shader_parameter("aura_size", 0.0)
		return
	_aura_material.set_shader_parameter("aura_color", aura.color)
	_aura_material.set_shader_parameter("aura_intensity", clampf(aura.intensity, 0.0, 3.0))
	_aura_material.set_shader_parameter("aura_size", clampf(aura.size, 0.0, 64.0))
	_aura_material.set_shader_parameter("aura_style", int(aura.style))
	_aura_material.set_shader_parameter("aura_time_scale", 1.0)


func _make_neutral_element() -> PetElementData:
	var neutral: PetElementData = PetElementData.new()
	neutral.element_id = "neutro"
	neutral.display_name = "Neutro"
	neutral.shadow_color = Color(0.15, 0.15, 0.15)
	neutral.primary_color = Color(0.35, 0.35, 0.35)
	neutral.secondary_color = Color(0.55, 0.55, 0.55)
	neutral.accent_color = Color(0.75, 0.75, 0.75)
	neutral.highlight_color = Color(0.95, 0.95, 0.95)
	neutral.palette_strength = 1.0
	return neutral


# --- Acessores para testes e Debug Mode ---

func get_current_texture() -> Texture2D:
	return _current_texture


func get_current_element() -> PetElementData:
	return _current_element


func get_current_palette() -> PetPaletteData:
	if _use_custom_palette and _custom_palette != null:
		return _custom_palette
	return _current_element


func get_texture_layer_data() -> PetTextureData:
	return _current_texture_data


func get_texture_intensity() -> float:
	return _texture_intensity


func get_texture_scale() -> float:
	return _texture_scale


func get_aura_config() -> PetAuraData:
	return _current_aura


func is_texture_layer_visible() -> bool:
	return _texture_rect != null and _texture_rect.visible


func is_aura_layer_visible() -> bool:
	return _aura_rect != null and _aura_rect.visible


func get_layer_nodes() -> Dictionary:
	_ensure_layers()
	return {
		"aura": _aura_rect,
		"base": _image_base_rects[0],
		"palette": _image_palette_rects[0],
		"texture": _texture_rect,
	}


## Nós das camadas de imagem, na ordem de desenho (par base + paleta por camada).
func get_image_layer_nodes() -> Dictionary:
	_ensure_layers()
	return {
		"bases": _image_base_rects.duplicate(),
		"palettes": _image_palette_rects.duplicate(),
	}


func get_palette_material() -> ShaderMaterial:
	return _palette_material


func get_image_material(index: int) -> ShaderMaterial:
	if index < 0 or index >= _image_materials.size():
		return null
	return _image_materials[index]


func get_texture_material() -> ShaderMaterial:
	return _texture_material


func get_aura_material() -> ShaderMaterial:
	return _aura_material
