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
- `scripts/persistence/`: `SaveManager` (JSON em `user://savegame.json`, `SAVE_VERSION = 3`,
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
  inquilino 3 dias, desbloquear setor **não consome dias** (`unlock_days_cost` e
  `default_unlock_days_cost` ficam em 0 e o desbloqueio não chama `consume_days`);
  "Passar Mês" manual (`advance_month_manual`).
- **Tipos de propriedade (defaults em código, `ensure_defaults()`):**
  - Casas são 4 prefabs (modelos), cada um ligado a uma variante visual do tile
    (`PropertyTypeConfig.house_variant` 0..3, mesma ordem de `TilesetBuilder`); todos têm
    80% de chance de alugar por mês quando vagos, 14% de saída do inquilino, compra 2 dias,
    marketing 3 dias e tempo de obra próprio (`PropertyTypeConfig.construction_days_cost`):
    - `house_terrea` — Casa Térrea (variante 0, telhado terracota): preço base R$ 12.000;
      aluguel base R$ 2.100; obra 4 dias.
    - `house_sobrado` — Sobrado (variante 1, telhado azul-ardósia): preço base R$ 20.000;
      aluguel base R$ 3.500; obra 6 dias.
    - `house_moderna` — Casa Moderna (variante 2, laje com ar-condicionado): preço base
      R$ 26.000; aluguel base R$ 4.500; obra 8 dias.
    - `house_tijolo` — Casa de Tijolo (variante 3, telhado de tijolo): preço base R$ 16.000;
      aluguel base R$ 2.800; obra 5 dias.
  - `empty_lot` — Terreno Vazio: preço base R$ 8.000; aluguel base R$ 1.200; 70% / 16%;
    compra 1 dia; marketing 2 dias; `house_variant = -1`, obra 0 (não é construível).
  - `GameConfig.resolve_property_type_id(cell_type, visual_variant)` escolhe o prefab de casa
    pela variante visual da célula; `GameConfig.get_house_prefabs()` lista as construções
    disponíveis ordenadas por custo crescente (`base_price`, desempate pela variante); carregar
    save antigo com `property_type_id = "house"` resolve o prefab pela mesma variante do mapa e
    recalcula os valores.
- **Compra:** só propriedades `AVAILABLE`; vira `OWNED` / `VACANT`; entra no inventário.
- **Venda:** qualquer propriedade `OWNED` do jogador (desocupada ou alugada) pode ser vendida
  imediatamente por **90% do valor efetivamente pago na compra** (`round(purchase_price × 0,90)`,
  perda configurável em `GameConfig.property_sale_loss_pct = 0,10`), sem custo em dias nem taxa
  de corretagem. O lote guarda `purchase_price` ao ser comprado. Se houver inquilino, ele sai; o
  lote volta a `AVAILABLE` / `AVAILABLE_FOR_SALE` com `purchase_price = 0`,
  `purchased_on_month_index = -1`, `months_owned = 0` e `total_earned = 0`; sai do inventário.
  `PropertyManager.get_sale_price(prop, game_config)` e `sell_property` (emite `property_sold`);
  a UI expõe a venda no modal de gerenciamento do lote (botão de engrenagem) e no inventário.
- **Construção (terreno vazio possuído):** no modal de gerenciamento de um `empty_lot` do
  jogador, a seção `CONSTRUIR NO LOTE` lista os 4 prefabs de casa em **ordem crescente de custo
  de construção** (imagem de prévia do modelo recortada do atlas + nome, custo, prazo em dias,
  aluguel previsto e botão `Construir`/`Sem saldo`). O custo é **80% do valor de mercado do
  prefab no lote** (`round(round(base_price × renda da chunk × (1 + bônus dos prédios especiais))
  × construction_cost_pct)`, `GameConfig.construction_cost_pct = 0,80`), via
  `PropertyManager.get_build_cost(prop, target_cfg, chunk, game_config)`: em lote de Baixa Renda
  sem prédios especiais, Térrea R$ 8.160, Tijolo R$ 10.880, Sobrado R$ 13.600, Moderna
  R$ 17.680 (valores acompanham os fatores do lote). Ao construir
  (`GameManager.action_build_property`), paga-se o custo na hora, consome-se
  `construction_days_cost` dias (`time_manager.consume_days`, que pode disparar o fechamento
  mensal já com a casa nova) e a célula vira `HOUSE` com a variante visual do prefab e o imóvel
  vira o tipo escolhido (`price`/`aluguel` de mercado recalculados, ocupação `VACANT`, chances
  do tipo). O custo da obra **soma ao `purchase_price`** (valor pago acumulado: terreno +
  obras), que segue sendo a base da venda de 90%. Saldo insuficiente ou tipo inválido não
  altera nada.
- **Demolição:** uma casa possuída (`property_type_id != "empty_lot"`) pode ser demolida pela
  opção `Demolir lote` do modal de gerenciamento, sem custo em dinheiro nem em dias e sem
  reembolso. A célula vira `EMPTY` e o imóvel vira `empty_lot` com preço/aluguel do terreno
  vazio no lote; se houver inquilino, ele sai (`VACANT`). O `purchase_price` acumulado é mantido
  (o investimento continua sendo a base da venda de 90%). Terreno vazio não pode ser demolido.
- **Taxa mensal por propriedade:** toda propriedade adquirida paga mensalmente uma taxa de
  **1% do valor de mercado atual** (`round(price × monthly_property_tax_rate)`, configurável em
  `GameConfig.monthly_property_tax_rate = 0,01`; vale também para imóveis vagos). No fim do mês o
  aluguel é creditado primeiro e depois as taxas são debitadas (`process_monthly_cycle`).
  **Se o saldo não cobrir as taxas, o jogo vende automaticamente propriedades** (da menor para a
  maior base de venda, pelo mesmo valor de 90% do pago) até que o saldo cubra a taxa das
  restantes; o resumo mensal lista as taxas pagas e as vendas forçadas.
- **Aluguel:** ação ativa "procurar inquilino" (chance de 85% via `active_marketing_rent_chance`
  no código; custa dias mesmo em falha); virada mensal paga aluguel de quem já estava alugado,
  depois rola saída do inquilino; propriedades vagas rolam chance de alugar para o mês seguinte.
  Aluguel é mensal, creditado no `month_completed`.
- **Progressão:** 12 objetivos em 4 tiers (1: 1 imóvel, 1 mês, R$ 25k em caixa; 2: 2 imóveis,
  2 alugados, R$ 5k de aluguel; 3: 4 imóveis, R$ 12k de aluguel, R$ 35k em caixa; 4: 6 imóveis,
  4 alugados, R$ 22k de aluguel). Cumprir objetivo libera chunk vizinho da fronteira + bônus em
  dinheiro, sem custo em dias; missões são sorteadas por tier com seed do mundo. No menu de
  objetivos, clicar no card de um setor desloca a câmera para o centro do setor (limitada à área
  desbloqueada, via `GameManager.action_focus_chunk`); o menu fecha com clique esquerdo fora dele
  (exceto no botão `Objetivos`, que continua alternando) ou ao clicar em `Desbloquear Setor`;
  roda do mouse não fecha.
- **Persistência:** `user://savegame.json` com versão 3. `PropertyData` guarda `purchase_price`,
  `base_price`, `base_rent`, `adjacent_special_buildings` e `special_bonus_pct`, além do
  `price`/`monthly_rent` finais. Construção/demolição alteram `CellData.type`/`visual_variant`
  e `property_type_id`, que já são persistidos no save v3 (sem mudança de schema). Ao carregar,
  os valores são recalculados a partir dos fatores e da célula do mapa (migra saves v1/v2; em
  save v2 sem `purchase_price`, imóvel próprio assume o valor de mercado atual como base da
  venda).
- **UI do lote:** o painel de informações do lote exibe o tipo/prefab e a renda do setor no
  cabeçalho, e em "FATORES DE VALORIZAÇÃO" mostra `Renda do setor` (rótulo + multiplicador),
  `Prédios especiais (N)` com `+N%` **somente quando há prédios especiais adjacentes**,
  `Preço final` e `Aluguel mensal`. Preço base e aluguel base não aparecem no painel. Para lote
  próprio, mostra `Valor pago`, `Taxa mensal (-1%)`, `Total ganho`, `Meses em posse`, sem o
  aviso de venda com perda e sem botões inline de vender/demolir/construir. No cabeçalho do
  painel há um botão de engrenagem (`⚙`, somente em lote próprio) que abre o modal
  `OPÇÕES DO LOTE`: lote construído mostra `Vender lote (valor)` e `Demolir lote`; terreno vazio
  mostra `Vender lote (valor)` e a lista `CONSTRUIR NO LOTE`, ordenada do modelo mais barato ao
  mais caro, com imagem de prévia de cada prefab e suas informações (custo, dias de obra, aluguel
  previsto, botão `Construir`/`Sem saldo`). O modal atualiza o conteúdo após construir/demolir e
  fecha ao vender, no ✕, no Esc ou em clique esquerdo fora dele — roda do mouse/scroll fora não
  fecha o modal nem o painel do lote. O inventário mostra taxa por imóvel e o botão de venda com
  o valor de 90% do pago; o resumo mensal mostra `Taxas pagas`, `Imóveis taxados`, `Saldo em
  caixa` e lista eventuais vendas forçadas.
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
| 2026-12-29 | Venda de lote comprado = 90% do valor efetivamente pago (`purchase_price`), imediata, sem custo em dias; inquilino sai e o lote volta ao mercado | Pedido do dono do jogo: venda deve ter perda de 10% sobre o que foi pago |
| 2026-12-29 | Save v2; saves v1 continuam carregando com preço/aluguel recalculados pelos fatores | Manter compatibilidade e aplicar a regra de avaliação vigente |
| 2026-12-29 | Casas divididas em 4 prefabs (`house_terrea`, `house_sobrado`, `house_moderna`, `house_tijolo`), cada um com variante visual, nome, preço e aluguel próprios; id antigo `house` é resolvido pela variante da célula ao carregar | Dar modelos de casa com preços distintos sem criar novos assets visuais |
| 2026-12-29 | Painel do lote deixa de exibir preço base e aluguel base; linha de prédios especiais só aparece se houver prédio especial adjacente | Manter o painel conciso e mostrar apenas fatores externos ativos |
| 2026-12-29 | Taxa mensal por propriedade adquirida = 1% do valor de mercado atual (`monthly_property_tax_rate`), cobrada no fechamento do mês; sem saldo, venda automática das propriedades mais baratas até cobrir as taxas restantes | Pedido do dono do jogo: taxas mensais por imóvel adquirido e venda de imóveis para pagá-las quando faltar dinheiro; percentual 1% escolhido como padrão configurável |
| 2026-12-29 | Save v3 guarda `purchase_price`; save v2 sem o campo usa o valor de mercado como base da venda | Manter compatibilidade com saves existentes |
| 2026-12-29 | Terreno vazio possuído pode ser construído com qualquer prefab de casa pagando o valor de mercado do prefab no lote e consumindo os dias de obra (`construction_days_cost`: Térrea 4, Tijolo 5, Sobrado 6, Moderna 8); o custo soma ao `purchase_price` | Pedido do dono do jogo: construir edifícios (prefabs) em terreno vazio próprio com custo equivalente e tempo variável por tipo |
| 2026-12-29 | Casa possuída pode ser demolida sem custo/dias/reembolso, virando `empty_lot` (célula `EMPTY`); inquilino sai e o `purchase_price` acumulado é mantido | Pedido do dono do jogo: demolir construção de imóvel adquirido e voltar a terreno vazio |
| 2026-12-29 | Custo de construção = 80% do valor base do prefab (`construction_cost_pct = 0,80`, sem multiplicadores do lote) | Correção do dono do jogo: custo da obra deve ser 80% do valor base da casa |
| 2026-12-29 | Ações de gerenciar o lote (vender, demolir, construir) ficam num modal aberto pelo botão de engrenagem no painel do lote; o aviso de venda de 90% sai do painel | Correção do dono do jogo: painel de informações mais limpo, sem aviso de venda, com modal de opções e lista de modelos com imagem |
| 2026-12-29 | Custo de construção = 80% do valor de mercado do prefab no lote (renda da chunk × prédios especiais); lista de modelos em ordem crescente de custo; roda do mouse fora não fecha modal/painel | Correção do dono do jogo: usar valor de mercado como base, ordenar do mais barato ao mais caro e evitar fechamento acidental no scroll |
| 2026-12-29 | Novo sistema de pets (colecionáveis, **sem combate nesta etapa**): atributos, raridade independente de potencial 0–5, skills vazias, elementos por shader, texturas, aura, componente visual reutilizável, Debug Mode e preparação para o inventário; placeholder `sprites/pets/teste.png` | Pedido do dono do jogo; plano detalhado em `planos/em-execucao/sistema-de-pets.md`, responsável `gameplay` |

## A definir (não assumir como decidido)

- Regras além do protótipo: contratos/duração de aluguel, inadimplência, melhorias/reformas,
  eventos, dificuldade e condições de vitória/derrota.
- Valor/forma final da taxa mensal por propriedade (hoje 1% do valor de mercado, configurável)
  e se imóveis vagos devem pagar o mesmo valor ou uma taxa reduzida (hoje pagam igual).
- Ajuste fino dos tempos de obra por prefab (hoje 4/5/6/8 dias em `game_config.gd`), custo ou
  prazo de demolição e se a obra deve ser um estado em andamento (hoje a obra é resolvida na
  ação: paga, consome os dias e o imóvel já vira a construção).
- Dinâmica futura dos fatores: reajuste/variação do nível de renda da chunk ou dos prédios
  especiais ao longo da partida (hoje definidos na geração e estáveis).
- Ampliação de conteúdo: novos tipos de propriedade, construções especiais, regiões, objetivos e
  textos; migrar defaults de `game_config.gd` para `resources/*.tres`.
- Escopo da UI base (menus, onboarding, telas) — ver `planos/em-execucao/base-ui.md`.
- Estratégia de testes/validação automatizada no Godot.
