# Memórias — orquestrador

Aprendizados e decisões de coordenação que precisam sobreviver entre sessões.
Decisões do projeto inteiro vão em `MEMORIA.md`.

## Padrões e convenções
- Antes de trocar de harness: `git status` limpo, handoffs e plano ativo commitados.
- Raiz do repositório = raiz do projeto Godot. Documentação e código vão no mesmo commit.
- Frentes por chat: `gameplay` (regras/conteúdo), `ui` (interface), `orquestrador` (organização).
  O orquestrador não implementa lógica nem UI.

## Decisões
- A pasta `Desktop\William\Jogo dos Pets` deixou de existir; o projeto único está em
  `C:\Users\willi\OneDrive\Documentos\Projeto Padrão`.
- Godot 4.8 instalado em `C:\Users\willi\OneDrive\Desktop\William\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe`.

## Armadilhas conhecidas
- Shells de agente podem rodar com `GIT_TERMINAL_PROMPT=0`; se o push pedir login, rode com
  `GIT_TERMINAL_PROMPT=1` e conclua a janela "Connect to GitHub" (credenciais já salvas no Windows).
- Nunca commitar `.godot/` (cache gerado, já no `.gitignore`). `*.import` e `*.uid` do Godot são versionados.
