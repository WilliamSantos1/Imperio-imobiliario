# Memórias — gameplay

Aprendizados, padrões e decisões das regras de negócio que precisam sobreviver entre sessões.
Decisões do projeto inteiro vão em `MEMORIA.md`.

## Padrões e convenções
- Valores de imóveis são derivados, não sorteados: `_apply_value_factors` aplica
  `round(base × chunk.get_value_multiplier() × (1 + adj_speciais × special_building_bonus_pct))`
  a preço e aluguel; `PropertyData` guarda base, fatores e resultado.
- `refresh_property_values_from_map` reaplica a fórmula após carregar save (também migra v1).
- Venda passa por `PropertyManager.sell_property` e `GameManager.action_sell_property`, que
  sincronizam inventário, UI e objetivos.
- `purchase_price` guarda o valor pago na compra; `get_paid_value()` cai para `price` em saves
  antigos; `GameConfig.get_sale_price` aplica a perda de 10% (`property_sale_loss_pct`).
- `GameConfig.get_monthly_property_tax` calcula a taxa mensal (1% do `price`); a cobrança e as
  vendas forçadas ficam em `PropertyManager.process_monthly_cycle(economy, game_config)`.
- Construção/demolição alteram simultaneamente `CellData.type`/`visual_variant` e o
  `PropertyData` (tipo, preço/aluguel, ocupação); `GameManager` chama `MapManager.refresh_cell`
  para repintar o tile e sincroniza inventário/objetivos.
- `PropertyManager.get_build_cost(prop, target_cfg, chunk, game_config)` aplica
  `construction_cost_pct` (80%) sobre o valor de mercado do prefab no lote
  (`round(base_price × _get_lot_value_multiplier(prop, chunk))`); `get_build_rent` usa o mesmo
  `_get_lot_value_multiplier` (renda da chunk × bônus de prédios especiais do lote).
  `build_property` soma o custo ao `purchase_price` acumulado e `demolish_property` preserva o
  `purchase_price`. `GameConfig.get_house_prefabs()` ordena por `base_price` crescente (equivale
  a custo crescente no mesmo lote).
- **Pets — cálculo:** `PetStatCalculator.calculate(pet, balance, modifiers)` sempre reconstrói o
  valor a partir de `pet.data.base_*`; nunca acumule sobre o resultado anterior. `get_breakdown()`
  explica base/bônus de potencial/bônus de nível/final (é o que o Debug exibe). Multiplicadores e
  crescimento só vêm de `PetBalanceConfig` (`resources/pets/pet_balance.tres`).
- **Pets — dados:** `PetInstance.create_from_species()` **duplica** o `PetData` da espécie; use
  `duplicate_for_edit()` (cópia profunda de data, aura e modificadores) antes de editar em
  qualquer ferramenta, para não contaminar catálogo nem outras instâncias. Raridade é enum e
  nunca entra na fórmula de atributos.
- **Pets — renderização:** `PetVisual` é a única porta dos shaders (3 `ShaderMaterial` criados uma
  vez no `_init`); trocar elemento/textura/aura usa `set_element`, `set_texture_layer`,
  `set_aura_config` e cada um só mexe na própria camada. Novos elementos/texturas/auras são
  `.tres` descobertos por `PetCatalog` — não adicionar `if` por id em shader ou visual.
- **Pets — inventário:** `InventoryManager.sync_pets(pets, selected_pet_id)` remove só a categoria
  `"pet"` e recria os itens, sempre depois de `sync_properties` no carregamento; metadados do item
  espelham level, potencial, raridade, elemento, textura e atributos finais.
- **Pets — composição:** `PetData.images` é a lista de camadas (ordem da lista = ordem de
  desenho), `base_image_index` escolhe a silhueta da aura (−1 = sem silhueta) e cada
  `PetImageData` tem `tint_color`/`tint_amount` próprios. `PetVisual.set_image_layers()` é a
  porta única para isso; `set_sprite_texture()` continua valendo para a camada 0 (compatibilidade).
- **Pets — cores em 3 níveis:** elemento (`PetElementData`, editável um por um) → cor própria do
  pet (`PetInstance.use_custom_palette` + `custom_palette`, opcional) → `tint` por imagem.
  Editar um elemento grava uma **cópia própria** em `PetInstance.elements` (`_ensure_editable_element`
  no Debug); o catálogo nunca é editado. `PetElementData` **herda** de `PetPaletteData`.
- **Pets — export autocontido:** `PetCatalog.save_pet_autocontained(pet, path)` duplica o pet,
  chama `prepare_self_contained()` (embebe bytes dos PNGs, copia elementos/texturas usados e
  tira `resource_path` de sub-recursos) e só então grava — o `.tres` resultante não referencia
  `resources/pets/`. `PetInstance.duplicate_for_edit()` já devolve árvore sem `resource_path`,
  porque `Resource.duplicate()` cria instância nova.

## Decisões
- 2026-12-29: preço e aluguel base fixos por tipo (Casa 15000/2600; Terreno Vazio 8000/1200);
  únicos fatores externos por enquanto: renda da chunk e prédios especiais adjacentes.
- 2026-12-29: venda imediata por 90% do valor efetivamente pago (`purchase_price`), sem custo em
  dias; propriedade alugada pode ser vendida e o inquilino sai.
- 2026-12-29: taxa mensal de 1% do valor de mercado por imóvel adquirido, paga no fim do mês
  depois do aluguel; sem saldo, venda automática da propriedade mais barata (valor de venda) até
  cobrir as taxas restantes.
- 2026-12-29: `SAVE_VERSION = 3`; versões futuras são rejeitadas e saves v1/v2 são migrados no
  carregamento (v2 sem `purchase_price` assume o valor de mercado para imóveis próprios).
- 2026-12-29: casas são 4 prefabs mapeados por `PropertyTypeConfig.house_variant` (0..3) à
  variante visual do tile (`TilesetBuilder`); `GameConfig.resolve_property_type_id` faz a
  resolução e a carga do save também re-resolve pela célula, migrando o id antigo `house`.
- 2026-12-29: construção em terreno vazio paga **80% do valor de mercado do prefab no lote**
  (`construction_cost_pct = 0,80` sobre `base_price × renda da chunk × (1 + bônus dos prédios
  especiais)`; em Baixa Renda sem bônus: Térrea R$ 8.160, Tijolo R$ 10.880, Sobrado R$ 13.600,
  Moderna R$ 17.680) e consome `construction_days_cost` dias (Térrea 4, Tijolo 5, Sobrado 6,
  Moderna 8); o custo soma ao `purchase_price` (base da venda de 90%). Demolição é grátis, sem
  dias e sem reembolso; o `purchase_price` acumulado permanece. `GameConfig.get_house_prefabs()`
  lista os prefabs por custo crescente (`base_price`).
- 2026-12-30: `SAVE_VERSION = 4` — nova seção `pets` (`{"pets": [...], "selected_pet_id": ...}`);
  saves v1–v3 continuam aceitos (sem a seção, os pets iniciam vazios) e versões futuras são
  rejeitadas. `save_game(..., path, pet_manager)` ganhou o parâmetro opcional no fim.
- 2026-12-30: Debug Mode de pets no **F9** (Esc fecha), em `CanvasLayer` próprio (`layer = 20`)
  montado em código por `PetDebug.setup(pet_manager)`; edita sempre `duplicate_for_edit()` e só
  persiste com `save_current_pet(caminho)` (aceita `res://` e `user://`, cria a pasta).
- 2027-01-01: o Debug Mode virou **editor visual** (imagens em camadas, cores, elementos
  disponíveis, abrir `.tres`) em vez de um menu para o jogador — telas de jogador seguem sendo
  frente `ui`. Editar pets existentes só a partir de arquivos `.tres` (`species/` e `saved/`),
  sempre em cópia isolada.
- 2027-01-01: export de pet em **um único `.tres` autocontido** (`save_pet_autocontained`) —
  PNGs embutidos como bytes, elementos/texturas/aura/skills como sub-recursos; a dependência de
  `resources/pets/` desaparece do arquivo.
- 2027-01-01: `PetElementData extends PetPaletteData` (os 5 tons vivem só na paleta) e
  `available_element_ids` vazio em `PetData` significa "todos os elementos".

- `GameManager.action_focus_chunk(chunk_id)` centraliza o foco de câmera em um setor
  (`_get_chunk_center_px` com origem + tamanho da chunk × `tile_size`), reaproveitado pelo
  desbloqueio e pelos cards do menu de objetivos.

## Armadilhas conhecidas
- Não reintroduzir ajuste de preço na chunk 0 (`starting_affordable_ceiling` foi removido):
  a acessibilidade vem dos valores base fixos com o multiplicador de Baixa Renda.
- `PropertyData.from_dict` usa defaults para saves antigos, mas a fonte final dos valores após
  load é `refresh_property_values_from_map`.
- Ao construir/demolir, capture `prop.get_paid_value()` antes de chamar `_apply_value_factors`
  (que recalcula `price`) para não perder a base do valor pago acumulado.
- Obra que cruza o fim do mês dispara `month_completed` dentro de `consume_days` já com a casa
  nova: ela entra no fechamento (taxa/aluguel) e pode até ser vendida automaticamente se faltar
  saldo para as taxas.
- **Pets:** `PetCatalog._load_dir` varre diretório em tempo de execução — `.tres` novos precisam
  estar no projeto (reimportado) para aparecerem; em build exportado a varredura pode não achar
  arquivos, então se for necessário empacotar espécies, referencie-as explicitamente. O Debug grava
  em `res://resources/pets/saved/`, que só funciona em execução do editor/projeto (não em export
  com `res://` somente-leitura — use `user://` nesse caso).
- **Pets:** o shader de paleta **substitui** a cor onde o alfa é opaco (`palette_strength = 1`),
  então a camada de sprite original fica embaixo só como referência/alinhamento; a textura é
  desenhada com o alfa do sprite e a aura não cobre o corpo (é anulada onde o próprio alfa é ~1).
- **Pets (editor):** em GDScript, `Array[String]()` **não** é válido como expressão de atribuição
  (`Cannot call on an expression`); use `var lista: Array[String] = []` e depois atribua.
- **Pets (editor):** todo controle atribuído em `_sync_controls_from_pet`/`_sync_*` que emite
  sinal (`button_pressed`, `value`) precisa correr com `_syncing = true`, senão o handler chama
  `_refresh_all()` → `_sync_*` de novo e entra em recursão. `_sync_*` guardam/restauram o valor
  anterior para poderem ser aninhados.
- **Pets (editor):** `_save_path_edit` é atualizado por `_make_default_save_path()` quando o
  texto é vazio **ou igual a `_last_default_save_path`** — por isso `_on_open_path_pressed()`
  **não** pode gravar o caminho aberto em `_last_default_save_path` (senão o padrão sobrescreve
  o caminho do arquivo aberto no próximo sync).
- **Pets (teste):** um `.tres` de `Resource` sempre tem `ext_resource` do **script**; para
  provar autocontenção, verifique `not text.contains("res://resources/pets")` (não
  `not text.contains("ext_resource")`).
