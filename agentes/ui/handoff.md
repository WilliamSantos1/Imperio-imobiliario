# Handoff — ui

## Função (longo prazo)
Construir e manter a interface em Godot: telas, HUD, painéis de propriedades,
formulários de compra/aluguel e feedback visual ao jogador.
Não altera regras de negócio nem cálculos de economia (isso é `gameplay`).

## Estado atual
- Situação: UI atual existe em `scripts/ui/ui_manager.gd` + `hud_theme.gd` (HUD, painéis de
  célula/propriedade e setor bloqueado, inventário, objetivos, resumo mensal, toasts).
- Entregue em 2026-12-29 (junto com a frente `gameplay`): painel do lote exibe o prefab/tipo,
  a renda do setor, prédios especiais (somente se adjacentes), preço final e aluguel mensal,
  além dos botões "Vender por ..." no painel do lote e no inventário; preço/aluguel base não
  aparecem mais no painel.
- Plano ativo: `planos/em-execucao/base-ui.md`
- Último commit de referência: `feat(ui): exibe fatores de valorização e venda no painel do lote`

## Próximo passo
1. Ler o plano ativo, `scripts/ui/` e `scripts/core/game_manager.gd`.
2. Mapear telas/fluxos atuais em `planos/artefatos/base-ui.md` antes de alterar a UI.

## Coordenação
- Reporta a: orquestrador
- Colabora com: gameplay, qualidade
