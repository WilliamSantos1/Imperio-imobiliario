# Memórias — ui

Aprendizados, padrões e decisões de interface que precisam sobreviver entre sessões.
Decisões do projeto inteiro vão em `MEMORIA.md`.

## Padrões e convenções
- Painel do lote (`show_cell_panel`): só informação + ações de compra/aluguel; vender, demolir e
  construir ficam no modal `OPÇÕES DO LOTE` (`_property_modal_root`), aberto pelo botão de
  engrenagem `⚙` no cabeçalho (`_cell_manage_btn`, visível apenas em lote próprio).
- Modal de lote: raiz `Control` em tela cheia com `ColorRect` escurecido (somente **clique
  esquerdo** fecha) e `PanelContainer` central com `ScrollContainer` → `_property_modal_body`.
  `refresh_all` e o fim de `show_cell_panel` chamam `_refresh_property_modal_if_open` para
  atualizar o modal após construir/demolir/mudança de saldo.
- Conteúdo do modal: `VENDER LOTE` sempre; casa mostra `DEMOLIR LOTE`; terreno vazio mostra
  `CONSTRUIR NO LOTE` com cards (`_make_build_card`) contendo prévia do tile do prefab
  (`_make_prefab_preview`, `AtlasTexture` da linha `HOUSE_ROW` do atlas), nome, custo, dias de
  obra, aluguel previsto e botão `Construir`/`Sem saldo`. Os cards seguem a ordem de
  `GameConfig.get_house_prefabs()` (custo crescente de construção).
- Ao limpar containers reconstruídos com frequência, use `remove_child` antes de `queue_free`
  para não deixar nós antigos visíveis no mesmo frame.
- `_input` ignora o clique-fora que fecha o painel do lote enquanto o modal está aberto; `Esc`,
  `✕`, clique esquerdo no fundo fecham o modal; `hide_cell_panel` também fecha o modal. Eventos
  de roda do mouse (`MOUSE_BUTTON_WHEEL_*`) nunca fecham modal nem painel.

## Decisões
- 2026-12-29: removido o aviso "Venda paga 90% do valor pago..." e os botões inline de vender,
  demolir e construir do painel do lote; essas ações foram para o modal de gerenciamento.
- 2026-12-29: modal de terreno vazio exibe a lista de modelos construíveis com imagem e
  informações; após construir/demolir o modal permanece aberto e atualiza o conteúdo; vender
  fecha o modal.
- 2026-12-29: fechamento por clique fora restrito ao botão esquerdo (roda do mouse/scroll fora
  não fecha); modelos listados em ordem crescente de custo de construção; custo exibido usa
  `get_build_cost(prop, build_cfg, chunk, game_config)` (80% do valor de mercado no lote).

- Menu de objetivos: cada card é um `PanelContainer` com `mouse_filter = STOP` e
  `gui_input` chamando `GameManager.action_focus_chunk`; labels e VBox/HBox internos usam
  `MOUSE_FILTER_IGNORE` para o clique não ser engolido; o botão `Desbloquear Setor` fica dentro
  do card e consome o próprio clique. Em `_input`, clique esquerdo fora fecha o menu, exceto no
  botão `Objetivos` (que continua alternando) e na roda do mouse.

## Armadilhas conhecidas
- Não mostrar o botão de engrenagem em lote à venda nem em células sem propriedade.
- O botão de engrenagem usa o `property_id` guardado em `_cell_panel_prop_id`; limpe ao trocar
  de seleção e esconda em `show_locked_chunk_panel`.
- `_make_build_card` usa `_game.property_manager.get_build_cost(prop, build_cfg, chunk,
  _game.game_config)` (80% do valor de mercado no lote), enquanto o aluguel previsto usa
  `get_build_rent(prop, build_cfg, chunk)`. Em `gui_input`/`_input`, cheque
  `button_index == MOUSE_BUTTON_LEFT` antes de fechar painéis/modais, senão a roda do mouse fecha.
