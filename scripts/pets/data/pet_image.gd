class_name PetImageData
extends Resource
## Uma camada de imagem do pet (uma ou várias formam a composição visual).
## Guarda o arquivo escolhido, os bytes do PNG (para o .tres ficar autocontido) e o tom
## aplicado somente nesta camada.

const PLACEHOLDER_PATH: String = "res://sprites/pets/teste.png"

@export var image_id: String = ""
@export var label: String = ""
@export_file("*.png") var image_path: String = ""
## PNG embutido no Resource para o arquivo do pet não depender do caminho original.
@export var image_bytes: PackedByteArray = PackedByteArray()
@export var tint_color: Color = Color(1, 1, 1, 1)
@export_range(0.0, 1.0, 0.01) var tint_amount: float = 0.0

var _cached_texture: Texture2D = null
var _cache_key: String = ""


func get_file_name() -> String:
	if not image_path.is_empty():
		return image_path.get_file()
	return label if not label.is_empty() else "imagem"


## Resolve a textura: bytes embutidos → caminho do arquivo → placeholder do projeto.
func get_texture() -> Texture2D:
	var key: String = "%s#%d" % [image_path, image_bytes.size()]
	if _cached_texture != null and _cache_key == key:
		return _cached_texture
	var resolved: Texture2D = null
	if image_bytes.size() > 0:
		resolved = _texture_from_bytes(image_bytes)
	if resolved == null and not image_path.is_empty() and ResourceLoader.exists(image_path):
		var res: Resource = load(image_path)
		if res is Texture2D:
			resolved = res as Texture2D
	if resolved == null and ResourceLoader.exists(PLACEHOLDER_PATH):
		var fallback: Resource = load(PLACEHOLDER_PATH)
		if fallback is Texture2D:
			resolved = fallback as Texture2D
	_cached_texture = resolved
	_cache_key = key
	return resolved


func invalidate_cache() -> void:
	_cached_texture = null
	_cache_key = ""


## Grava o PNG atual como bytes para o arquivo ficar autocontido.
func embed_image_bytes() -> void:
	var texture: Texture2D = get_texture()
	if texture == null:
		image_bytes = PackedByteArray()
		invalidate_cache()
		return
	var img: Image = texture.get_image()
	if img == null:
		return
	if img.is_compressed() and img.decompress() != OK:
		return
	if img.get_format() != Image.FORMAT_RGBA8:
		img.convert(Image.FORMAT_RGBA8)
	var encoded: PackedByteArray = img.save_png_to_buffer()
	if encoded.is_empty():
		return
	image_bytes = encoded
	invalidate_cache()


func duplicate_for_edit() -> PetImageData:
	var copy: PetImageData = PetImageData.new()
	copy.image_id = image_id
	copy.label = label
	copy.image_path = image_path
	copy.image_bytes = image_bytes.duplicate()
	copy.tint_color = tint_color
	copy.tint_amount = tint_amount
	return copy


func to_dict() -> Dictionary:
	return {
		"image_id": image_id,
		"label": label,
		"image_path": image_path,
		"image_bytes": Array(image_bytes),
		"tint_color": [tint_color.r, tint_color.g, tint_color.b, tint_color.a],
		"tint_amount": tint_amount,
	}


static func from_dict(saved: Dictionary) -> PetImageData:
	var image: PetImageData = PetImageData.new()
	image.image_id = String(saved.get("image_id", ""))
	image.label = String(saved.get("label", ""))
	image.image_path = String(saved.get("image_path", ""))
	var bytes_raw: Variant = saved.get("image_bytes", [])
	if typeof(bytes_raw) == TYPE_ARRAY:
		var packed: PackedByteArray = PackedByteArray()
		packed.resize((bytes_raw as Array).size())
		var idx: int = 0
		for value in bytes_raw:
			packed[idx] = int(value)
			idx += 1
		image.image_bytes = packed
	var tint_raw: Variant = saved.get("tint_color", [1.0, 1.0, 1.0, 1.0])
	if typeof(tint_raw) == TYPE_ARRAY and (tint_raw as Array).size() >= 3:
		var arr: Array = tint_raw
		image.tint_color = Color(
			float(arr[0]),
			float(arr[1]),
			float(arr[2]),
			float(arr[3]) if arr.size() > 3 else 1.0
		)
	image.tint_amount = clampf(float(saved.get("tint_amount", 0.0)), 0.0, 1.0)
	return image


static func _texture_from_bytes(bytes: PackedByteArray) -> Texture2D:
	var img: Image = Image.new()
	if img.load_png_from_buffer(bytes) != OK:
		return null
	return ImageTexture.create_from_image(img)
