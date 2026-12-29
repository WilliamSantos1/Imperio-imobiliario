class_name PropertyTypeConfig
extends Resource
## Definição extensível de um tipo de propriedade (casa, terreno, comércio futuro, etc.).

@export var type_id: String = "house"
@export var display_name: String = "Casa"
@export var base_price_min: int = 12000
@export var base_price_max: int = 20000
@export var base_rent_min: int = 1800
@export var base_rent_max: int = 3000
## Chance mensal de uma propriedade desocupada ser alugada automaticamente (0..1).
@export_range(0.0, 1.0, 0.05) var rent_chance_when_vacant: float = 0.75
## Chance mensal de um inquilino desocupar uma propriedade alugada (0..1).
@export_range(0.0, 1.0, 0.05) var vacate_chance_when_rented: float = 0.15
## Chance imediata de alugar ao usar a ação de procurar inquilino (0..1).
@export_range(0.0, 1.0, 0.05) var active_marketing_rent_chance: float = 0.85
## Custo em dias para comprar uma propriedade deste tipo.
@export_range(0, 15, 1) var purchase_days_cost: int = 2
## Custo em dias para procurar inquilino para este tipo.
@export_range(0, 15, 1) var marketing_days_cost: int = 3
## Cor de destaque usada na UI.
@export var accent_color: Color = Color(0.84, 0.45, 0.30)


static func create_default(
	p_type_id: String,
	p_name: String,
	p_price_min: int,
	p_price_max: int,
	p_rent_min: int,
	p_rent_max: int,
	p_rent_chance: float,
	p_vacate_chance: float,
	p_purchase_days: int,
	p_marketing_days: int,
	p_color: Color
) -> PropertyTypeConfig:
	var cfg: PropertyTypeConfig = PropertyTypeConfig.new()
	cfg.type_id = p_type_id
	cfg.display_name = p_name
	cfg.base_price_min = p_price_min
	cfg.base_price_max = p_price_max
	cfg.base_rent_min = p_rent_min
	cfg.base_rent_max = p_rent_max
	cfg.rent_chance_when_vacant = p_rent_chance
	cfg.vacate_chance_when_rented = p_vacate_chance
	cfg.purchase_days_cost = p_purchase_days
	cfg.marketing_days_cost = p_marketing_days
	cfg.accent_color = p_color
	return cfg
