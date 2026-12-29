# Histórico — gameplay

Uma linha por entrega ou marco relevante, em ordem cronológica. Não reescreva linhas antigas.

| Data | Commit | O que foi feito | Plano |
| --- | --- | --- | --- |
| 2026-12-29 | inicial | Papel declarado na estrutura inicial | — |
| 2026-12-29 | feat(gameplay): usa preço fixo por tipo, fatores externos e venda de lotes | Preço/aluguel base fixos por tipo; fatores externos (renda da chunk e prédios especiais); venda pelo valor de mercado; save v2 com migração v1 | `planos/em-execucao/base-regras-e-conteudo.md` |
| 2026-12-29 | feat(ui): exibe fatores de valorização e venda no painel do lote | Painel do lote mostra base, renda, prédios especiais e valores finais; botões de venda no lote e no inventário | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(gameplay): cria prefabs de casa com preços próprios | 4 modelos de casa (variantes visuais 0..3) com tipos, nomes, preços e aluguéis distintos; carga de save resolve o prefab pela variante da célula | `planos/em-execucao/base-regras-e-conteudo.md` |
| 2026-12-29 | feat(ui): enxuga painel do lote | Remove preço/aluguel base; linha de prédios especiais só aparece quando há prédios adjacentes | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(gameplay): cobra taxa mensal e vende imóvel com perda de 10% | Venda = 90% do valor pago (`purchase_price`); taxa mensal de 1% do valor de mercado por imóvel; venda automática dos mais baratos se o saldo não cobrir as taxas; save v3 | `planos/em-execucao/base-regras-e-conteudo.md` |
| 2026-12-29 | feat(ui): mostra taxa mensal, venda com perda e vendas forçadas | Painel do lote e inventário exibem taxa e valor de venda (90% do pago); resumo mensal mostra taxas pagas, saldo e vendas forçadas | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(gameplay): permite construir prefabs em terreno vazio e demolir casas | Construção paga o valor de mercado do prefab no lote e consome dias de obra próprios do prefab; demolição converte casa possuída em terreno vazio sem reembolso; célula e imóvel atualizados e salvos | `planos/em-execucao/base-regras-e-conteudo.md` |
| 2026-12-29 | feat(ui): adiciona construção no lote e botão de demolição | Painel de terreno vazio possuído lista os 4 prefabs com custo, dias e aluguel e botão Construir; painel de casa possuída ganha botão Demolir construção | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | fix(gameplay): define custo de construção como 80% do valor base do prefab | `construction_cost_pct = 0,80` sobre `base_price` sem fatores do lote; `get_build_cost(target_cfg, game_config)` | `planos/em-execucao/base-regras-e-conteudo.md` |
| 2026-12-29 | fix(gameplay): calcula custo de construção pelo valor de mercado | Custo = 80% do valor de mercado do prefab no lote (renda da chunk × prédios especiais) via `get_build_cost(prop, target_cfg, chunk, game_config)`; `get_house_prefabs()` ordena por custo crescente | `planos/em-execucao/base-regras-e-conteudo.md` |
| 2026-12-29 | feat(gameplay): desbloqueia setor sem dias e foca câmera no setor | Desbloqueio não consome dias (`unlock_days_cost` default 0); `action_focus_chunk` foca a câmera no centro do setor; menu de objetivos fecha ao clicar fora ou em Desbloquear Setor | `planos/em-execucao/base-regras-e-conteudo.md` |
