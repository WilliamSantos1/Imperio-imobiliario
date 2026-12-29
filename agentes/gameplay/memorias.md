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

## Decisões
- 2026-12-29: preço e aluguel base fixos por tipo (Casa 15000/2600; Terreno Vazio 8000/1200);
  únicos fatores externos por enquanto: renda da chunk e prédios especiais adjacentes.
- 2026-12-29: venda imediata pelo valor de mercado atual, sem custo em dias nem taxa;
  propriedade alugada pode ser vendida e o inquilino sai.
- 2026-12-29: `SAVE_VERSION = 2`; versões futuras são rejeitadas e v1 é migrado no carregamento.
- 2026-12-29: casas são 4 prefabs mapeados por `PropertyTypeConfig.house_variant` (0..3) à
  variante visual do tile (`TilesetBuilder`); `GameConfig.resolve_property_type_id` faz a
  resolução e a carga do save também re-resolve pela célula, migrando o id antigo `house`.

## Armadilhas conhecidas
- Não reintroduzir ajuste de preço na chunk 0 (`starting_affordable_ceiling` foi removido):
  a acessibilidade vem dos valores base fixos com o multiplicador de Baixa Renda.
- `PropertyData.from_dict` usa defaults para saves antigos, mas a fonte final dos valores após
  load é `refresh_property_values_from_map`.
