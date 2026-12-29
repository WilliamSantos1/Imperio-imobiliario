class_name InventoryItemData
extends Resource
## Item genérico do inventário (propriedades hoje, expansível para contratos, melhorias, veículos, etc.).

@export var item_id: String = ""
@export var category: String = "property"
@export var title: String = ""
@export var subtitle: String = ""
@export var reference_id: String = ""
@export var quantity: int = 1
@export var metadata: Dictionary = {}


func to_dict() -> Dictionary:
	return {
		"item_id": item_id,
		"category": category,
		"title": title,
		"subtitle": subtitle,
		"reference_id": reference_id,
		"quantity": quantity,
		"metadata": metadata.duplicate(true),
	}


static func from_dict(data: Dictionary) -> InventoryItemData:
	var item: InventoryItemData = InventoryItemData.new()
	item.item_id = String(data.get("item_id", ""))
	item.category = String(data.get("category", "property"))
	item.title = String(data.get("title", ""))
	item.subtitle = String(data.get("subtitle", ""))
	item.reference_id = String(data.get("reference_id", ""))
	item.quantity = int(data.get("quantity", 1))
	var meta_raw: Variant = data.get("metadata", {})
	if typeof(meta_raw) == TYPE_DICTIONARY:
		item.metadata = (meta_raw as Dictionary).duplicate(true)
	return item
