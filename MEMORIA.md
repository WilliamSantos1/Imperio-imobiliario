# MEMORIA.md — Memória do Projeto

Fatos estáveis e decisões que valem para todo agente, em qualquer harness.
Atualize com cuidado: o que está aqui é tratado como verdade acordada.
Histórico detalhado fica em `agentes/<papel>/historico.md`; planos ficam em `planos/`.

## Contexto estável

- **Engine:** Godot 4.8 stable (GDScript, renderer GL Compatibility). Nesta máquina o executável
  fica em `C:\Users\willi\OneDrive\Desktop\William\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe`.
- **Tema:** simulador 2D top-down de gerenciamento imobiliário — compra e aluguel de propriedades,
  com mapa procedural, calendário e desbloqueio progressivo de setores. Referência estética de
  navegação: mapa de GTA San Andreas.
- **Idioma da documentação, da UI e dos commits:** português.
- **Fonte de regras:** `AGENTS.md`. Visão geral do código: `README.md`.
- **Repositório único:** a raiz `C:\Users\willi\OneDrive\Documentos\Projeto Padrão` contém ao mesmo
  tempo a documentação de agentes/planos e o projeto Godot (`project.godot`). A antiga pasta
  `Desktop\William\Jogo dos Pets` foi absorvida e removida (a pasta `.godot/` antiga era só cache).
- **Remoto:** `origin` = `https://github.com/WilliamSantos1/Imperio-imobiliario`, branch `main`.
  Credenciais salvas pelo Git Credential Manager no Windows após o primeiro push autenticado.

## Estrutura do código Godot (já implementado)

- `scenes/main.tscn`: nó `Main` (`GameManager`) com `MapManager`, `ChunkManager`, `CameraController`,
  `EconomyManager`, `PropertyManager`, `InventoryManager`, `TimeManager`, `UnlockManager`,
  `UIManager`.
- `scripts/config/`: `GameConfig`, `MapConfig`, `PropertyTypeConfig`, `UnlockObjectiveConfig`
  (Resources `.tres` em `resources/`).
- `scripts/data/`: `CellData`, `ChunkData`, `PropertyData`, `InventoryItemData`.
- `scripts/map/`: `ChunkGenerator` (geração procedural + validação), `ChunkManager`,
  `TilesetBuilder` (atlas procedural), `Cell`, `MapManager`.
- `scripts/camera/`: câmera com WASD/setas, arrastar, zoom e limites da área desbloqueada.
- `scripts/economy/`: `EconomyManager`, `PropertyManager`, `InventoryManager`.
- `scripts/time/`: `TimeManager` (calendário, custo em dias, virada mensal única).
- `scripts/progression/`: `UnlockManager` (objetivos e desbloqueio de setores/chunks).
- `scripts/persistence/`: `SaveManager` (JSON em `user://savegame.json`, `SAVE_VERSION = 2`,
  salva mapa, economia, tempo, propriedades, inventário, objetivos e câmera; save v1 carrega
  com preço/aluguel recalculados pelos fatores; versões futuras são rejeitadas).
- `scripts/core/game_manager.gd`: orquestra tudo por sinais e ações (`action_*`).
- `scripts/ui/`: `HudTheme`, `UIManager` (HUD, painel de célula/propriedade, painel de setor
  bloqueado, inventário, objetivos, resumo mensal, toasts).

## Regras e conteúdo vigentes (protótipo)

- **Mapa:** `resources/default_map_config.tres` — 15 chunks em grade 5x3, cada chunk 10x10,
  tile 64 px, `world_seed = 0` (gera seed aleatória por partida); pesos: casa 2.6, vazio 2.0,
  grama 3.2, água 1.1;
  4–12 propriedades por chunk (mín. 5 no chunk inicial); 2–3 construções especiais por chunk
  (bônus de 20% em preço/aluguel para propriedades adjacentes).
- **Economia inicial:** saldo inicial R$ 24.000; moeda formatada como `R$ 1.234`.
- **Preço e aluguel (base fixa + fatores externos):** cada tipo tem valor base fixo. O valor final
  só muda por fatores externos, e a mesma fórmula vale para preço e aluguel mensal:
  `valor_final = round(valor_base × multiplicador_renda_chunk × (1 + 0,20 × prédios_especiais_adjacentes))`.
  - Renda da chunk (`value_tier`, definido pelo tier na geração): Baixa Renda ×0,85 (tier ≤ 1),
    Classe Média ×1,00 (tier ≤ 3), Classe Alta ×1,35 (tier ≥ 4).
  - Prédios especiais adjacentes (regra `_count_adjacent_special_buildings`, raio 2 para prédios
    2x2 e 1 para 1x1): +20% cada, acumulativo.
  - Não há sorteio de preço/faixa nem arredondamento extra; `starting_affordable_ceiling` e o
    antigo ajuste de preço da chunk 0 foram removidos (os valores fixos mantêm a chunk inicial
    acessível com o saldo inicial).
- **Tempo:** começa Dia 1, Mês 1, Ano 1; 30 dias por mês; comprar custa 2 dias (padrão), procurar
  inquilino 3 dias, desbloquear setor 2 dias; "Passar Mês" manual (`advance_month_manual`).
- **Tipos de propriedade (defaults em código, `ensure_defaults()`):**
  - Casas são 4 prefabs (modelos), cada um ligado a uma variante visual do tile
    (`PropertyTypeConfig.house_variant` 0..3, mesma ordem de `TilesetBuilder`); todos têm
    80% de chance de alugar por mês quando vagos, 14% de saída do inquilino, compra 2 dias e
    marketing 3 dias:
    - `house_terrea` — Casa Térrea (variante 0, telhado terracota): preço base R$ 12.000;
      aluguel base R$ 2.100.
    - `house_sobrado` — Sobrado (variante 1, telhado azul-ardósia): preço base R$ 20.000;
      aluguel base R$ 3.500.
    - `house_moderna` — Casa Moderna (variante 2, laje com ar-condicionado): preço base
      R$ 26.000; aluguel base R$ 4.500.
    - `house_tijolo` — Casa de Tijolo (variante 3, telhado de tijolo): preço base R$ 16.000;
      aluguel base R$ 2.800.
  - `empty_lot` — Terreno Vazio: preço base R$ 8.000; aluguel base R$ 1.200; 70% / 16%;
    compra 1 dia; marketing 2 dias.
  - `GameConfig.resolve_property_type_id(cell_type, visual_variant)` escolhe o prefab de casa
    pela variante visual da célula; carregar save antigo com `property_type_id = "house"`
    resolve o prefab pela mesma variante do mapa e recalcula os valores.
- **Compra:** só propriedades `AVAILABLE`; vira `OWNED` / `VACANT`; entra no inventário.
- **Venda:** qualquer propriedade `OWNED` do jogador (desocupada ou alugada) pode ser vendida
  imediatamente pelo valor de mercado atual (`prop.price`), sem custo em dias nem taxa. Se houver
  inquilino, ele sai; o lote volta a `AVAILABLE` / `AVAILABLE_FOR_SALE` com
  `purchased_on_month_index = -1`, `months_owned = 0` e `total_earned = 0`; sai do inventário.
  `PropertyManager.sell_property` emite `property_sold`; a UI expõe "Vender por ..." no painel do
  lote e no inventário.
- **Aluguel:** ação ativa "procurar inquilino" (chance de 85% via `active_marketing_rent_chance`
  no código; custa dias mesmo em falha); virada mensal paga aluguel de quem já estava alugado,
  depois rola saída do inquilino; propriedades vagas rolam chance de alugar para o mês seguinte.
  Aluguel é mensal, creditado no `month_completed`.
- **Progressão:** 12 objetivos em 4 tiers (1: 1 imóvel, 1 mês, R$ 25k em caixa; 2: 2 imóveis,
  2 alugados, R$ 5k de aluguel; 3: 4 imóveis, R$ 12k de aluguel, R$ 35k em caixa; 4: 6 imóveis,
  4 alugados, R$ 22k de aluguel). Cumprir objetivo libera chunk vizinho da fronteira + bônus em
  dinheiro; missões são sorteadas por tier com seed do mundo.
- **Persistência:** `user://savegame.json` com versão 2. `PropertyData` guarda `base_price`,
  `base_rent`, `adjacent_special_buildings` e `special_bonus_pct`, além do `price`/`monthly_rent`
  finais. Ao carregar, os valores são recalculados a partir dos fatores do mapa (migra saves v1).
- **UI do lote:** o painel de informações do lote exibe o tipo/prefab e a renda do setor no
  cabeçalho, e em "FATORES DE VALORIZAÇÃO" mostra `Renda do setor` (rótulo + multiplicador),
  `Prédios especiais (N)` com `+N%` **somente quando há prédios especiais adjacentes**,
  `Preço final` e `Aluguel mensal`. Preço base e aluguel base não aparecem no painel.
- **Observação:** `property_types` e `unlock_objectives` não estão preenchidos nos `.tres`; valem
  os defaults montados em `game_config.gd`.

## Decisões tomadas

| Data | Decisão | Motivo / contexto |
| --- | --- | --- |
| 2026-12-29 | Estrutura de memória por papel (`handoff.md`, `historico.md`, `memorias.md`) e planos separados em `em-execucao/`, `executados/` e `artefatos/` | Permitir retomada por múltiplos harnesses sem perder contexto, com burocracia mínima |
| 2026-12-29 | Unificar projeto Godot e documentação na mesma raiz de repositório | Evitar duas cópias divergentes; um único commit cobre código + memória/plano |
| 2026-12-29 | Frentes separadas por chat: `gameplay` (regras/conteúdo), `ui` (interface) e `orquestrador` (organização) | Cada agente tem pasta e handoff próprios; a coordenação passa por `planos/em-execucao/` |
| 2026-12-29 | Planos ativos: `base-regras-e-conteudo.md` (gameplay) e `base-ui.md` (ui) | Desenvolver a base do projeto: regras, conteúdo e UI correspondente |
| 2026-12-29 | Preço e aluguel base fixos por tipo; valor final só muda por renda da chunk (×0,85/×1,00/×1,35) e prédios especiais adjacentes (+20% cada); `starting_affordable_ceiling` removido | Evitar variação aleatória de valor; fatores externos explícitos e visíveis ao jogador |
| 2026-12-29 | Venda de lote comprado pelo valor de mercado atual, imediata, sem custo em dias nem taxa; inquilino sai e o lote volta ao mercado | Atender pedido inicial de venda sem criar regras ainda não acordadas (lucro, taxa, prazo) |
| 2026-12-29 | Save v2; saves v1 continuam carregando com preço/aluguel recalculados pelos fatores | Manter compatibilidade e aplicar a regra de avaliação vigente |
| 2026-12-29 | Casas divididas em 4 prefabs (`house_terrea`, `house_sobrado`, `house_moderna`, `house_tijolo`), cada um com variante visual, nome, preço e aluguel próprios; id antigo `house` é resolvido pela variante da célula ao carregar | Dar modelos de casa com preços distintos sem criar novos assets visuais |
| 2026-12-29 | Painel do lote deixa de exibir preço base e aluguel base; linha de prédios especiais só aparece se houver prédio especial adjacente | Manter o painel conciso e mostrar apenas fatores externos ativos |

## A definir (não assumir como decidido)

- Regras além do protótipo: contratos/duração de aluguel, inadimplência, melhorias/reformas,
  eventos, dificuldade, condições de vitória/derrota e revenda com lucro ou taxa de corretagem.
- Dinâmica futura dos fatores: reajuste/variação do nível de renda da chunk ou dos prédios
  especiais ao longo da partida (hoje definidos na geração e estáveis).
- Ampliação de conteúdo: novos tipos de propriedade, construções especiais, regiões, objetivos e
  textos; migrar defaults de `game_config.gd` para `resources/*.tres`.
- Escopo da UI base (menus, onboarding, telas) — ver `planos/em-execucao/base-ui.md`.
- Estratégia de testes/validação automatizada no Godot.
