# Plano — Sistema de Pets

- Estado: concluído
- Responsável: `gameplay` (chat de lógica no Godot)
- Criado em: 2026-12-29
- Concluído em: 2026-12-30
- Origem: especificação do dono do jogo recebida em 2026-12-29

## Objetivo
Implementar a base do **sistema de pets**: criaturas colecionáveis (semelhantes a Pokémon) que
futuramente poderão participar de batalhas em combate por turnos. Nesta etapa o foco é
exclusivamente a estrutura dos pets (dados, atributos, raridade, potencial, skills), a
personalização visual (elemento por shader, textura, aura) e as ferramentas de depuração.
**Combate e funcionamento de habilidades ficam fora desta etapa.**

Antes de começar: analisar a estrutura atual do projeto, identificar os sistemas existentes de
inventário, gerenciamento de dados e interface, reutilizar os padrões/convenções existentes,
evitar sistemas duplicados e não modificar funcionalidades não relacionadas.

## Estrutura e atributos dos pets

| Atributo | Descrição |
| --- | --- |
| `name` | Nome do pet. |
| `level` | Nível atual do pet. |
| `hp` | Pontos de vida. |
| `damage` | Dano base. |
| `attack_speed` | Velocidade de ataque. |
| `element` | Elemento do pet. |
| `potential` | Potencial, de 0 a 5 estrelas. |
| `rarity` | Raridade do pet. |
| `skills` | Habilidades do pet. |

### Raridade
- Quatro categorias iniciais: **Normal**, **Raro**, **Épico**, **Lendário**.
- Armazenar como `enum`, permitindo novas categorias no futuro.
- Raridade é **independente** do potencial (ex.: pet Lendário com 2 ou 5 estrelas).

### Potencial
- Qualidade natural do pet, representada por **0 a 5 estrelas**.
- Influencia os atributos finais, aumentando os valores base:
  - 0 estrelas: atributos base; 1: pequeno incremento; 2: moderado; 3: intermediário;
    4: elevado; 5: incremento máximo.
- Incrementos **centralizados em configuração** (multiplicadores/bônus por estrela), sem valores
  espalhados pelo código.
- Fórmula de cálculo independente da representação visual do pet.

### Atributos base e atributos finais
- Cada espécie/modelo de pet possui **atributos base**.
- Atributos finais consideram: **base + potencial + level**.
- Estrutura preparada para futuros modificadores (equipamentos, buffs, habilidades).
- **Nunca multiplicar os atributos repetidamente** ao atualizar o pet: o cálculo parte sempre
  dos valores base.

### Skills
- Cada pet tem uma coleção de habilidades (`skills`), que pode permanecer **vazia** por enquanto.
- Estrutura preparada para habilidades com: nome, descrição, tipo, dano, elemento e efeitos
  especiais.
- **Não implementar** o funcionamento das habilidades nem combate nesta etapa.

## Elementos e coloração dos sprites

### Cadastro de elementos
- Estrutura centralizada para cadastrar elementos e suas configurações visuais.
- Cada elemento possui: identificador, nome, paleta de cores e configurações visuais
  necessárias para o shader.
- Adicionar novos elementos **sem alterar o código de renderização**.
- Exemplos iniciais (não é lista obrigatória): Fogo (vermelho/laranja/amarelo), Água
  (azul/ciano), Natureza (verde), Elétrico (amarelo/dourado).

### Recoloração por shader
- Usar imagens **PNG** como base visual e permitir que a **mesma imagem** assuma paletas
  diferentes conforme o elemento.
- Solução em **shaders do Godot 4**, preferencialmente `ShaderMaterial` aplicado a `Sprite2D`.
- Avaliar as abordagens: paleta indexada, máscaras de cores, recoloração por luminância ou
  texturas de substituição de paleta; escolher a que **preserve detalhes, sombras e iluminação**.
- Não gerar um PNG novo por elemento.
- Documentar o padrão visual que os PNGs devem seguir para novos pets.

## Texturas
- Resultado visual combina: **sprite original + paleta do elemento + textura**.
- Exemplos: escamas, pelagem, cristal, rochas, metal, padrões orgânicos, marcas e manchas.
- Aplicação por shader, respeitando transparência original, silhueta, áreas visíveis e as cores
  definidas pelo elemento.
- A textura é uma **camada adicional**: não substitui a paleta do elemento e combina com
  qualquer elemento.
- Operações: aplicar, remover, alterar textura, controlar **intensidade** e **escala**.
- Texturas são recursos independentes — novos arquivos entram sem mudar a lógica principal.

## Aura
- Efeito visual independente da coloração e da textura, ao redor do sprite.
- Exemplos: aura de fogo, elétrica, mágica, sombria, luminosa.
- Operações: ativar/desativar, alterar cor, intensidade, tamanho e estilo.
- Renderizada ao redor do sprite respeitando sua silhueta (ex.: shaders com expansão da máscara
  alfa, brilho e técnicas apropriadas).
- Camada independente, combinável com qualquer elemento e textura.
- Animações complexas não são necessárias agora, mas a arquitetura deve permitir adicioná-las.

## Arquitetura visual
- Camadas separadas e independentes, na ordem:
  1. Sprite original.
  2. Recoloração pelo elemento.
  3. Textura.
  4. Aura.
- Alterar o elemento não remove textura nem aura; alterar a textura não muda atributos nem
  elemento.
- Criar um **componente reutilizável de visualização de pets** para exibir o mesmo pet em
  diferentes partes do jogo.
- Não duplicar lógica de shader em cenas diferentes.

## Debug Mode de Pets
Ferramenta de depuração acessível durante a execução do jogo, preferencialmente por opção de
desenvolvedor ou atalho de teclado (definir o atalho e registrá-lo no guia).
- **Visualização:** preview ampliado do pet selecionado, atualizado imediatamente a cada mudança.
- **Edição de atributos:** nome, level, HP base, dano base, velocidade de ataque, potencial,
  raridade e elemento; exibir os **atributos finais calculados** após as mudanças.
- **Teste de elementos:** visualizar o mesmo pet com os elementos cadastrados, alternando sem
  recriar o pet, com paleta atualizada na hora; idealmente comparação lado a lado.
- **Teste de texturas:** selecionar textura disponível, remover, alterar intensidade e escala,
  com resultado imediato; testar combinações de elementos e texturas.
- **Teste de aura:** ativar/desativar, selecionar estilo, alterar cor, intensidade e tamanho, em
  tempo real.
- **Salvar/exportar:** salvar a configuração do pet como Resource reutilizável do projeto,
  preferencialmente `.tres`, preservando identificação do pet, atributos base, potencial,
  raridade, elemento, textura e configuração de aura.
- **Isolamento de dados:** alterações no Debug Mode não podem modificar acidentalmente outros
  pets que usem a mesma configuração base (duplicar antes de editar).

## Integração com o jogo
- Preparar integração com o **inventário existente** (reutilizar, não duplicar).
- O jogador poderá possuir vários pets; cada um tem **identificação única**, e instâncias da
  mesma espécie podem diferir em level, potencial, atributos e personalização.
- Estrutura para: adicionar, remover, consultar pets, selecionar um pet, consultar seus
  atributos e apresentar sua representação visual.
- Nesta etapa apenas a estrutura de integração — **sem combate**.
- Fronteira de papéis: o Debug Mode é ferramenta de desenvolvedor e fica com `gameplay`; telas
  de pets para o jogador (coleção/inventário) não fazem parte desta etapa — se surgirem, abrir
  frente com `ui`.

## Organização sugerida (adaptar à estrutura existente, sem duplicar)
```text
pets/
├── data/        pet_data.gd, pet_instance.gd, pet_element.gd, pet_texture.gd, pet_aura.gd
├── resources/   elements/, textures/, auras/, species/
├── rendering/   pet_visual.tscn, pet_visual.gd, shaders/pet_palette|pet_texture|pet_aura.gdshader
├── managers/    pet_manager.gd, pet_stat_calculator.gd
└── debug/       pet_debug.tscn, pet_debug.gd
```
No projeto atual, o equivalente natural é `scripts/pets/...` + `resources/pets/...` (ou
equivalente acordado), seguindo os padrões de `scripts/config`, `scripts/data` e `resources/`.

## Requisitos de qualidade
- Recursos nativos do Godot 4; GDScript tipado; Resources para dados reutilizáveis.
- Sem valores fixos espalhados; lógica de atributos independente da lógica visual; shaders
  reutilizáveis; sem duplicação de código.
- Pets adicionáveis sem alteração estrutural; novos elementos, texturas e auras cadastráveis
  facilmente.
- Documentar como adicionar novos sprites, elementos, texturas e auras.
- **Não implementar combate nesta etapa.**

## Placeholder sprite
- Usar `res://sprites/pets/teste.png` (`sprites/pets/teste.png` no repositório) como placeholder
  inicial até existirem sprites definitivos: PNG 846×832, RGBA com fundo transparente, fornecido
  pelo dono do jogo.
- O componente visual deve aceitar qualquer `Texture2D`; o placeholder serve para validar
  recoloração, texturas, aura e o Debug Mode.
- O padrão visual dos PNGs definitivos (transparência, silhueta, faixas de luminância/canais de
  máscara conforme a técnica escolhida) deve ser documentado no guia.

## Critérios de conclusão
- [x] É possível criar e instanciar um pet com todos os atributos definidos
- [x] O potencial influencia corretamente os atributos finais (cálculo sempre a partir da base)
- [x] Raridade e potencial funcionam de forma independente
- [x] É possível alterar o elemento e visualizar a mudança de paleta (mesmo PNG, sem gerar outro)
- [x] É possível aplicar diferentes texturas sobre o sprite (aplicar, remover, trocar, intensidade, escala)
- [x] É possível combinar elemento e textura simultaneamente, sem a textura substituir a paleta
- [x] É possível ativar e personalizar uma aura (ativar/desativar, estilo, cor, intensidade, tamanho)
- [x] O Debug Mode permite editar atributos e ver as alterações em tempo real, incluindo atributos finais
- [x] O Debug Mode permite testar diferentes elementos e texturas (e aura) no mesmo pet
- [x] É possível salvar e reutilizar configurações de pets em Resources (`.tres`) sem contaminar outras instâncias
- [x] Estrutura preparada para integração com o inventário e futuro combate (sem implementar combate)
- [x] Guia em `planos/artefatos/pets-guia.md` (como usar o Debug Mode e adicionar pets, elementos, texturas e auras) e resumo de arquivos criados/modificados

## Passos
1. Ler `AGENTS.md`, `MEMORIA.md`, este plano, `scripts/data`, `scripts/economy/inventory_manager.gd`,
   `scripts/core/game_manager.gd`, `scripts/ui` e `scenes/main.tscn`.
2. Definir a estrutura de dados (Resources para espécie/configuração e instância com id único),
   a fórmula centralizada de atributos (base × potencial + level) e o catálogo de elementos.
3. Implementar o cálculo de atributos e testes manuais de potencial/level/raridade independentes.
4. Implementar o componente visual reutilizável e os shaders (recoloração, textura, aura),
   validando com `sprites/pets/teste.png`.
5. Implementar o Debug Mode (edição ao vivo, teste de elementos/texturas/aura, salvar `.tres`).
6. Preparar a integração com o inventário (adicionar/remover/consultar/selecionar) sem combate.
7. Documentar em `planos/artefatos/pets-guia.md`; atualizar `MEMORIA.md`, `handoff.md`,
   `historico.md`; commitar por assunto (`feat(pets): ...`, `docs(pets): ...`).
8. Mover este plano para `planos/executados/` ao concluir.

## Decisões abertas (definir na implementação e registrar)
- [x] Valores dos incrementos de potencial (0–5 estrelas) e por level; fórmula final centralizada.
  → Multiplicadores **1,00 / 1,05 / 1,12 / 1,20 / 1,32 / 1,50** e crescimento de **5% do base por
  nível** (`level_growth_per_level = 0,05`, nível máx. 100), tudo em
  `resources/pets/pet_balance.tres`; modificadores flat/percentuais aplicados depois
  (`PetStatModifier`). Registrado em `MEMORIA.md` e no guia.
- [x] Lista inicial efetiva de elementos, texturas e estilos de aura (exemplos da spec são sugestões).
  → 4 elementos (Fogo, Água, Natureza, Elétrico), 6 texturas (Escamas, Pelagem, Cristal, Rochas,
  Metal, Manchas — procedurais) e 5 auras (Aura de Fogo/Chama, Elétrica, Mágica, Sombria,
  Luminosa/Pulsante).
- [x] Técnica de shader para recoloração (indexada, máscaras, luminância ou substituição de paleta).
  → **Remapeamento por luminância com paleta de 5 tons** (`pet_palette.gdshader`): preserva
  detalhes, sombras e iluminação, serve para qualquer PNG sem gerar imagem nova.
- [x] Atalho/forma de acesso ao Debug Mode (ex.: tecla de função ou opção de desenvolvedor).
  → **F9** abre/fecha; **Esc** fecha (registrado em `README.md`, `MEMORIA.md` e no guia).
- [x] Onde os arquivos de pets ficam (`scripts/pets/` + `resources/pets/` ou equivalente).
  → `scripts/pets/{data,rendering/shaders,debug}` + `pet_stat_calculator.gd`,
  `pet_catalog.gd`, `pet_manager.gd` e `resources/pets/{elements,textures,auras,species,skills,saved}`.
- [x] Quantidade e conteúdo das espécies iniciais (basta o placeholder ou já cadastrar espécies?).
  → Uma espécie inicial `pet_placeholder` (placeholder `sprites/pets/teste.png`) com a skill de
  exemplo; novas espécies entram como `.tres` em `resources/pets/species/` sem mudar código.

## Decisões que ficam em aberto para a próxima frente
- Como o jogador obtém pets na partida (hoje só pelo botão `Adicionar cópia ao jogador` do Debug),
  evolução de level, aprendizado de habilidades e combate (etapa futura).
- Telas de pets para o jogador (coleção/inventário) — se adiante, abrir frente com `ui`.
- Sprites definitivos no lugar de `sprites/pets/teste.png` (padrão documentado no guia).

## Entregáveis
- Código de pets (dados, cálculo de atributos, gerenciador, componente visual, shaders, Debug Mode, integração com inventário).
- Resources `.tres` de exemplo (elementos, texturas, auras, espécie/pet) criados pelo Debug Mode.
- `planos/artefatos/pets-guia.md`: resumo dos arquivos criados/modificados, como usar o Debug Mode,
  como adicionar novos pets, elementos, texturas e auras e o padrão dos PNGs.
- `MEMORIA.md`, `agentes/gameplay/handoff.md` e `historico.md` atualizados.

## Artefatos
- `planos/artefatos/pets-guia.md` — entregue (arquivos criados/modificados, Debug Mode, como
  adicionar recursos, padrão dos PNGs, camadas visuais e integração)
- `sprites/pets/teste.png` — placeholder usado para validar recoloração, texturas, aura e Debug
- `resources/pets/saved/pet_exemplo_lumi.tres` — pet de exemplo gerado pelo Debug Mode
- `resources/pets/**/*.tres` — elementos, texturas, auras, skill, espécie e balanceamento
