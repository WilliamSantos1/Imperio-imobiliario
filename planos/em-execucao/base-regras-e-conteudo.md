# Plano — Base do projeto: regras do jogo e conteúdo

- Estado: em execução
- Responsável: `gameplay` (chat de lógica no Godot)
- Frente irmã: `base-ui.md` (responsável: `ui`)
- Criado em: 2026-12-29
- Concluído em: —

## Objetivo
Consolidar a base do jogo: regras de compra, aluguel, economia, tempo e progressão, mais o
conteúdo inicial (tipos de propriedade, objetivos, regiões e textos), partindo do protótipo
jogável existente. A interface é tratada na frente irmã; aqui se entregam regras, dados,
código de lógica e documentação.

## Ponto de partida
Valores vigentes em `MEMORIA.md`.
- Já funcionam: mapa procedural, câmera, calendário, economia, propriedades (Casa e Terreno
  Vazio), aluguel mensal, objetivos de desbloqueio, save/load e HUD.
- `property_types` e `unlock_objectives` só existem como defaults em
  `scripts/config/game_config.gd`; os `.tres` não os preenchem.
- Não existem (a decidir): venda de propriedades, contratos/duração de aluguel, inadimplência,
  melhorias, eventos, condições de vitória/derrota.

## Entregáveis
1. `planos/artefatos/base-regras.md`: regras vigentes confirmadas + decisões fechadas para as
   lacunas (valores e fórmulas).
2. `planos/artefatos/base-conteudo.md`: catálogo de conteúdo inicial — tipos de propriedade
   (preço, aluguel, chances, custos em dias), construções especiais, objetivos por tier e
   nomes de regiões/ruas.
3. Conteúdo carregado de `resources/*.tres` (`GameConfig`, `PropertyTypeConfig`,
   `UnlockObjectiveConfig`), sem depender dos defaults do código.
4. Regras aprovadas implementadas em `scripts/` (config, data, economy, progression, time,
   persistence) com `SAVE_VERSION` tratado.
5. `MEMORIA.md`, `handoff.md` e `historico.md` atualizados, commits no padrão.

## Critérios de pronto
- [ ] Regras de compra, aluguel, virada mensal e desbloqueio documentadas sem lacunas em `base-regras.md`
- [ ] Conteúdo mínimo em `.tres`: os 2 tipos atuais (Casa, Terreno Vazio) e os 12 objetivos atuais, mais os novos acordados
- [ ] Partida nova → comprar → alugar → virar mês → desbloquear setor → salvar → carregar sem erros no Godot 4.8
- [ ] Save v1 antigo carrega, ou há migração/aviso documentado
- [ ] `MEMORIA.md` com as decisões novas; frente `ui` avisada sobre dados novos expostos à interface

## Passos
1. Ler `AGENTS.md`, `MEMORIA.md`, este plano e o código de `scripts/config`, `data`, `economy`,
   `time`, `progression`, `persistence` e `core`.
2. Revisar as regras vigentes e escrever `planos/artefatos/base-regras.md`, marcando o que já é
   decisão e o que é pergunta para o dono do jogo.
3. Fechar as decisões abertas com o dono do jogo (perguntar em lote; não travar o que já está claro).
4. Escrever `planos/artefatos/base-conteudo.md` com os números do conteúdo inicial.
5. Preencher os `.tres` e ajustar o código necessário, mantendo compatibilidade de save.
6. Rodar no Godot 4.8, validar o fluxo completo e commitar por assunto.
7. Atualizar memória/handoff, mover este plano para `planos/executados/` e avisar a frente `ui`.

## Decisões abertas (perguntar; não assumir)
- Venda já implementada por 90% do valor pago; prazo de contrato de venda ou outros mecanismos
  de revenda seguem em aberto.
- Taxa mensal implementada em 1% do valor de mercado por imóvel adquirido; confirmar percentual
  definitivo e se imóveis vagos devem ter taxa reduzida.
- Aluguel: prazo de contrato, reajuste, inadimplência ou manter só o modelo mensal probabilístico?
- Melhorias/reformas e novos tipos de propriedade (comércio, prédio, etc.)?
- Eventos e outros custos recorrentes (manutenção)?
- Condição de vitória/derrota ou jogo infinito?
- Tamanho do conteúdo inicial (quantos tipos, regiões e objetivos).

## Notas e decisões
- 2026-12-29 — Preço e aluguel base fixos por tipo (Casa: R$ 15.000 / R$ 2.600; Terreno Vazio:
  R$ 8.000 / R$ 1.200). Valor final = base × renda da chunk (Baixa Renda ×0,85, Classe Média
  ×1,00, Classe Alta ×1,35) × (1 + 20% por prédio especial adjacente), sem sorteio de faixa.
  Removidos `starting_affordable_ceiling` e o ajuste antigo de preço da chunk 0.
- 2026-12-29 — Venda de lote comprado (desocupado ou alugado) imediata, sem custo em dias nem
  taxa de corretagem, por **90% do valor efetivamente pago** (`purchase_price`), configurável em
  `property_sale_loss_pct`; inquilino sai e o lote volta ao mercado sem histórico de posse.
- 2026-12-29 — Taxa mensal por propriedade adquirida: 1% do valor de mercado atual
  (`monthly_property_tax_rate`), cobrada no fechamento do mês depois do aluguel. Se o saldo não
  cobrir a soma das taxas, vende automaticamente do imóvel mais barato em diante (mesmo valor de
  venda de 90% do pago) até cobrir as taxas restantes; resumo mensal mostra taxas e vendas
  forçadas.
- 2026-12-29 — Save v3 guarda `purchase_price`; saves v2/v1 carregam com fallback do valor de
  mercado para imóveis próprios sem `purchase_price`.
- 2026-12-29 — Construção: em `empty_lot` do jogador, escolher um dos 4 prefabs paga o valor de
  mercado do prefab no lote (mesma fórmula de fatores) e consome `construction_days_cost` dias
  (Casa Térrea 4, Casa de Tijolo 5, Sobrado 6, Casa Moderna 8); célula vira `HOUSE` com a
  variante do prefab e o imóvel vira o tipo escolhido. O custo soma ao `purchase_price`.
- 2026-12-29 — Demolição: casa possuída vira `empty_lot` (célula `EMPTY`) sem custo, dias ou
  reembolso; inquilino sai; `purchase_price` acumulado é mantido.
- 2026-12-29 — Correção: custo de construção = 80% do valor base do prefab
  (`construction_cost_pct = 0,80`), sem multiplicadores do lote (Térrea R$ 9.600, Tijolo
  R$ 12.800, Sobrado R$ 16.000, Moderna R$ 20.800).
- 2026-12-29 — Correção de UI: painel do lote sem o aviso de venda de 90%; botão de engrenagem
  no painel abre modal com `Vender lote`, `Demolir lote` e, em terreno vazio, a lista de modelos
  construíveis com imagem de prévia e informações.
- 2026-12-29 — Correção (substitui o custo de 80% do valor base seco): custo de construção = 80%
  do **valor de mercado do prefab no lote** (`round(round(base_price × renda da chunk × (1 +
  bônus dos prédios especiais)) × construction_cost_pct)`, `construction_cost_pct = 0,80`), via
  `PropertyManager.get_build_cost(prop, target_cfg, chunk, game_config)`; em Baixa Renda sem
  bônus: Térrea R$ 8.160, Tijolo R$ 10.880, Sobrado R$ 13.600, Moderna R$ 17.680.
- 2026-12-29 — Correção de UI: lista de modelos construíveis ordenada por custo crescente
  (`GameConfig.get_house_prefabs()` por `base_price` crescente); roda do mouse fora do modal ou
  do painel não fecha mais (só clique esquerdo fora, ✕, Esc ou vender fecham o modal).
- 2026-12-29 — Desbloqueio de setor não consome mais dias: `unlock_days_cost` e
  `default_unlock_days_cost` têm default 0 e `action_unlock_chunk`/`action_claim_objective` não
  chamam `time_manager.consume_days`; o desbloqueio continua pagando o bônus do objetivo.
- Pendente/em aberto: confirmar tempos de obra (4/5/6/8), definir custo/prazo de demolição e se
  a obra deve ter estado em andamento (hoje resolvida na ação).
- 2026-12-29 — Save v2; save v1 carrega com preço/aluguel recalculados pelos fatores (aviso no
  toast). Versões futuras são rejeitadas.
- 2026-12-29 — Painel do lote exibe os fatores de valorização e o preço/aluguel finais; botões
  de venda no painel do lote e no inventário.
- 2026-12-29 — Casas viram 4 prefabs ligados às variantes visuais 0..3 do tile
  (`house_terrea` R$ 12.000/R$ 2.100; `house_sobrado` R$ 20.000/R$ 3.500; `house_moderna`
  R$ 26.000/R$ 4.500; `house_tijolo` R$ 16.000/R$ 2.800). O id antigo `house` é resolvido
  pela variante da célula na carga do save.
- 2026-12-29 — Painel do lote: removidas as linhas "Preço base" e "Aluguel base"; a linha
  "Prédios especiais (N)" só aparece quando há prédios especiais adjacentes.
- Pendente neste plano: artefatos completos `base-regras.md` e `base-conteudo.md`, decisões
  abertas acima e carregar `property_types`/`unlock_objectives` a partir de `.tres`.

## Artefatos
- `planos/artefatos/base-regras.md` — a criar
- `planos/artefatos/base-conteudo.md` — a criar
