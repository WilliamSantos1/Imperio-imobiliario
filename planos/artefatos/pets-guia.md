# Guia — Sistema de Pets

Entregável dos planos `planos/executados/sistema-de-pets.md` e
`planos/executados/editor-visual-de-pets.md` (frente `gameplay`).
Este guia explica como usar o Debug Mode / editor visual, como adicionar novos recursos e o
padrão visual dos PNGs. **Nesta etapa não há combate** (atributos, skills e personalização são
estrutura de dados).

## Resumo em 30 segundos

- **Atalho do Debug Mode:** **F9** abre/fecha; **Esc** fecha (documentado também no topo do painel).
- **Atributos:** sempre recalculados de `base + potencial + level` (+ modificadores), nunca em
  cascata. Raridade (Normal/Raro/Épico/Lendário) é **independente** do potencial (0–5 ★).
- **Visual:** o pet é composto por **uma ou várias imagens em camadas** (corpo, olhos,
  acessórios…), cada uma com sua **cor própria**; atrás delas fica a **aura**, aplicada na
  silhueta de uma imagem escolhida como base; acima, a textura de padrão.
- **Cores em 3 níveis:** elemento (paleta de 5 tons, editável um por um) → cor própria do pet
  (opcional, sobrepõe a do elemento) → cor por imagem (`tint`, só naquela camada).
- **Elementos disponíveis por pet:** uma lista de habilitação (ex.: só Fogo e Água) que
  restringe o seletor e a comparação lado a lado.
- **Export autocontido:** `Salvar .tres autocontido` grava **um único arquivo** com o pet,
  atributos, imagens (bytes do PNG), cores, aura, elementos e texturas embutidos.
- **Novos recursos:** criar um `.tres` na pasta certa de `resources/pets/` já basta; nenhum
  arquivo de renderização precisa ser alterado.

## Arquivos criados

```text
scripts/pets/
├── data/
│   ├── pet_data.gd            PetData (espécie: id, nome, sprite, base_hp/base_damage/base_attack_speed, elemento padrão, skills, images[], base_image_index, available_element_ids)
│   ├── pet_instance.gd        PetInstance (instância única: id, nome, level, potencial, raridade, elemento, textura, aura, modificadores, paleta própria, elementos/texturas embutidos)
│   ├── pet_image.gd           PetImageData (uma camada de imagem: arquivo, bytes do PNG embutido, tint_color, tint_amount)
│   ├── pet_palette.gd         PetPaletteData (5 tons + força — base dos elementos e da cor própria do pet)
│   ├── pet_skill.gd           PetSkillData (nome, descrição, tipo, dano, elemento, efeitos especiais — dados apenas)
│   ├── pet_element.gd         PetElementData (herda PetPaletteData: element_id, nome, descrição + paleta de 5 tons)
│   ├── pet_texture.gd         PetTextureData (texture_id, estilo procedural ou PNG próprio, intensidade/escala padrão)
│   ├── pet_aura.gd            PetAuraData (aura_id, habilitada, estilo, cor, intensidade, tamanho)
│   ├── pet_modifier.gd        PetStatModifier (flat + percentual por atributo — preparado p/ equipamentos/buffs)
│   └── pet_balance_config.gd  PetBalanceConfig (multiplicadores de potencial 0–5 e crescimento por level)
├── pet_stat_calculator.gd     PetStatCalculator (cálculo + breakdown centralizados)
├── pet_catalog.gd             PetCatalog (carrega/salva .tres por diretório; list_pet_files/load_pet_file/save_pet_autocontained)
├── pet_manager.gd             PetManager (criar/adicionar/remover/consultar/selecionar + inventário)
├── rendering/
│   ├── pet_visual.gd          PetVisual (componente reutilizável de visualização)
│   ├── pet_visual.tscn        cena leve do componente
│   └── shaders/
│       ├── pet_palette.gdshader   recoloração por luminância (5 tons)
│       ├── pet_texture.gdshader   textura (procedural ou PNG), intensidade e escala
│       └── pet_aura.gdshader      aura (expansão de silhueta, estilo animado)
└── debug/
    ├── pet_debug.gd           PetDebug (Debug Mode, CanvasLayer, atalho F9)
    └── pet_debug.tscn         cena do Debug Mode (nó do projeto)

resources/pets/
├── pet_balance.tres           balanceamento central (multiplicadores de potencial e crescimento)
├── elements/                  fogo, agua, natureza, eletrico
├── textures/                  escamas, pelagem, cristal, rochas, metal, manchas
├── auras/                     aura_fogo, aura_eletrica, aura_magica, aura_sombria, aura_luminosa
├── skills/                    skill_brasa
├── species/                   pet_placeholder (usa sprites/pets/teste.png)
└── saved/                     pet_exemplo_lumi.tres (gerado pelo Debug Mode)
```

## Arquivos modificados

| Arquivo | Mudança |
| --- | --- |
| `scenes/main.tscn` | Novos nós `PetManager` e `PetDebug`. |
| `scripts/core/game_manager.gd` | Referências, `pet_manager.setup(inventory_manager)`, `pet_debug.setup(pet_manager)`, reset em nova partida, carga de `pets` no load e envio no save. |
| `scripts/economy/inventory_manager.gd` | `sync_pets()` — sincroniza a categoria `"pet"` preservando `"property"` e as demais. |
| `scripts/persistence/save_manager.gd` | `SAVE_VERSION = 4`, nova seção `pets` no payload e parâmetro opcional `pet_manager` em `save_game()`. |

## Atributos e fórmula

`resources/pets/pet_balance.tres` é a **única** fonte dos incrementos:

```text
final = round( ( base + base × (multiplicador_potencial − 1) + base × crescimento_nível × (level − 1) + flat ) × (1 + percentual) )
```

- Multiplicadores de potencial (0–5 ★): **1,00 · 1,05 · 1,12 · 1,20 · 1,32 · 1,50**.
- Crescimento por nível: **5% do base por nível acima do 1** (`level_growth_per_level = 0,05`),
  nível máximo 100.
- O cálculo é sempre reconstruído a partir do base da espécie (`PetStatCalculator.calculate`);
  `get_breakdown()` mostra base / bônus de potencial / bônus de nível / final (exibido no Debug).
- `PetStatModifier` (flat + percentual por atributo) fica na instância e é aplicado **depois** da
  base + potencial + level — é a porta de entrada para equipamentos, buffs e habilidades futuras.
- A raridade **não** entra na fórmula: serve para identificação/coleção e pode ser de qualquer
  valor com qualquer potencial.

## Debug Mode (ferramenta de desenvolvedor)

Abra com **F9** e feche com **F9** ou **Esc** (botão ✕ também fecha). O painel mostra:

- **Preview ampliado** do pet em edição, atualizado a cada mudança.
- **Atributos finais calculados** e o detalhamento (base + potencial + nível).
- **Comparação de elementos lado a lado**: só os elementos **habilitados** para este pet,
  renderizando o mesmo pet ao mesmo tempo, sem recriá-lo.

### Coluna de edição (seções)

1. **ATRIBUTOS** — nome, nível, HP base, dano base, velocidade de ataque, potencial (0–5 ★),
   raridade e elemento (lista filtrada pelos elementos disponíveis).
2. **TEXTURA** — escolher (ou "Nenhuma"), intensidade e escala com resultado imediato.
3. **AURA** — ativar/desativar, preset pronto, estilo, cor, intensidade e tamanho.
4. **IMAGENS DO PET** — as camadas sobrepostas que compõem o pet:
   - lista de camadas com `+` (adicionar), `−` (remover), `▲`/`▼` (reordenar — a ordem da lista
     é a ordem de desenho);
   - **Arquivo**: caminho do PNG da camada selecionada (botão *Usar*; avisa se o arquivo não
     existe e mantém o placeholder);
   - **Base da aura**: marca qual imagem fornece a silhueta do halo (desmarcar deixa a aura
     sem silhueta);
   - **Cor da imagem** + **Força da cor**: `tint` aplicado **só** nesta camada.
5. **CORES**
   - *Cor própria do pet*: paleta de 5 tons + força que **sobrepõe** a cor do elemento sem
     apagar a referência dele (ligar/desligar a qualquer momento; editar uma cor já liga).
   - *Editar elemento*: escolhe um elemento na lista e muda os 5 tons + força **daquele**
     elemento; a edição grava uma **cópia própria** no pet (`instance.elements`) e nunca
     altera `resources/pets/elements/`. **Restaurar do catálogo** apaga a cópia.
6. **ELEMENTOS DISPONÍVEIS** — *Todos os elementos* ou uma lista de habilitação individual.
   Lista vazia = todos disponíveis; o seletor de elemento e a comparação seguem a lista, e o
   elemento ativo migra para um disponível se for desabilitado.
7. **ABRIR ARQUIVO .TRES** — lista `resources/pets/species/` e `resources/pets/saved/`, ou
   caminho digitado. Sempre carrega uma **cópia isolada**: editar não toca no arquivo de
   origem. O caminho aberto vira o destino do *Salvar*.
8. **SALVAR / EXPORTAR**
   - **Salvar .tres autocontido** — grava **um único arquivo** com o pet, atributos, imagens
     (com os **bytes do PNG embutidos**), cores, aura, elementos e texturas usados. Não
     depende de `resources/pets/` para funcionar.
   - **Recarregar do jogo** (descarta a cópia e volta ao pet selecionado) e
     **Adicionar cópia ao jogador** (insere uma instância nova no gerenciador/inventário).

### Isolamento de dados

O Debug sempre edita uma **cópia profunda** (`PetInstance.duplicate_for_edit()`), então:

- editar o preview **não** altera o pet original da partida;
- **não** altera o `PetData` da espécie nem os elementos do catálogo;
- duas instâncias da mesma espécie nunca compartilham `PetData`;
- **abrir um `.tres`** também devolve cópia — o arquivo de origem permanece intacto.

Só os botões de salvamento persistem, e mesmo assim em Resources de caminho próprio — recursos
do catálogo (`species/`, `elements/`, `textures/`, `auras/`) não são sobrescritos.

## Como adicionar novos recursos

### Elemento novo

1. Crie `resources/pets/elements/<id>.tres` (tipo `PetElementData`) — no editor, **Arquivo →
   Novo Resource → PetElementData**, ou no Debug/inspetor.
2. Preencha `element_id`, `display_name`, `description` e os 5 tons da paleta **do escuro para o
   claro**: `shadow_color`, `primary_color`, `secondary_color`, `accent_color`, `highlight_color`
   (e `palette_strength`, 0–1).
3. Pronto: aparece sozinho no Debug e nos previews. Nenhum shader ou script de renderização muda.

### Textura nova

1. Crie `resources/pets/textures/<id>.tres` (tipo `PetTextureData`).
2. Defina `texture_id`, `display_name`, `default_intensity` (0–1) e `default_scale` (0,25–4).
3. Escolha o padrão:
   - **Procedural:** `pattern_style` ∈ `Escamas`, `Pelagem`, `Cristal`, `Rochas`, `Metal`, `Manchas`
     (desenhado no próprio shader, sem asset);
   - **PNG próprio:** preencha `pattern_texture` com um `Texture2D` — a textura do pet é usada como
     máscara de luminância e o padrão é aplicado dentro da silhueta.

### Aura nova

1. Crie `resources/pets/auras/<id>.tres` (tipo `PetAuraData`).
2. Preencha `aura_id`, `display_name`, `enabled`, `style` (`Pulsa`, `Chama`, `Elétrica`, `Mágica`,
   `Sombria`), `color`, `intensity` (0–3) e `size` (0–64 px).

### Espécie (modelagem) nova

1. Crie `resources/pets/species/<id>.tres` (tipo `PetData`).
2. Preencha `species_id`, `display_name`, `sprite_path` (PNG do pet), `base_hp`,
   `base_damage`, `base_attack_speed`, `default_element_id` e `skills` (pode ficar vazia).
3. Para instanciar: `pet_manager.create_pet("<species_id>", {...})`.

### Habilidade nova

Crie `resources/pets/skills/<id>.tres` (tipo `PetSkillData`) com `skill_id`, `display_name`,
`description`, `skill_type` (Ataque/Defesa/Suporte/Passiva), `damage`, `element_id` e
`special_effects` (Dictionary livre). Associe a uma espécie em `PetData.skills`.
**Funcionamento/combate ficam para a etapa futura.**

### Balanceamento

Edite `resources/pets/pet_balance.tres`: `potential_multipliers` (6 valores, índice = estrelas),
`level_growth_per_level`, `max_level`, `min_potential`, `max_potential`. Não há valor de
progressão espalhado em código.

## Padrão dos PNGs dos pets

A recoloração usa **remapeamento por luminância** com **5 tons** (do escuro ao claro), o que
preserva detalhes, sombras e iluminação do PNG original — o mesmo PNG serve para todos os
elementos, sem gerar imagem nova.

Para os sprites definitivos:

1. **RGBA com fundo transparente** (como `sprites/pets/teste.png`, 846×832).
2. **Silhueta limpa e contínua** — a aura é derivada da expansão da máscara alfa; buracos ou
   bordas serrilhadas deixam o halo irregular.
3. **Distribuição de luminância legível**: use sombra (~0–20% de luminância), corpo médio
   (~20–70%) e realces (~70–100%) para que os 5 tons do elemento se distribuam bem. Evite
   superfícies 100% chapadas (perdem profundidade) ou quase todas pretas/brancas (o elemento
   fica sem faixas intermediárias).
4. **Detalhes em canto/silhueta escuros** ajudam a separar as partes do corpo após a troca de
   paleta.
5. O sprite deve ter **margem transparente** ao redor para a aura e para as camadas respirarem.
6. Padrão de textura (se usar PNG próprio): melhor em tons de cinza/alfa, aplicado como máscara.

## Camadas visuais (`PetVisual`)

Ordem de desenho (de baixo para cima):

**aura → imagem 0 (cor + padrão) → imagem 1 → … → textura (topo)**

| Camada | Shader | O que faz |
| --- | --- | --- |
| Aura | `pet_aura.gdshader` | Expande a máscara alfa da **imagem base** escolhida (não cobre o corpo), com cor, intensidade, tamanho e estilo animado. |
| Imagem *i* (par base + paleta) | `pet_palette.gdshader` | Remapeia a luminância para os 5 tons do elemento/cor do pet e aplica o `tint` **daquela** camada (`tint_color` + `tint_amount`); `palette_strength` controla a mistura. |
| Textura | `pet_texture.gdshader` | Padrão procedural ou PNG, dentro da silhueta (usa o alfa da imagem base); intensidade e escala independentes. |

Uso em qualquer parte do jogo:

```gdscript
var pet_view: PetVisual = PetVisual.new()
add_child(pet_view)
pet_view.apply_pet(pet_instance)      # imagens + cores + textura + aura

# controle fino de camadas
pet_view.set_image_layers(pet.data.images, pet.data.base_image_index)
pet_view.set_image_tint(1, Color(0.2, 0.4, 0.9), 0.7)   # cor só na camada 1
pet_view.set_element(PetCatalog.get_element("agua"))     # só a paleta
pet_view.set_custom_palette(pet.custom_palette)          # cor própria do pet (ou null)
pet_view.set_texture_layer(PetCatalog.get_texture("cristal"), 0.6, 1.2)
pet_view.clear_texture_layer()
pet_view.set_aura_config(pet_instance.aura)              # ou null
```

`PetVisual` aceita qualquer `Texture2D` (`set_sprite_texture`, camada 0) e não duplica lógica
de shader: os materiais são criados uma única vez por camada dentro do componente.
`get_layer_nodes()` devolve as 4 camadas clássicas (`base`, `palette`, `texture`, `aura`);
`get_image_layer_nodes()` devolve os pares de todas as camadas de imagem.

## Integração com o jogo (sem combate)

- `PetManager` (nó da cena `main.tscn`) é o dono dos pets: `create_pet`, `add_pet`, `remove_pet`,
  `get_pet`, `get_pets`, `select_pet`, `get_selected_pet`, `get_stats`, `get_breakdown_for`,
  `generate_unique_id` e os sinais `pets_changed`, `pet_added`, `pet_removed`,
  `selected_pet_changed`.
- Toda alteração sincroniza o **inventário existente** via `InventoryManager.sync_pets()`
  (categoria `"pet"`, preservando `"property"` e as demais categorias) com metadados de level,
  potencial, raridade, elemento, textura, HP/dano/velocidade finais e seleção atual.
- **Persistência:** `SaveManager` virou **v4** e grava a seção `pets`. Saves v1/v2/v3 continuam
  sendo aceitos (sem a seção, os pets iniciam vazios); versões futuras são rejeitadas.
- **Fora desta etapa:** telas de coleção/pets para o jogador (frente `ui`) e qualquer sistema de
  combate ou execução de habilidades.

## Validação

Testes temporários em `C:\Users\willi\AppData\Local\Temp\opencode\`:

- `test_pets.gd` — criação/instância, potencial e level sempre a partir da base, raridade ×
  potencial independentes, modificadores, catálogo, gerenciador + inventário, roundtrip do save,
  camadas visuais independentes, Debug Mode (edição ao vivo, isolamento, salvar `.tres`,
  reutilização) e compatibilidade de save v3.
- `test_pet_editor.gd` — editor visual: várias imagens em com cor independente, imagem base da
  aura, ordem/remoção de camadas, cor própria do pet, edição de cada elemento (com restaurar
  do catálogo), elementos disponíveis por pet (seletor + comparação filtrados), export
  **autocontido** (sem referência a `resources/pets/`) e abertura de `.tres` existente sem
  contaminar o original.
- Regressão: `test_build_demolish.gd`, `test_gameplay_changes.gd`, `test_sale_tax.gd`,
  `test_objectives_ui.gd`, `test_special_ui.gd`.
- Smoke: `Godot_v4.8-stable_win64.exe --headless --path . --quit-after 8`.
