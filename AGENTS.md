# AGENTS.md — Império Imobiliário

Entrada obrigatória para **qualquer agente ou harness** (OpenCode, Claude, Codex, IDEs, scripts).
Este arquivo é a única fonte de verdade sobre como o projeto é organizado. Não crie outros
arquivos de instruções paralelos: se precisar mudar uma regra, mude aqui e commite.

## O projeto

Jogo em **Godot 4.8** (GDScript, GL Compatibility) de **compra e aluguel de propriedades**:
simulador 2D top-down de gerenciamento imobiliário. A base jogável já existe na raiz do
repositório — detalhes de regras, conteúdo e estrutura de código ficam em `MEMORIA.md`.

Frentes em andamento (ver `planos/em-execucao/`):
- **Lógica/regras e conteúdo:** papel `gameplay` (outro chat dedicado).
- **Interface:** papel `ui` (outro chat dedicado).
- **Organização, memória e Git:** papel `orquestrador` (este fluxo).

## Hierarquia

```
Império Imobiliário/        ← raiz do repositório = raiz do projeto Godot
├── AGENTS.md              ← este arquivo: regras + mapa do projeto
├── MEMORIA.md             ← fatos estáveis e decisões do projeto (longo prazo)
├── README.md              ← visão geral do jogo e arquitetura do código
├── project.godot          ← projeto Godot (importe esta pasta no Godot 4.8)
├── scenes/                ← cenas (main.tscn)
├── scripts/               ← GDScript (core, map, economy, progression, time, ui, ...)
├── resources/             ← configurações .tres (GameConfig, MapConfig, ...)
├── sprites/               ← imagens (placeholder de pet em sprites/pets/teste.png)
├── agentes/               ← 1 pasta por agente/subagent com função declarada a longo prazo
│   ├── _MODELO/           ← copie esta pasta ao criar um novo agente
│   └── <papel>/
│       ├── handoff.md     ← função, estado atual, próximo passo (SEMPRE atualizado)
│       ├── historico.md   ← 1 linha por entrega / marco relevante
│       └── memorias.md    ← aprendizados e decisões específicas do papel
└── planos/
    ├── em-execucao/       ← planos ativos (1 arquivo por plano)
    ├── executados/        ← planos concluídos, movidos e preservados
    └── artefatos/         ← saídas concretas: specs, diagramas, relatórios, capturas
```

Código e documentação vivem no mesmo repositório e no mesmo commit: quem altera regra de
jogo atualiza memória/artefatos na mesma entrega. A pasta `.godot/` é cache gerado e ignorado
pelo Git — nunca commite nada dela.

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
