# Handoff — orquestrador

## Função (longo prazo)
Coordenar planos, papéis e trocas de harness; manter `AGENTS.md`, `MEMORIA.md` e o
fluxo `planos/em-execucao/` → `planos/executados/` → `planos/artefatos/`.
Garante que todo handoff esteja atualizado e commitado antes de encerrar uma sessão.
Não implementa mecânicas de gameplay nem telas.

## Estado atual
- Situação: estrutura de memória ativa; projeto Godot 4.8 unificado na raiz do repositório
  (`project.godot`, `scenes/`, `scripts/`, `resources/`, `icon.svg`), com push em `origin/main`.
- Plano em execução (coordenação): nenhum próprio. Acompanha as frentes:
  - `planos/em-execucao/base-regras-e-conteudo.md` — papel `gameplay`
  - `planos/em-execucao/sistema-de-pets.md` — papel `gameplay` (aguardando início)
  - `planos/em-execucao/base-ui.md` — papel `ui`
- Último plano concluído: `planos/executados/0001-organizacao-inicial-e-unificacao.md`

## Próximo passo
1. Acompanhar os handoffs de `gameplay` e `ui`; quando um plano concluir, conferir se foi movido
   para `planos/executados/` com artefatos referenciados e memória atualizada.
2. Abrir novos planos em `planos/em-execucao/` a partir do `_MODELO.md` quando surgir frente nova.

## Coordenação
- Reporta a: projeto (dono do jogo)
- Colabora com: gameplay, ui, qualidade
