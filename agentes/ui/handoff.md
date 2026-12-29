# Handoff — ui

## Função (longo prazo)
Construir e manter a interface em Godot: telas, HUD, painéis de propriedades,
formulários de compra/aluguel e feedback visual ao jogador.
Não altera regras de negócio nem cálculos de economia (isso é `gameplay`).

## Estado atual
- Situação: UI atual existe em `scripts/ui/ui_manager.gd` + `hud_theme.gd` (HUD, painéis de
  célula/propriedade e setor bloqueado, inventário, objetivos, resumo mensal, toasts).
- Entregue em 2026-12-29 (junto com a frente `gameplay`): painel do lote exibe o prefab/tipo,
  a renda do setor, prédios especiais (somente se adjacentes), preço final e aluguel mensal;
  preço/aluguel base não aparecem mais no painel.
- Entregue em 2026-12-29: lote próprio mostra `Valor pago`, `Taxa mensal`, regra de venda (90%
  do pago) e botão `Vender por ...` com o valor de venda; inventário mostra taxa por imóvel e
  botão de venda com 90% do pago; resumo mensal mostra taxas pagas, imóveis taxados, saldo em
  caixa e lista de vendas automáticas quando o saldo não cobre as taxas.
- Entregue em 2026-12-29: painel do lote sem aviso de venda de 90% e sem ações inline; botão de
  engrenagem `⚙` no cabeçalho (lote próprio) abre o modal `OPÇÕES DO LOTE` com `Vender lote`,
  `Demolir lote` e, em terreno vazio, cards dos 4 prefabs com imagem de prévia, custo (80% do
  valor base), dias de obra, aluguel previsto e botão `Construir`/`Sem saldo`.
- Plano ativo: `planos/em-execucao/base-ui.md`
- Último commit de referência: `feat(ui): move ações do lote para modal de gerenciamento`

## Próximo passo
1. Ler o plano ativo, `scripts/ui/` e `scripts/core/game_manager.gd`.
2. Mapear telas/fluxos atuais em `planos/artefatos/base-ui.md` antes de alterar a UI.

## Coordenação
- Reporta a: orquestrador
- Colabora com: gameplay, qualidade
