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
- Entregue em 2026-12-29: construção de prefabs de casa em terreno vazio possuído (paga 80% do
  valor de mercado do prefab no lote — `base_price × renda da chunk × (1 + bônus dos prédios
  especiais)` × `construction_cost_pct = 0,80`, via
  `PropertyManager.get_build_cost(prop, target_cfg, chunk, game_config)` — e consome
  `construction_days_cost` dias; célula e imóvel mudam para o prefab, custo soma ao
  `purchase_price`) e demolição de casa possuída (vira terreno vazio sem custo/dias/reembolso,
  mantém `purchase_price`). `GameConfig.get_house_prefabs()` ordena os prefabs por custo
  crescente (`base_price`).
- Entregue em 2026-12-29: desbloqueio de setor não consome mais dias (`unlock_days_cost` e
  `default_unlock_days_cost` default 0; `action_unlock_chunk`/`action_claim_objective` não
  chamam `consume_days`); `GameManager.action_focus_chunk` foca a câmera no setor.
- Entregue em 2026-12-30: **sistema de pets** (plano `sistema-de-pets.md` concluído, sem combate):
  dados (`PetData`/`PetInstance`/`PetSkillData`), fórmula centralizada de atributos
  (`PetStatCalculator` + `resources/pets/pet_balance.tres`), catálogo `.tres`
  (`PetCatalog`), `PetManager` integrado ao inventário (categoria `"pet"`), `PetVisual` com 4
  camadas e 3 shaders (paleta por luminância, textura, aura), Debug Mode no atalho **F9** que
  edita cópia isolada e exporta `.tres`, save **v4** com seção `pets` (v1–v3 seguem válidos) e
  guia em `planos/artefatos/pets-guia.md`.
- Entregue em 2027-01-01: **editor visual de pets** (plano `editor-visual-de-pets.md`
  concluído) — o Debug Mode (F9) virou editor completo: uma ou várias imagens em camadas
  (`PetData.images`) com **cor própria por imagem**, **imagem base da aura**, **cor do pet**
  sobrepõe a do elemento sem apagar a referência, **edição de cada elemento** isoladamente
  (cópia própria + "restaurar do catálogo"), **elementos disponíveis por pet**
  (`available_element_ids`, filtra seletor e comparação), **abrir `.tres` existente**
  (`species/`/`saved/`) em cópia isolada e **salvar `.tres` autocontido** (`PetCatalog.
  save_pet_autocontained` embute PNGs, elementos, texturas, aura e skills).
  `PetElementData` passou a herdar de `PetPaletteData`; novos `PetImageData` e `PetPaletteData`;
  `PetVisual` gerencia N camadas com `tint` no shader de paleta.
- Planos ativos:
  - `planos/executados/sistema-de-pets.md` (concluído em 2026-12-30)
  - `planos/executados/editor-visual-de-pets.md` (concluído em 2027-01-01)
  - `planos/em-execucao/base-regras-e-conteudo.md`
- Últimos commits de referência: `feat(pets): ...` (sistema de pets e editor visual) e
  `docs(pets): ...` (guia, memória e planos)
- Validação: `test_pets.gd`, `test_pet_editor.gd` (101 checks) + regressão
  (`test_build_demolish`, `test_gameplay_changes`, `test_sale_tax`, `test_objectives_ui`,
  `test_special_ui`) e smoke headless — todos sem falhas.

## Próximo passo
1. Consolidar `planos/artefatos/base-regras.md` com as regras vigentes e as decisões já fechadas
   (preço/aluguel fixo, fatores externos, venda) e o que segue em aberto.
2. Escrever `planos/artefatos/base-conteudo.md`, fechar as decisões abertas em lote com o dono do
   jogo e migrar `property_types`/`unlock_objectives` para `.tres`.
3. Pets: próximas frentes são as telas de pets para o jogador (abrir frente com `ui`), como o
   jogador obtém pets/evolui, o sistema de combate com as skills e os PNGs definitivos no lugar
   de `sprites/pets/teste.png` — todos fora do escopo atual. Ajuste fino dos valores em
   `resources/pets/pet_balance.tres` quando houver teste real.

## Coordenação
- Reporta a: orquestrador
- Colabora com: ui, qualidade
