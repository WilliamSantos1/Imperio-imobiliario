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
- Venda de propriedades e/ou revenda com lucro?
- Aluguel: prazo de contrato, reajuste, inadimplência ou manter só o modelo mensal probabilístico?
- Melhorias/reformas e novos tipos de propriedade (comércio, prédio, etc.)?
- Eventos e custos recorrentes (impostos, manutenção)?
- Condição de vitória/derrota ou jogo infinito?
- Tamanho do conteúdo inicial (quantos tipos, regiões e objetivos).

## Artefatos
- `planos/artefatos/base-regras.md` — a criar
- `planos/artefatos/base-conteudo.md` — a criar
