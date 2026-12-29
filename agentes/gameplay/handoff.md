# Handoff — gameplay

## Função (longo prazo)
Implementar e manter as regras do jogo em Godot: compra e aluguel de propriedades,
inquilinos, economia, persistência de estado e dados de cada propriedade.
Não define layout visual nem fluxo de telas (isso é `ui`).

## Estado atual
- Situação: base jogável já existe (mapa procedural, economia, propriedades, aluguel mensal,
  objetivos, save/load) e está descrita em `MEMORIA.md` e `README.md`.
- Entregue em 2026-12-29: preço e aluguel base fixos por tipo com fatores externos (renda da
  chunk × prédios especiais adjacentes), venda de lotes comprados, save com migração e painel do
  lote exibindo os fatores de valorização.
- Entregue em 2026-12-29: 4 prefabs de casa (`house_terrea`, `house_sobrado`, `house_moderna`,
  `house_tijolo`) ligados às variantes visuais 0..3, com preços/aluguéis próprios; painel do
  lote sem preço/aluguel base e com linha de prédios especiais só quando há adjacentes.
- Entregue em 2026-12-29: venda por 90% do valor efetivamente pago (`purchase_price`), taxa
  mensal de 1% do valor de mercado por imóvel adquirido e venda automática das propriedades mais
  baratas quando o saldo não cobre as taxas; save v3 (`purchase_price`) com migração de v1/v2.
- Plano ativo: `planos/em-execucao/base-regras-e-conteudo.md`
- Últimos commits de referência: `feat(gameplay): cobra taxa mensal e vende imóvel com perda de 10%`
  e `feat(ui): mostra taxa mensal, venda com perda e vendas forçadas`

## Próximo passo
1. Consolidar `planos/artefatos/base-regras.md` com as regras vigentes e as decisões já fechadas
   (preço/aluguel fixo, fatores externos, venda) e o que segue em aberto.
2. Escrever `planos/artefatos/base-conteudo.md`, fechar as decisões abertas em lote com o dono do
   jogo e migrar `property_types`/`unlock_objectives` para `.tres`.

## Coordenação
- Reporta a: orquestrador
- Colabora com: ui, qualidade
