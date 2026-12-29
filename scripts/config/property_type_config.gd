class_name PropertyTypeConfig
extends Resource
## Definição extensível de um tipo de propriedade (casa, terreno, comércio futuro, etc.).

@export var type_id: String = "house"
@export var display_name: String = "Casa"
## Preço base fixo do tipo, antes dos fatores externos (renda da chunk e prédios especiais).
@export var base_price: int = 15000
## Aluguel mensal base fixo do tipo, antes dos fatores externos.
@export var base_rent: int = 2600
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
## Tempo em dias para construir este tipo (prefabs de casa) sobre um terreno vazio.
@export_range(0, 30, 1) var construction_days_cost: int = 0
## Cor de destaque usada na UI.
@export var accent_color: Color = Color(0.84, 0.45, 0.30)
## Variante visual de casa (prefab) associada a este tipo; -1 para tipos sem variante.
@export var house_variant: int = -1


static func create_default(
	p_type_id: String,
	p_name: String,
	p_base_price: int,
	p_base_rent: int,
	p_rent_chance: float,
	p_vacate_chance: float,
	p_purchase_days: int,
	p_marketing_days: int,
	p_color: Color,
	p_house_variant: int = -1,
	p_construction_days: int = 0
) -> PropertyTypeConfig:
	var cfg: PropertyTypeConfig = PropertyTypeConfig.new()
	cfg.type_id = p_type_id
	cfg.display_name = p_name
	cfg.base_price = p_base_price
	cfg.base_rent = p_base_rent
	cfg.rent_chance_when_vacant = p_rent_chance
	cfg.vacate_chance_when_rented = p_vacate_chance
	cfg.purchase_days_cost = p_purchase_days
	cfg.marketing_days_cost = p_marketing_days
	cfg.accent_color = p_color
	cfg.house_variant = p_house_variant
	cfg.construction_days_cost = p_construction_days
	return cfg
