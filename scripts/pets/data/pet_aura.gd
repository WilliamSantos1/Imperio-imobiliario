class_name PetAuraData
extends Resource
## Configuração de aura do pet (camada independente de elemento e textura).

enum AuraStyle {
	PULSA,
	CHAMA,
	ELETRICA,
	MAGICA,
	SOMBRIA,
}

const STYLE_LABELS: PackedStringArray = ["Pulsante", "Chama", "Elétrica", "Mágica", "Sombria"]

@export var aura_id: String = ""
@export var display_name: String = ""
@export var enabled: bool = true
@export var style: AuraStyle = AuraStyle.PULSA
@export var color: Color = Color(1.0, 0.62, 0.22, 1.0)
@export_range(0.0, 3.0, 0.05) var intensity: float = 1.0
@export_range(0.0, 64.0, 1.0) var size: float = 14.0


static func style_label(value: int) -> String:
	var idx: int = clampi(value, 0, STYLE_LABELS.size() - 1)
	return STYLE_LABELS[idx]


func duplicate_for_edit() -> PetAuraData:
	return duplicate(true) as PetAuraData


func to_dict() -> Dictionary:
	return {
		"aura_id": aura_id,
		"display_name": display_name,
		"enabled": enabled,
		"style": int(style),
		"color": [color.r, color.g, color.b, color.a],
		"intensity": intensity,
		"size": size,
	}


static func from_dict(saved: Dictionary) -> PetAuraData:
	var aura: PetAuraData = PetAuraData.new()
	aura.aura_id = String(saved.get("aura_id", ""))
	aura.display_name = String(saved.get("display_name", ""))
	aura.enabled = bool(saved.get("enabled", true))
	aura.style = clampi(int(saved.get("style", AuraStyle.PULSA)), 0, AuraStyle.size() - 1)
	var color_raw: Variant = saved.get("color", [1.0, 0.62, 0.22, 1.0])
	if typeof(color_raw) == TYPE_ARRAY and (color_raw as Array).size() >= 3:
		var arr: Array = color_raw
		aura.color = Color(
			float(arr[0]),
			float(arr[1]),
			float(arr[2]),
			float(arr[3]) if arr.size() > 3 else 1.0
		)
	aura.intensity = clampf(float(saved.get("intensity", 1.0)), 0.0, 3.0)
	aura.size = clampf(float(saved.get("size", 14.0)), 0.0, 64.0)
	return aura
