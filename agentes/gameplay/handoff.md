# Handoff — gameplay

## Função (longo prazo)
Implementar e manter as regras do jogo em Godot: compra e aluguel de propriedades,
inquilinos, economia, persistência de estado e dados de cada propriedade.
Não define layout visual nem fluxo de telas (isso é `ui`).

## Estado atual
- Situação: base jogável já existe (mapa procedural, economia, propriedades, aluguel mensal,
  objetivos, save/load) e está descrita em `MEMORIA.md` e `README.md`.
- Entregue em 2026-12-29: preço e aluguel base fixos por tipo com fatores externos (renda da
  chunk × prédios especiais adjacentes), venda de lotes comprados pelo valor de mercado atual,
  save v2 com migração de save v1 e painel do lote exibindo os fatores de valorização.
- Entregue em 2026-12-29: 4 prefabs de casa (`house_terrea`, `house_sobrado`, `house_moderna`,
  `house_tijolo`) ligados às variantes visuais 0..3, com preços/aluguéis próprios; painel do
  lote sem preço/aluguel base e com linha de prédios especiais só quando há adjacentes.
- Plano ativo: `planos/em-execucao/base-regras-e-conteudo.md`
- Últimos commits de referência: `feat(gameplay): usa preço fixo por tipo, fatores externos e venda de lotes`
  e `feat(ui): exibe fatores de valorização e venda no painel do lote`

## Próximo passo
1. Consolidar `planos/artefatos/base-regras.md` com as regras vigentes e as decisões já fechadas
   (preço/aluguel fixo, fatores externos, venda) e o que segue em aberto.
2. Escrever `planos/artefatos/base-conteudo.md`, fechar as decisões abertas em lote com o dono do
   jogo e migrar `property_types`/`unlock_objectives` para `.tres`.

## Coordenação
- Reporta a: orquestrador
- Colabora com: ui, qualidade
