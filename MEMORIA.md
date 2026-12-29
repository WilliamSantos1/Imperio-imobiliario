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
- `scripts/persistence/`: `SaveManager` (JSON em `user://savegame.json`, `SAVE_VERSION = 1`,
  salva mapa, economia, tempo, propriedades, inventário, objetivos e câmera).
- `scripts/core/game_manager.gd`: orquestra tudo por sinais e ações (`action_*`).
- `scripts/ui/`: `HudTheme`, `UIManager` (HUD, painel de célula/propriedade, painel de setor
  bloqueado, inventário, objetivos, resumo mensal, toasts).

## Regras e conteúdo vigentes (protótipo)

- **Mapa:** `resources/default_map_config.tres` — 15 chunks em grade 5x3, cada chunk 10x10,
  tile 64 px, `world_seed = 0` (gera seed aleatória por partida); pesos: casa 2.6, vazio 2.0,
  grama 3.2, água 1.1;
  4–12 propriedades por chunk (mín. 5 no chunk inicial); 2–3 construções especiais por chunk
  (bônus de 20% em preço/aluguel para propriedades adjacentes).
- **Economia inicial:** saldo inicial R$ 24.000; teto para garantir propriedade acessível no
  chunk 0: R$ 18.000; moeda formatada como `R$ 1.234`.
- **Tempo:** começa Dia 1, Mês 1, Ano 1; 30 dias por mês; comprar custa 2 dias (padrão), procurar
  inquilino 3 dias, desbloquear setor 2 dias; "Passar Mês" manual (`advance_month_manual`).
- **Tipos de propriedade (defaults em código, `ensure_defaults()`):**
  - `house` — Casa: preço R$ 12.000–19.500; aluguel R$ 2.100–3.400; 80% chance de alugar por mês
    quando vazia; 14% chance de o inquilino sair; compra 2 dias; marketing 3 dias.
  - `empty_lot` — Terreno Vazio: preço R$ 6.000–11.000; aluguel R$ 950–1.750; 70% / 16%;
    compra 1 dia; marketing 2 dias.
- **Compra:** só propriedades `AVAILABLE`; vira `OWNED` / `VACANT`; entra no inventário.
- **Aluguel:** ação ativa "procurar inquilino" (chance de 85% via `active_marketing_rent_chance`
  no código; custa dias mesmo em falha); virada mensal paga aluguel de quem já estava alugado,
  depois rola saída do inquilino; propriedades vagas rolam chance de alugar para o mês seguinte.
  Aluguel é mensal, creditado no `month_completed`.
- **Progressão:** 12 objetivos em 4 tiers (1: 1 imóvel, 1 mês, R$ 25k em caixa; 2: 2 imóveis,
  2 alugados, R$ 5k de aluguel; 3: 4 imóveis, R$ 12k de aluguel, R$ 35k em caixa; 4: 6 imóveis,
  4 alugados, R$ 22k de aluguel). Cumprir objetivo libera chunk vizinho da fronteira + bônus em
  dinheiro; missões são sorteadas por tier com seed do mundo.
- **Persistência:** `user://savegame.json` com versão 1.
- **Observação:** `property_types` e `unlock_objectives` não estão preenchidos nos `.tres`; valem
  os defaults montados em `game_config.gd`.

## Decisões tomadas

| Data | Decisão | Motivo / contexto |
| --- | --- | --- |
| 2026-12-29 | Estrutura de memória por papel (`handoff.md`, `historico.md`, `memorias.md`) e planos separados em `em-execucao/`, `executados/` e `artefatos/` | Permitir retomada por múltiplos harnesses sem perder contexto, com burocracia mínima |
| 2026-12-29 | Unificar projeto Godot e documentação na mesma raiz de repositório | Evitar duas cópias divergentes; um único commit cobre código + memória/plano |
| 2026-12-29 | Frentes separadas por chat: `gameplay` (regras/conteúdo), `ui` (interface) e `orquestrador` (organização) | Cada agente tem pasta e handoff próprios; a coordenação passa por `planos/em-execucao/` |
| 2026-12-29 | Planos ativos: `base-regras-e-conteudo.md` (gameplay) e `base-ui.md` (ui) | Desenvolver a base do projeto: regras, conteúdo e UI correspondente |

## A definir (não assumir como decidido)

- Regras além do protótipo: venda de propriedades, contratos/duração de aluguel, inadimplência,
  melhorias/reformas, eventos, dificuldade e condições de vitória/derrota.
- Ampliação de conteúdo: novos tipos de propriedade, construções especiais, regiões, objetivos e
  textos; migrar defaults de `game_config.gd` para `resources/*.tres`.
- Escopo da UI base (menus, onboarding, telas) — ver `planos/em-execucao/base-ui.md`.
- Estratégia de testes/validação automatizada no Godot.
