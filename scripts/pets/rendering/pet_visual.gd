class_name PetVisual
extends Control
## Componente reutilizável de visualização de pet.
## Camadas independentes, na ordem: aura (fundo), sprite original, recoloração por elemento
## e textura. A lógica de shaders fica centralizada aqui; qualquer Texture2D pode ser usada.

const PALETTE_SHADER: Shader = preload("res://scripts/pets/rendering/shaders/pet_palette.gdshader")
const TEXTURE_SHADER: Shader = preload("res://scripts/pets/rendering/shaders/pet_texture.gdshader")
const AURA_SHADER: Shader = preload("res://scripts/pets/rendering/shaders/pet_aura.gdshader")
const PLACEHOLDER_TEXTURE_PATH: String = "res://sprites/pets/teste.png"

var _layers_ready: bool = false
var _aura_rect: TextureRect = null
var _base_rect: TextureRect = null
var _palette_rect: TextureRect = null
var _texture_rect: TextureRect = null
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

	# Ordem das camadas (de baixo para cima): sprite original, recoloração, textura, aura.
	_base_rect = _make_layer_rect()
	add_child(_base_rect)

	_palette_rect = _make_layer_rect()
	_palette_material = ShaderMaterial.new()
	_palette_material.shader = PALETTE_SHADER
	_palette_rect.material = _palette_material
	add_child(_palette_rect)

	_texture_rect = _make_layer_rect()
	_texture_material = ShaderMaterial.new()
	_texture_material.shader = TEXTURE_SHADER
	_texture_material.set_shader_parameter("pattern_texture", _default_pattern_texture)
	_texture_material.set_shader_parameter("use_pattern_texture", false)
	_texture_material.set_shader_parameter("texture_intensity", 0.0)
	_texture_material.set_shader_parameter("texture_scale", 1.0)
	_texture_rect.material = _texture_material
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


## Aplica toda a configuração de um PetInstance no componente visual.
func apply_pet(pet: PetInstance) -> void:
	_ensure_layers()
	if pet == null:
		set_element(null)
		set_texture_layer(null, 0.0, 1.0)
		set_aura_config(null)
		return
	set_sprite_texture(pet.get_sprite_texture())
	set_element(PetCatalog.get_element(pet.element_id))
	var tex_data: PetTextureData = PetCatalog.get_texture(pet.texture_id)
	set_texture_layer(tex_data, pet.texture_intensity if tex_data != null else 0.0, pet.texture_scale)
	set_aura_config(pet.aura)


## Define o PNG/sprite base. Aceita qualquer Texture2D (placeholder se nulo).
func set_sprite_texture(texture: Texture2D) -> void:
	_ensure_layers()
	var resolved: Texture2D = texture if texture != null else _load_placeholder_texture()
	_current_texture = resolved
	_aura_rect.texture = resolved
	_base_rect.texture = resolved
	_palette_rect.texture = resolved
	_texture_rect.texture = resolved
	_base_rect.visible = resolved != null


## Troca a paleta do elemento sem alterar textura nem aura.
func set_element(element: PetElementData) -> void:
	_ensure_layers()
	_current_element = element if element != null else _make_neutral_element()
	_palette_material.set_shader_parameter("shadow_color", _current_element.shadow_color)
	_palette_material.set_shader_parameter("primary_color", _current_element.primary_color)
	_palette_material.set_shader_parameter("secondary_color", _current_element.secondary_color)
	_palette_material.set_shader_parameter("accent_color", _current_element.accent_color)
	_palette_material.set_shader_parameter("highlight_color", _current_element.highlight_color)
	_palette_material.set_shader_parameter("palette_strength", clampf(_current_element.palette_strength, 0.0, 1.0))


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
		"base": _base_rect,
		"palette": _palette_rect,
		"texture": _texture_rect,
	}


func get_palette_material() -> ShaderMaterial:
	return _palette_material


func get_texture_material() -> ShaderMaterial:
	return _texture_material


func get_aura_material() -> ShaderMaterial:
	return _aura_material
