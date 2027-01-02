# Império Imobiliário 2D (Godot 4)

Simulador 2D top-down de gerenciamento imobiliário desenvolvido em **Godot 4.8** com **GDScript**, inspirado visualmente na navegação e estética do mapa de GTA San Andreas.

> **Agentes e harnesses:** comecem por [`AGENTS.md`](AGENTS.md). Memória do projeto em [`MEMORIA.md`](MEMORIA.md); planos ativos em [`planos/em-execucao/`](planos/em-execucao/).

## Como executar

1. Use o **Godot 4.8** (Standard, sem .NET). Nesta máquina: `C:\Users\willi\OneDrive\Desktop\William\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe`.
2. Abra o Godot e clique em **Importar**.
3. Selecione o arquivo [`project.godot`](project.godot) na raiz deste repositório.
4. Pressione **F5** (ou clique em **Executar Projeto**).

> Os tiles do mapa (pistas com 16 conexões, casas, terrenos vazios, grama com árvores e água) são gerados proceduralmente em tempo de execução por `TilesetBuilder`, dispensando assets externos ou erros de importação.

## Controles

- **W, A, S, D** ou **Setas direcionais**: movimentar a câmera do mapa.
- **Arrastar com o mouse** (botão esquerdo, direito ou meio): navegação alternativa.
- **Scroll do mouse** ou botões **`-` / `+`**: zoom com limites mínimo e máximo.
- **Clique esquerdo em uma célula**: inspecionar terreno ou comprar/administrar propriedade.
- **Passar Mês**: encerra o mês manualmente (protegido contra duplicação ao cruzar o dia 30).
- **F9**: abre/fecha o Debug Mode de pets (ferramenta de desenvolvedor; **Esc** fecha).

## Arquitetura do projeto

- [`resources/default_map_config.tres`](resources/default_map_config.tres): configuração centralizada de quantidade de chunks (padrão: `15`), grade (`5x3` chunks de `10x10` células), pesos de terrenos, pistas e propriedades.
- [`resources/default_game_config.tres`](resources/default_game_config.tres): saldo inicial, calendário, custos em dias, câmera, tipos de propriedade e objetivos de desbloqueio.
- `scripts/config/`: Resources configuráveis (`MapConfig`, `GameConfig`, `PropertyTypeConfig`, `UnlockObjectiveConfig`).
- `scripts/data/`: estruturas serializáveis (`CellData`, `ChunkData`, `PropertyData`, `InventoryItemData`).
- `scripts/map/`:
  - `ChunkGenerator`: geração procedural com regras (grafo global → portas entre vizinhas → ruas internas conectadas → propriedades adjacentes às ruas → grama/água → validação BFS local e global).
  - `ChunkManager`: criação, índice espacial, fronteira e desbloqueio de chunks.
  - `TilesetBuilder`: geração de atlas procedural para `TileMapLayer`.
  - `Cell`: sobreposições visuais de status, hover e seleção.
  - `MapManager`: renderização apenas das regiões desbloqueadas e interação com cliques.
- `scripts/camera/camera_controller.gd`: câmera suave com zoom e bloqueio nos limites da área desbloqueada.
- `scripts/economy/`: `EconomyManager`, `PropertyManager` e `InventoryManager` (extensível para futuros tipos de itens).
- `scripts/time/time_manager.gd`: calendário, consumo de dias por ação e virada mensal única.
- `scripts/progression/unlock_manager.gd`: objetivos e liberação de setores vizinhos.
- `scripts/persistence/save_manager.gd`: salvamento/carregamento completo em `user://savegame.json` preservando o mapa exato gerado.
- `scripts/core/game_manager.gd`: orquestração via sinais entre todos os sistemas.
- `scripts/ui/`: `HudTheme` e `UIManager` (HUD fixa em `CanvasLayer`).
- `scripts/pets/`: sistema de pets (`PetData`/`PetInstance` + `PetStatCalculator`, `PetManager`,
  `PetCatalog`, `PetVisual` com 3 shaders e N camadas de imagem, e o `PetDebug`/editor no atalho
  **F9**) com recursos `.tres` em
  [`resources/pets/`](resources/pets/) — ver [`planos/artefatos/pets-guia.md`](planos/artefatos/pets-guia.md).
- [`scenes/main.tscn`](scenes/main.tscn): cena principal.

## Documentação e trabalho em equipe (agentes/harnesses)

- [`AGENTS.md`](AGENTS.md): hierarquia, regras de operação e padrão de commits.
- [`MEMORIA.md`](MEMORIA.md): fatos estáveis e decisões do projeto.
- `agentes/<papel>/`: `handoff.md`, `historico.md` e `memorias.md` por papel de longo prazo.
- `planos/em-execucao/`, `planos/executados/`, `planos/artefatos/`: planos ativos, concluídos e entregáveis.

## Como expandir

- **Mudar tamanho do mundo**: ajuste `total_chunks`, `world_grid_cols`, `world_grid_rows`, `chunk_cols` e `chunk_rows` em `resources/default_map_config.tres`.
- **Adicionar novos tipos de propriedade** (ex.: comércio, prédio): adicione novos itens `PropertyTypeConfig` em `GameConfig.property_types` e mapeie em `PropertyManager`.
- **Modelos de casa (prefabs)**: cada modelo é um `PropertyTypeConfig` com `house_variant` 0..3 associado à variante visual do tile em `TilesetBuilder`, com `base_price`/`base_rent`/`construction_days_cost` próprios; `GameConfig.resolve_property_type_id` escolhe o modelo pela variante da célula e `GameConfig.get_house_prefabs()` lista as construções disponíveis. `PropertyManager.build_property`/`demolish_property` e as ações `GameManager.action_build_property`/`action_demolish_property` convertem terreno vazio ↔ casa (célula + imóvel + repintura via `MapManager.refresh_cell`). O custo de construção é 80% do valor de mercado do prefab no lote (`round(base_price × renda da chunk × (1 + bônus dos prédios especiais)) × GameConfig.construction_cost_pct`); a lista de modelos é exibida em ordem crescente de custo e as ações de vender/demolir/construir ficam no modal aberto pelo botão de engrenagem do painel do lote (`UIManager.open_property_modal`).
- **Adicionar novos objetivos de desbloqueio**: edite `GameConfig.unlock_objectives` usando `UnlockObjectiveConfig`.
- **Adicionar novos itens ao inventário**: use `InventoryManager.add_generic_item()` com uma nova `category`.
- **Adicionar novos elementos, texturas, auras, espécies ou skills de pets**: crie um `.tres` na
  pasta correspondente de `resources/pets/` (`elements/`, `textures/`, `auras/`, `species/`,
  `skills/`) — `PetCatalog` os descobre sozinho e nenhum shader muda. Balanceamento em
  `resources/pets/pet_balance.tres`. Guia completo: [`planos/artefatos/pets-guia.md`](planos/artefatos/pets-guia.md).
- **Depurar pets em execução**: pressione **F9** para abrir o Debug Mode — que também é o
  **editor visual de pets**: preview ampliado, atributos, texturas, aura, **várias imagens em
  camadas com cor própria**, **cores do elemento e do pet**, **elementos disponíveis por pet**,
  **abertura de `.tres` existente** e **exportação autocontida em um único `.tres`**.
