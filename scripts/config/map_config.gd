class_name MapConfig
extends Resource
## Configuração centralizada de geração e dimensões do mapa.

@export_group("Estrutura do Mundo")
## Quantidade total de chunks geradas no mundo.
@export_range(1, 64, 1) var total_chunks: int = 15
## Colunas da grade de chunks (0 = crescimento orgânico livre).
@export_range(0, 16, 1) var world_grid_cols: int = 5
## Linhas da grade de chunks (0 = crescimento orgânico livre).
@export_range(0, 16, 1) var world_grid_rows: int = 3
## Quantidade de colunas por chunk.
@export_range(3, 16, 1) var chunk_cols: int = 10
## Quantidade de linhas por chunk.
@export_range(3, 16, 1) var chunk_rows: int = 10
## Tamanho visual de cada célula (tile) em pixels.
@export_range(16, 128, 8) var tile_size: int = 64
## Seed fixa para reprodutibilidade (0 = gera seed aleatória ao iniciar nova partida).
@export var world_seed: int = 0

@export_group("Pistas e Conectividade")
## Quantidade mínima de células de pista dentro de cada chunk.
@export_range(2, 64, 1) var min_road_cells_per_chunk: int = 6
## Probabilidade (0..1) de adicionar uma segunda conexão em bordas compartilhadas largas.
@export_range(0.0, 1.0, 0.05) var extra_edge_port_chance: float = 0.2
## Probabilidade (0..1) de adicionar um ramal extra conectado à rede interna.
@export_range(0.0, 1.0, 0.05) var extra_road_branch_chance: float = 0.55

@export_group("Distribuição de Terrenos")
## Peso relativo para gerar casas em lotes adjacentes à pista.
@export_range(0.0, 10.0, 0.1) var house_weight: float = 2.6
## Peso relativo para gerar terrenos vazios em lotes adjacentes à pista.
@export_range(0.0, 10.0, 0.1) var empty_weight: float = 2.0
## Peso relativo para gerar grama em áreas livres.
@export_range(0.0, 10.0, 0.1) var grass_weight: float = 3.2
## Peso relativo para gerar água em áreas livres (sem bloquear pistas).
@export_range(0.0, 10.0, 0.1) var water_weight: float = 1.1

@export_group("Propriedades Disponíveis")
## Quantidade mínima de propriedades compráveis (casa ou terreno vazio) por chunk.
@export_range(1, 20, 1) var min_properties_per_chunk: int = 2
## Quantidade máxima de propriedades compráveis por chunk.
@export_range(1, 30, 1) var max_properties_per_chunk: int = 6
## Garante que a chunk inicial tenha pelo menos esta quantidade de propriedades compráveis.
@export_range(1, 10, 1) var min_starting_chunk_properties: int = 3

@export_group("Prédios Especiais")
## Quantidade mínima de prédios especiais (polícia, hospital, bombeiros, cemitério) por chunk.
@export_range(0, 10, 1) var min_special_buildings_per_chunk: int = 2
## Quantidade máxima de prédios especiais por chunk.
@export_range(0, 10, 1) var max_special_buildings_per_chunk: int = 3
## Bônus percentual no valor e aluguel de propriedades adjacentes por prédio especial.
@export_range(0.0, 1.0, 0.05) var special_building_bonus_pct: float = 0.20


## Quantidade total de células em uma chunk (derivada da grade).
func get_cells_per_chunk() -> int:
	return chunk_cols * chunk_rows


## Tamanho em pixels de uma chunk completa.
func get_chunk_pixel_size() -> Vector2:
	return Vector2(chunk_cols * tile_size, chunk_rows * tile_size)


## Valida e normaliza valores para evitar configurações impossíveis.
func sanitized_copy() -> MapConfig:
	var cfg: MapConfig = duplicate() as MapConfig
	cfg.total_chunks = maxi(1, cfg.total_chunks)
	cfg.chunk_cols = maxi(3, cfg.chunk_cols)
	cfg.chunk_rows = maxi(3, cfg.chunk_rows)
	cfg.tile_size = maxi(16, cfg.tile_size)
	var max_cells: int = cfg.chunk_cols * cfg.chunk_rows
	cfg.min_road_cells_per_chunk = clampi(cfg.min_road_cells_per_chunk, 2, maxi(2, max_cells - 2))
	cfg.min_properties_per_chunk = clampi(cfg.min_properties_per_chunk, 1, maxi(1, max_cells - 2))
	cfg.max_properties_per_chunk = clampi(cfg.max_properties_per_chunk, cfg.min_properties_per_chunk, maxi(cfg.min_properties_per_chunk, max_cells - 1))
	cfg.min_starting_chunk_properties = clampi(cfg.min_starting_chunk_properties, 1, cfg.max_properties_per_chunk)
	return cfg
