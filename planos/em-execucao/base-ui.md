# Plano — Base do projeto: UI

- Estado: em execução
- Responsável: `ui` (chat de interface no Godot)
- Frente irmã: `base-regras-e-conteudo.md` (responsável: `gameplay`)
- Criado em: 2026-12-29
- Concluído em: —

## Objetivo
Consolidar e evoluir a interface do jogo sobre as regras existentes: HUD, painéis de
célula/propriedade, objetivos, inventário, resumo mensal, feedback e menus, com padrão visual
consistente e sem recriar regras de negócio no código de UI.

## Ponto de partida
- `scripts/ui/ui_manager.gd` (~39 KB, concentra quase tudo) + `scripts/ui/hud_theme.gd`,
  montados em código dentro de uma `CanvasLayer`.
- Já existem: HUD, painel de célula/propriedade (comprar, procurar inquilino), painel de setor
  bloqueado, inventário, objetivos, resumo mensal e toasts.
- A UI lê o estado via `GameManager` e reage a sinais; ações passam por `GameManager.action_*`.
- A frente `gameplay` pode adicionar dados/telas em `planos/artefatos/base-regras.md` e
  `base-conteudo.md`.

## Entregáveis
1. `planos/artefatos/base-ui.md`: inventário das telas/painéis atuais, fluxos e lacunas de UX.
2. UI base organizada em componentes/telas quando necessário, mantendo o visual e os fluxos atuais.
3. Cobertura de UI para as regras/conteúdo acordados com a frente `gameplay` (novos tipos,
   custos, estados vazios, confirmações, erros).
4. Menu inicial e/ou pausa com Nova partida, Continuar (se houver save), Salvar e créditos —
   se aprovado pelo dono do jogo.
5. Memória de UI atualizada; commits no padrão.

## Critérios de pronto
- [ ] `base-ui.md` com telas e fluxos atuais documentados
- [ ] Botões e painéis existentes funcionam no Godot 4.8 sem erros no console
- [ ] Comprar, alugar, passar mês, desbloquear, salvar e carregar com feedback claro (sucesso/erro)
- [ ] UI não recalcula regras: só exibe estado e chama `GameManager.action_*`
- [ ] Sem regressão visual grosseira em 1280x720 e ao redimensionar
- [ ] `MEMORIA.md` e `handoff.md` atualizados

## Passos
1. Ler `AGENTS.md`, `MEMORIA.md`, este plano, `scripts/ui/` e `scripts/core/game_manager.gd`.
2. Rodar o jogo e mapear telas/fluxos atuais em `planos/artefatos/base-ui.md`.
3. Alinhar com a frente `gameplay` o que muda de dados/telas; não editar regras em
   `economy`, `time`, `progression` (solicitar pela frente de lógica).
4. Implementar as melhorias em commits pequenos (`feat(ui): ...`, `refactor(ui): ...`).
5. Validar visualmente, atualizar memória/handoff e mover este plano ao concluir.

## Decisões abertas (perguntar; não assumir)
- Identidade visual (paleta, fontes, ícones) — hoje `HudTheme` define o básico.
- Menu inicial/pausa ou abrir direto na partida (comportamento atual)?
- Resolução mínima alvo e suporte a gamepad?
- Textos apenas em português?

## Notas e decisões
- 2026-12-29 — Menu de objetivos: clicar no card de um setor foca a câmera no centro do setor
  (`GameManager.action_focus_chunk`; cards com `mouse_filter = STOP` e labels/botões internos
  sem interceptar o clique do card); o menu fecha com clique esquerdo fora dele (exceto no botão
  `Objetivos`) e ao clicar em `Desbloquear Setor`; botão de desbloqueio não exibe mais custo em
  dias.

## Artefatos
- `planos/artefatos/base-ui.md` — a criar
