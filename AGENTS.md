# AGENTS.md — Império Imobiliário

Entrada obrigatória para **qualquer agente ou harness** (OpenCode, Claude, Codex, IDEs, scripts).
Este arquivo é a única fonte de verdade sobre como o projeto é organizado. Não crie outros
arquivos de instruções paralelos: se precisar mudar uma regra, mude aqui e commite.

## O projeto

Jogo em **Godot** de **compra e aluguel de propriedades**. Fora isso, o contexto ainda é
construído em conjunto — registre fatos novos em `MEMORIA.md`, não aqui.

## Hierarquia

```
Império Imobiliário/
├── AGENTS.md              ← este arquivo: regras + mapa do projeto
├── MEMORIA.md             ← fatos estáveis e decisões do projeto (longo prazo)
├── agentes/               ← 1 pasta por agente/subagent com função declarada a longo prazo
│   ├── _MODELO/           ← copie esta pasta ao criar um novo agente
│   └── <papel>/
│       ├── handoff.md     ← função, estado atual, próximo passo (SEMPRE atualizado)
│       ├── historico.md   ← 1 linha por entrega / marco relevante
│       └── memorias.md    ← aprendizados e decisões específicas do papel
├── planos/
│   ├── em-execucao/       ← planos ativos (1 arquivo por plano)
│   ├── executados/        ← planos concluídos, movidos e preservados
│   └── artefatos/         ← saídas concretas: specs, diagramas, relatórios, capturas
└── (código Godot: project.godot, scenes/, scripts/, assets/, ...)
```

## Regras de operação (curto e direto)

1. **Antes de começar:** leia `AGENTS.md`, `MEMORIA.md`, o plano ativo em
   `planos/em-execucao/` e o `handoff.md` do seu papel.
2. **Um papel = uma pasta.** Só crie pasta em `agentes/` para funções declaradas a longo
   prazo. Agente pontual de uma única tarefa trabalha dentro do plano e não precisa de pasta.
   Para criar um papel novo, copie `agentes/_MODELO/` e declare a função no `handoff.md`.
3. **Ao terminar uma entrega:** atualize `handoff.md` (estado + próximo passo), acrescente
   1 linha em `historico.md` e, se houve decisão que vale para o futuro, registre em
   `memorias.md` (do papel) ou `MEMORIA.md` (do projeto inteiro).
4. **Ao concluir um plano:** mova o arquivo de `planos/em-execucao/` para
   `planos/executados/`, coloque entregáveis em `planos/artefatos/` e referencie-os no plano.
5. **Troca de harness:** antes de encerrar, deixe `git status` limpo com handoff e plano
   commitados. O próximo agente, mesmo em outra ferramenta, retoma lendo os mesmos arquivos.
6. **Não reinvente contexto:** se algo não estiver escrito, pergunte ou registre como
   "a definir" em `MEMORIA.md` em vez de assumir como decidido.

## Git (obrigatório)

Há repositório local na raiz, com `origin` apontando para
`https://github.com/WilliamSantos1/Imperio-imobiliario`.

- Commite com frequência, em unidades lógicas e pequenas: uma mudança coerente por commit.
  Nunca commite "WIP", "ajustes" ou mudanças misturadas de assuntos diferentes.
- Formato das mensagens (em português, imperativo, sem ponto final):

  ```
  <tipo>(<escopo>): <o que foi feito>

  [opcional] por quê / decisão tomada
  [opcional] Refs: planos/em-execucao/<plano>.md
  ```

  Tipos: `feat` (funcionalidade), `fix` (correção), `docs` (documentação/memória),
  `refactor`, `test`, `perf`, `build`, `chore` (config/rotina).
  Escopos sugeridos: `gameplay`, `ui`, `godot`, `planos`, `agentes`, `docs`, `infra`.

  Exemplos:
  - `docs(agentes): cria estrutura de handoff e memória`
  - `feat(gameplay): implementa cálculo de aluguel mensal`
  - `fix(ui): corrige sobreposição do painel de propriedades`
- **Antes de `git push`:** rode `git status` e `git diff --stat`, confira que `.godot/`
  e arquivos de exportação não entraram, e faça push apenas de trabalho concluído/estável
  (`git push origin main`). Nunca use `git push --force`.
- Conflito ou decisão de arquitetura: registre em `MEMORIA.md` antes de seguir.
