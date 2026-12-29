class_name GameConfig
extends Resource
## Configuração centralizada de economia, tempo, câmera e progressão.

@export_group("Economia Inicial")
## Saldo inicial (suficiente para comprar ao menos uma propriedade no início).
@export var starting_money: int = 24000

@export_group("Tempo e Calendário")
@export_range(1, 30, 1) var start_day: int = 1
@export_range(1, 12, 1) var start_month: int = 1
@export var start_year: int = 1
@export_range(7, 60, 1) var days_per_month: int = 30
@export var default_purchase_days_cost: int = 2
@export var default_marketing_days_cost: int = 3
@export var default_unlock_days_cost: int = 0

@export_group("Mercado Imobiliário")
## Perda percentual na venda em relação ao valor efetivamente pago na compra (0.10 = -10%).
@export_range(0.0, 1.0, 0.01) var property_sale_loss_pct: float = 0.10
## Taxa mensal cobrada por propriedade adquirida, como fração do valor de mercado atual.
@export_range(0.0, 0.5, 0.005) var monthly_property_tax_rate: float = 0.01
## Fração do valor de mercado do prefab no lote paga para construir sobre um terreno vazio (0.80 = 80%).
@export_range(0.0, 1.0, 0.01) var construction_cost_pct: float = 0.80

@export_group("Câmera")
@export var camera_move_speed: float = 460.0
@export var camera_smoothing_speed: float = 10.0
@export var camera_zoom_min: float = 0.55
@export var camera_zoom_max: float = 2.4
@export var camera_zoom_step: float = 0.16
@export var camera_zoom_initial: float = 1.45
@export var camera_bounds_margin: float = 48.0

@export_group("Tipos de Propriedade")
@export var property_types: Array[PropertyTypeConfig] = []

@export_group("Objetivos de Desbloqueio")
@export var unlock_objectives: Array[UnlockObjectiveConfig] = []


## Valor de venda de um lote: valor efetivamente pago menos a perda percentual configurada.
func get_sale_price(paid_price: int) -> int:
	var loss: float = clampf(property_sale_loss_pct, 0.0, 1.0)
	return int(round(float(maxi(0, paid_price)) * (1.0 - loss)))


## Taxa mensal de uma propriedade adquirida: percentual configurado do valor de mercado atual.
func get_monthly_property_tax(market_value: int) -> int:
	var rate: float = maxf(0.0, monthly_property_tax_rate)
	if rate <= 0.0 or market_value <= 0:
		return 0
	return int(round(float(market_value) * rate))


## Retorna a configuração de um tipo de propriedade (usa padrões se lista estiver vazia).
func get_property_type(type_id: String) -> PropertyTypeConfig:
	ensure_defaults()
	for pt in property_types:
		if pt.type_id == type_id:
			return pt
	return property_types[0]


## Retorna os prefabs de casa (construções) disponíveis para erguer num terreno vazio,
## ordenados pelo custo crescente (valor base; empate pela variante visual).
func get_house_prefabs() -> Array[PropertyTypeConfig]:
	ensure_defaults()
	var list: Array[PropertyTypeConfig] = []
	for pt in property_types:
		if pt.house_variant >= 0:
			list.append(pt)
	list.sort_custom(func(a: PropertyTypeConfig, b: PropertyTypeConfig) -> bool:
		if a.base_price == b.base_price:
			return a.house_variant < b.house_variant
		return a.base_price < b.base_price
	)
	return list


## Resolve o tipo de propriedade de uma célula a partir do tipo e da variante visual.
## Cada variante de casa (0..3) corresponde a um prefab com nome, preço e aluguel próprios.
func resolve_property_type_id(cell_type: CellData.CellType, visual_variant: int) -> String:
	ensure_defaults()
	if cell_type == CellData.CellType.HOUSE:
		for pt in property_types:
			if pt.house_variant == visual_variant:
				return pt.type_id
		for pt in property_types:
			if pt.house_variant >= 0:
				return pt.type_id
		return property_types[0].type_id
	for pt in property_types:
		if pt.type_id == "empty_lot":
			return pt.type_id
	return property_types[property_types.size() - 1].type_id


## Preenche tipos e objetivos padrão caso não tenham sido customizados no .tres.
func ensure_defaults() -> void:
	if property_types.is_empty():
		property_types = [
			# Prefabs de casa: variante visual -> nome, preço base, aluguel base e dias de obra.
			PropertyTypeConfig.create_default(
				"house_terrea", "Casa Térrea", 12000, 2100, 0.80, 0.14, 2, 3, Color(0.84, 0.45, 0.30), 0, 4
			),
			PropertyTypeConfig.create_default(
				"house_sobrado", "Sobrado", 20000, 3500, 0.80, 0.14, 2, 3, Color(0.35, 0.45, 0.56), 1, 6
			),
			PropertyTypeConfig.create_default(
				"house_moderna", "Casa Moderna", 26000, 4500, 0.80, 0.14, 2, 3, Color(0.84, 0.78, 0.66), 2, 8
			),
			PropertyTypeConfig.create_default(
				"house_tijolo", "Casa de Tijolo", 16000, 2800, 0.80, 0.14, 2, 3, Color(0.66, 0.30, 0.28), 3, 5
			),
			PropertyTypeConfig.create_default(
				"empty_lot", "Terreno Vazio", 8000, 1200, 0.70, 0.16, 1, 2, Color(0.82, 0.72, 0.48), -1, 0
			),
		]

	if unlock_objectives.is_empty():
		unlock_objectives = [
			# Tier 1 (chunks adjacentes à inicial) — desbloquear setor não consome dias.
			UnlockObjectiveConfig.create_default(
				"t1_buy_1", "Primeiro Investimento",
				"Adquira 1 propriedade no mapa.",
				UnlockObjectiveConfig.MetricType.PROPERTIES_OWNED, 1, 0, 2000, 1
			),
			UnlockObjectiveConfig.create_default(
				"t1_month_1", "Virada de Mês",
				"Conclua 1 mês no calendário.",
				UnlockObjectiveConfig.MetricType.MONTHS_PASSED, 1, 0, 2500, 1
			),
			UnlockObjectiveConfig.create_default(
				"t1_cash_25k", "Reserva Inicial",
				"Alcance R$ 25.000 em caixa.",
				UnlockObjectiveConfig.MetricType.CURRENT_MONEY, 25000, 0, 2000, 1
			),
			# Tier 2
			UnlockObjectiveConfig.create_default(
				"t2_buy_2", "Portfólio Inicial",
				"Possua 2 propriedades no mapa.",
				UnlockObjectiveConfig.MetricType.PROPERTIES_OWNED, 2, 0, 4000, 2
			),
			UnlockObjectiveConfig.create_default(
				"t2_rented_2", "Renda Ativa",
				"Tenha 2 propriedades alugadas ao mesmo tempo.",
				UnlockObjectiveConfig.MetricType.RENTED_PROPERTIES, 2, 0, 4500, 2
			),
			UnlockObjectiveConfig.create_default(
				"t2_rent_5k", "Primeiros Aluguéis",
				"Acumule R$ 5.000 em aluguéis recebidos.",
				UnlockObjectiveConfig.MetricType.TOTAL_RENT_EARNED, 5000, 0, 4000, 2
			),
			# Tier 3
			UnlockObjectiveConfig.create_default(
				"t3_buy_4", "Expansão Urbana",
				"Possua 4 propriedades.",
				UnlockObjectiveConfig.MetricType.PROPERTIES_OWNED, 4, 0, 6500, 3
			),
			UnlockObjectiveConfig.create_default(
				"t3_rent_12k", "Fluxo de Caixa",
				"Acumule R$ 12.000 em aluguéis recebidos.",
				UnlockObjectiveConfig.MetricType.TOTAL_RENT_EARNED, 12000, 0, 7000, 3
			),
			UnlockObjectiveConfig.create_default(
				"t3_cash_35k", "Capital Sólido",
				"Alcance R$ 35.000 em caixa.",
				UnlockObjectiveConfig.MetricType.CURRENT_MONEY, 35000, 0, 6000, 3
			),
			# Tier 4+ (Classe Alta)
			UnlockObjectiveConfig.create_default(
				"t4_buy_6", "Império Imobiliário",
				"Possua 6 propriedades.",
				UnlockObjectiveConfig.MetricType.PROPERTIES_OWNED, 6, 0, 10000, 4
			),
			UnlockObjectiveConfig.create_default(
				"t4_rented_4", "Alta Ocupação",
				"Tenha 4 propriedades alugadas ao mesmo tempo.",
				UnlockObjectiveConfig.MetricType.RENTED_PROPERTIES, 4, 0, 11000, 4
			),
			UnlockObjectiveConfig.create_default(
				"t4_rent_22k", "Barão do Aluguel",
				"Acumule R$ 22.000 em aluguéis recebidos.",
				UnlockObjectiveConfig.MetricType.TOTAL_RENT_EARNED, 22000, 0, 12000, 4
			),
		]
