# Histórico — ui

Uma linha por entrega ou marco relevante, em ordem cronológica. Não reescreva linhas antigas.

| Data | Commit | O que foi feito | Plano |
| --- | --- | --- | --- |
| 2026-12-29 | inicial | Papel declarado na estrutura inicial | — |
| 2026-12-29 | feat(ui): exibe fatores de valorização e venda no painel do lote | Composição do valor no painel do lote e ações de venda no lote/inventário (entrega conjunta com gameplay) | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(ui): enxuga painel do lote | Remove preço/aluguel base e oculta linha de prédios especiais quando não há adjacentes; cabeçalho mostra o prefab de casa | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(ui): mostra taxa mensal, venda com perda e vendas forçadas | Painel do lote e inventário exibem taxa mensal e valor de venda (90% do pago); resumo mensal mostra taxas pagas, saldo e vendas automáticas | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(ui): adiciona construção no lote e botão de demolição | Terreno vazio possuído lista prefabs com custo/dias/aluguel e botão Construir; casa possuída ganha botão Demolir construção | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(ui): move ações do lote para modal de gerenciamento | Remove aviso de venda de 90% e ações inline do painel; botão de engrenagem abre modal com Vender lote, Demolir lote e, em terreno vazio, modelos construíveis com imagem de prévia e informações | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | fix(ui): corrige fechamento do modal no scroll e ordena modelos por custo | Modal e painel só fecham com clique esquerdo fora (roda do mouse não fecha); cards de construção em ordem crescente de custo com custo = 80% do valor de mercado no lote | `planos/em-execucao/base-ui.md` |
| 2026-12-29 | feat(gameplay): desbloqueia setor sem dias e foca câmera no setor | Cards do menu de objetivos focam a câmera no setor; menu fecha ao clicar fora (exceto no botão Objetivos) ou em Desbloquear Setor; botões de desbloqueio sem custo em dias | `planos/em-execucao/base-ui.md` |
