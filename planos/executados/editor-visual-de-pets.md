# Plano — Editor visual de pets (menu do Debug Mode)

- Estado: concluído
- Responsável: `gameplay`
- Criado em: 2027-01-01
- Concluído em: 2027-01-01
- Origem: pedido do dono do jogo em 2027-01-01, complementando `planos/executados/sistema-de-pets.md`
- Entregável: `planos/artefatos/pets-guia.md` (seções "Debug Mode", "Camadas visuais" e "Validação")

## Objetivo
Transformar o Debug Mode (F9) num **editor visual completo de pets**: escolher uma ou várias
imagens, colorir o pet e cada imagem separadamente, editar cada elemento por conta própria,
definir quais elementos o pet pode usar e exportar **um único `.tres` autocontido** para usar no
jogo. Também permitir **abrir e editar pets já criados** a partir de arquivos `.tres`.

**Combate continua fora do escopo** (regra mantida do plano anterior).

## Decisões fechadas com o dono (2027-01-01)

| Pergunta | Decisão |
| --- | --- |
| Onde vive o menu | **Ampliar o Debug Mode (F9)** — ferramenta de desenvolvedor; telas de jogador seguem sendo frente `ui`. |
| Várias imagens | **Camadas sobrepostas** que compõem o pet; cada uma tem sua cor; uma delas é a **imagem base da aura**. |
| Conteúdo do `.tres` | **Tudo autocontido**: pet, atributos, imagens, cores, aura e cópia dos elementos/texturas usados. |
| Origem ao editar pets existentes | **Só arquivos `.tres`** (`species/` e `saved/`), sem carregar da partida. |

## Requisitos

1. **Imagens do pet**
   - Escolher o arquivo da imagem: **uma ou várias** (PNG no projeto).
   - Indicar qual é a **imagem base**, onde a aura é aplicada (silhueta da aura).
   - Adicionar/remover imagens e reordenar a composição (ordem da lista = ordem de desenho).
2. **Cores em três níveis**
   - **Elemento** = cor base (paleta de 5 tons), editável por elemento, **um de cada vez**.
   - **Pet** = paleta própria opcional que substitui a do elemento, sem perder a referência.
   - **Imagem** = tom (`tint`) aplicado só naquela camada, com intensidade.
3. **Elementos disponíveis por pet**
   - Lista de habilitação (ex.: só Fogo e Água). O seletor de elemento e a comparação lado a lado
     só mostram os habilitados. Lista vazia/todos = todos disponíveis.
4. **Editar pets já criados**
   - Abrir qualquer `.tres` de `resources/pets/species/` ou `resources/pets/saved/`, ou por caminho
     digitado, e continuar editando (sempre sobre cópia isolada).
5. **Exportar um arquivo só**
   - `Salvar .tres` grava o pet com imagens (incluindo os PNGs embutidos como bytes), cores,
     aura, elementos e texturas — sem depender do catálogo para funcionar.

## Estrutura (adapta o existente, sem duplicar)

```text
scripts/pets/data/pet_image.gd      NOVO  PetImageData (arquivo, bytes do PNG, tint, tint_amount)
scripts/pets/data/pet_palette.gd    NOVO  PetPaletteData (5 tons + força) p/ paleta própria do pet
scripts/pets/data/pet_data.gd       + images[], base_image_index, available_element_ids
scripts/pets/data/pet_instance.gd   + elements[], textures[], use_custom_palette, custom_palette
scripts/pets/pet_catalog.gd         + list_pet_files() e gravação autocontida (embebe bytes/skills)
scripts/pets/rendering/…            + tint no shader de paleta; PetVisual com N camadas de imagem
scripts/pets/debug/pet_debug.gd     editor em abas: Atributos | Imagens | Cores | Textura | Aura | Arquivo
```

### Composição visual (ordem de desenho)
`aura (fundo, silhueta da imagem base)` → `imagem 0 (cor + padrão)` → `imagem 1 (cor + padrão)` → …
A aura fica **atrás** das camadas para não pintar por cima das imagens que se sobrepõem.

## Critérios de conclusão
- [x] É possível escolher uma ou várias imagens e definir a imagem base da aura
- [x] É possível colorir cada imagem separadamente (tint) sem afetar as outras
- [x] É possível dar uma cor própria ao pet que sobrepõe a cor base do elemento
- [x] É possível editar cada elemento isoladamente (5 tons + força) com "restaurar do catálogo"
- [x] É possível restringir os elementos disponíveis do pet e o seletor respeita a lista
- [x] O preview e a comparação lado a lado acompanham imagens, cores e elementos em tempo real
- [x] `Salvar .tres` gera um arquivo autocontido (imagens, elementos e texturas embutidos)
- [x] É possível abrir e editar um `.tres` já criado (species/ ou saved/) sem contaminar o original
- [x] Regressão do plano anterior (atributos, raridade×potencial, inventário, save v4) continua verde
- [x] `planos/artefatos/pets-guia.md` e `MEMORIA.md` atualizados

## Resultado

- Novos Resources: `PetImageData` (camada de imagem com bytes do PNG e tint) e
  `PetPaletteData` (5 tons + força); `PetElementData` passou a **herdar** de `PetPaletteData`.
- `PetData` ganhou `images[]`, `base_image_index` e `available_element_ids`; `PetInstance`
  ganhou `use_custom_palette`, `custom_palette`, `elements[]` e `textures[]`.
- `PetCatalog`: `list_pet_files()`, `load_pet_file()` e `save_pet_autocontained()`
  (`prepare_self_contained()` embute PNGs, elementos, texturas, aura e skills).
- `PetVisual` passou a gerenciar **N camadas de imagem** com `tint` por camada e aura na
  imagem base; o shader de paleta ganhou `tint_color`/`tint_amount`.
- `PetDebug` virou editor em seções: Atributos, Textura, Aura, **Imagens**, **Cores**,
  **Elementos disponíveis**, **Abrir .tres** e Salvar autocontido.
- Testes: `test_pet_editor.gd` (101 checks) + regressão completa e smoke, todos verdes.

## Passos
1. Novos Resources `PetImageData` e `PetPaletteData`.
2. Estender `PetData` (imagens, índice base, elementos disponíveis) e `PetInstance`
   (cópias de elementos/texturas, paleta própria) mantendo compatibilidade com `.tres` antigos.
3. `PetCatalog`: listagem de arquivos `.tres` e gravação autocontida (embebe PNGs e skills).
4. Shader de paleta ganha `tint`/`tint_amount`; `PetVisual` passa a gerenciar N camadas de imagem
   com aura na imagem base.
5. Reescrever o `pet_debug.gd` em abas com as6 seções do requisito.
6. Testes (`test_pets.gd` + regressão) e smoke.
7. Atualizar guia, `MEMORIA.md`, `README.md`, handoff/histórico/memórias; commitar por assunto.

## Fora do escopo
- Combate, execução de habilidades e evolução de level.
- Telas de pets para o jogador (frente `ui`).
- Salvamento automático da partida em formato novo (o save v4 continua como está).
