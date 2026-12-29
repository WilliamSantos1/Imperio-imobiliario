# MEMORIA.md — Memória do Projeto

Fatos estáveis e decisões que valem para todo agente, em qualquer harness.
Atualize com cuidado: o que está aqui é tratado como verdade acordada.
Histórico detalhado fica em `agentes/<papel>/historico.md`; planos ficam em `planos/`.

## Contexto estável

- **Engine:** Godot.
- **Gênero / tema:** jogo de compra e aluguel de propriedades (Império Imobiliário).
- **Idioma da documentação e dos commits:** português.
- **Fonte de regras:** `AGENTS.md`.

## Decisões tomadas

| Data | Decisão | Motivo / contexto |
| --- | --- | --- |
| 2026-12-29 | Estrutura de memória por papel (`handoff.md`, `historico.md`, `memorias.md`) e planos separados em `em-execucao/`, `executados/` e `artefatos/` | Permitir retomada por múltiplos harnesses sem perder contexto, com burocracia mínima |

## A definir (não assumir como decidido)

- Versão exata do Godot e convenções de cena/script.
- Escopo e regras de gameplay (moeda, propriedades, inquilinos, economia, save).
- Papéis de longo prazo efetivamente ativos além dos modelos iniciais em `agentes/`.
