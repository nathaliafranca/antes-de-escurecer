# Art Asset Contract — Antes de Escurecer

**Versão 1.0 (proposta, aguardando aprovação).** Esta é a fonte da verdade para medidas, formatos e nomes dos assets. Em caso de conflito com `ASSETS.md`, vale este documento (o `ASSETS.md` continua sendo a lista geral de assets e prioridades).

Escrito a partir da implementação atual (M3 em andamento). Nenhuma alteração visual foi feita por causa deste contrato: o que o código precisará mudar para receber a arte está na seção 12.

## 0. Resumo (cola)

| Item | Valor |
|---|---|
| Tile | **16×16 px** |
| Resolução base do jogo | **480×270** (30×16,9 tiles), escala inteira |
| Perspectiva | Top-down 3/4 (chão visto de cima, fachadas vistas de frente) |
| Frame do personagem (criança) | **24×32 px**, pés na base, âncora no centro-base |
| Frame de adulto | **24×40 px** |
| Corpo da criança | 14×26 px (≈ 1,30 m) → **1 px ≈ 5 cm**, 1 tile ≈ 0,8 m |
| Direções (linhas do sheet) | 0 baixo · 1 esquerda · 2 direita · 3 cima |
| Caminhar | 4 quadros a 8 FPS · parado: 1 quadro |
| Transparência | PNG RGBA, alpha **somente 0 ou 255** |
| Filtro | Nearest, sem mipmap |
| Customização | Camadas de mesmo tamanho + troca de paleta por cores-chave |
| Luz | Vem do canto superior esquerdo |

**Itens travados** (mudar depois obriga refazer arte): tamanho do tile, tamanho dos frames, âncoras, ordem das direções e das camadas. O resto é ajustável.

## 1. Estado atual da implementação (base desta análise)

| Elemento | Hoje no código | Contrato |
|---|---|---|
| Tile | 16×16 (`tileset.tres`) | 16×16 (mantém) |
| Resolução | 480×270, `stretch/mode=viewport`, `scale_mode=integer` | mantém |
| Filtro de textura | Nearest (`default_texture_filter=0`), renderer Compatibility | mantém |
| Jogador (visual) | `ColorRect` 12×16, de (−6,−14) a (6,+2) | sprite 24×32, pés em y=0 |
| Jogador (colisão) | retângulo 12×8, centro (0,−2) → base em y=+2 | retângulo 12×6, base em y=0 |
| Jogador (velocidade) | 60 px/s | 60 px/s (referência para o ciclo de andar) |
| Detector de interação | círculo r=10 em (0,−2) | mantém |
| Objeto interagível | área 20×20 no centro do tile marcado | mantém (posição vem do sidecar, seção 7) |
| Construções | tiles sólidos no mapa de texto (`#`) | sprites únicos (prefabs), seção 7 |
| Árvores | tile sólido de 16×16 (`T`) | sprite único com origem na base |
| Ordenação por profundidade | **não existe** (Objects desenhado antes do Player) | y-sort pela origem (seção 8) |
| Camadas de física | 1 mundo · 2 interagível | mantém; 3 reservada para NPCs |
| Tileset provisório | 5 tiles em linha (80×16) | substituído por atlas definitivo |

## 2. Grid, escala e perspectiva

**Perspectiva e orientação**
- Câmera ortográfica, sem isometria. **Norte é para cima** na tela.
- O **chão** é visto de cima (tiles planos). As **superfícies verticais** (paredes, portas, troncos) são vistas de frente, com altura extra acima da linha de base.
- Fachadas das construções são voltadas para o **sul** (para baixo), em direção à rua. Ruas correm na horizontal.
- **Luz do canto superior esquerdo**: sombras caem para a direita e para baixo. Sombras de contato (sob personagens e objetos) são elipses achatadas, não projeções longas.

**Escala (referência: 1 px ≈ 5 cm)**

| Elemento | Altura/tamanho em px | Equivalente |
|---|---|---|
| Criança (corpo) | 26 | ≈ 1,30 m |
| Adulto (corpo) | até 36 | ≈ 1,75 m |
| Avó | ~32 | ≈ 1,60 m |
| Porta | 40 de altura × 16–20 de largura | ≈ 2,0 m |
| Pé-direito (parede visível) | 48 (3 tiles) | ≈ 2,4 m |
| Casa completa (parede + telhado) | 96 (6 tiles) de altura | |
| Largura de casa | múltiplos de 16, ex.: 8 a 12 tiles | |
| Poste | 64 a 80 de altura | |
| Orelhão | 32 de altura | |
| Árvore grande | 48 de altura | |

**Regras de pixel art (valem para todos os assets)**
- Todos os assets são desenhados em **escala 1:1**, com o mesmo tamanho de pixel. Nada de "mixels" (pixels de tamanhos diferentes), rotação com reamostragem ou escala fracionária.
- Posições sempre em pixels inteiros.
- Contorno interno **mais escuro que a cor de preenchimento**, nunca preto puro. Sombras em azul-arroxeado.
- **Paleta mestra** única (32 a 48 cores), entregue pela direção de arte como arquivo antes dos assets (`art_source/palette/entardecer.png` ou `.gpl`). Todo asset usa só cores dela.

## 3. Personagens

**Tamanhos de frame**

| Tipo | Frame | Corpo | Folga |
|---|---|---|---|
| Criança (jogador e amigos) | **24×32** | até 14×26 | 6 px acima da cabeça, 5 px de cada lado (cabelo volumoso, braços) |
| Adulto/idoso (mãe, avó, vizinho) | **24×40** | até 16×36 | 4 px acima, 4 px laterais |
| Cachorro | 32×24 | a definir | a definir |

Frame **par em largura**, para o centro cair em pixel inteiro.

**Origem (âncora)**: ponto no **centro-base do frame** (x = largura/2, y = altura). Os pés tocam a última linha do frame (a sola fica em y = 0 do nó). No Godot: `Sprite2D` com `centered = false` e `offset = (−largura/2, −altura)`.

## 4. Spritesheets e animação

**Estrutura**: uma grade, sem margem e sem espaçamento. **Colunas = quadros, linhas = direções.**

```
            col 0   col 1   col 2   col 3
linha 0  →  BAIXO   (frame 0..3)        walk: 96×128 px (criança)
linha 1  →  ESQUERDA
linha 2  →  DIREITA
linha 3  →  CIMA
```

| Animação | Arquivo (sufixo) | Colunas | Tamanho (criança) | Velocidade |
|---|---|---|---|---|
| Parado | `_idle` | 1 | 24×128 | estático (opcional: 2 quadros a 2 FPS no futuro) |
| Andar | `_walk` | 4 | 96×128 | 8 FPS (cada quadro 125 ms) |
| Mancar (dedão) | `_limp` | 4 | 96×128 | 6 FPS (P2, ainda não) |

- **Ordem dos quadros do andar:** 0 = passo (contato), 1 = passagem, 2 = passo oposto, 3 = passagem. O ciclo faz loop, e o quadro 0 deve encaixar depois do 3.
- **Ordem das linhas:** baixo, esquerda, direita, cima. Combina com o `facing` do jogador (padrão: baixo).
- Entregar as **4 linhas completas**. Esquerda e direita só podem ser espelhadas se a arte for realmente simétrica (cabelo com repartido de lado não é).
- **Quadro de parado** pode ser igual ao quadro 0 ou 1 do andar, mas é entregue em arquivo separado.
- Sheets **não são cortados** (sem trim): todo quadro mantém exatamente o tamanho do frame.
- Largura da perna/braço nunca sai da área do corpo (14 px) por mais que 1 px, para a colisão ficar coerente.

## 5. Importação e filtragem no Godot

**Formato do arquivo**: PNG de 32 bits (RGBA), sRGB, sem perfil ICC, alpha **reto** (não pré-multiplicado). Pixels totalmente transparentes com RGB = 0,0,0.

**Transparência**
- **Alpha só pode ser 0 ou 255.** Sem semitransparência e sem anti-aliasing, em qualquer asset.
- Sombras são entregues **opacas** (uma cor só, `#2A1F3A`) e o jogo aplica a opacidade (≈ 35%). Assim dá para ajustar com a hora do dia.

**Configuração de importação** (a ser aplicada em *Project Settings → Import Defaults → Texture2D* na integração, para valer para todos os PNG):

| Opção | Valor |
|---|---|
| Compress → Mode | Lossless |
| Mipmaps → Generate | desligado |
| Process → Fix Alpha Border | ligado |
| Process → Premult Alpha | desligado |
| Detect 3D → Compress To | Disabled |
| Filtro (projeto) | Nearest (já configurado) |
| Repeat | Disabled (exceto texturas de tile contínuas, se usadas fora do TileSet) |

**Ajustes de projeto previstos (ainda não aplicados):** `rendering/2d/snap/snap_2d_transforms_to_pixel` e `snap_2d_vertices_to_pixel` ligados; câmera sem suavização de posição (sem `position_smoothing`). Evitam tremida e linhas entre tiles.

Os arquivos `.import` gerados pelo Godot **entram no Git**.

## 6. Camadas de personalização (jogador)

Todas as camadas do jogador usam **o mesmo frame (24×32), o mesmo layout de sheet e a mesma âncora**. Isso faz as camadas empilharem sem ajuste. O jogo toca todas com o mesmo número de quadro.

**Ordem de desenho (de baixo para cima)**

| # | Camada | Conteúdo | Variações iniciais |
|---|---|---|---|
| 0 | `shadow` | sombra de contato (fora do sheet, ver seção 10) | 1 |
| 1 | `hair_back` | parte do cabelo atrás da cabeça (opcional por estilo) | por estilo |
| 2 | `body` | cabeça, tronco, braços, pernas e pés **descalços**, boca e nariz | 1 (2 se quiserem corpos distintos) |
| 3 | `footwear` | chinelo (por cima do pé) | `chinelo`, `chinelo_quebrado`; sem arquivo = descalço |
| 4 | `outfit` | camiseta + bermuda/short/vestido | 3 roupas |
| 5 | `eyes` | olhos (íris + branco + pupila) | 1 desenho |
| 6 | `hair_front` | franja e topo do cabelo (cobre os olhos) | por estilo |
| 7 | `accessory` | boné, óculos, mochila (futuro) | — |

**Gênero**: não é uma camada. Garoto e garota usam o mesmo `body`; a diferença vem de cabelo e roupa. (Se a direção de arte quiser dois corpos, usa-se `body_a` e `body_b`.)

**Cor por troca de paleta (palette swap)**: em vez de um arquivo por cor, as camadas `body`, `hair_*` e `eyes` são desenhadas com **cores-chave** fixas, e o jogo troca essas cores por uma rampa escolhida pelo jogador. Isso evita a explosão de combinações (tom de pele × cor de cabelo × cor dos olhos).

| Rampa | Cor-chave 1 (claro) | 2 (base) | 3 (sombra) | 4 (escuro) |
|---|---|---|---|---|
| Pele | `#FFC0FF` | `#FF80FF` | `#C040C0` | `#802080` |
| Cabelo | `#C0FFC0` | `#60E060` | `#30A030` | `#106010` |
| Olhos | `#80FFFF` (íris) | `#20A0A0` (íris escura) | — | — |

- Branco do olho, pupila, contornos e roupas usam **cores fixas** (não trocam).
- O contorno de cada camada é uma cor fixa escura da paleta mestra (não é cor-chave).
- As cores finais de cada opção (tons de pele, cabelos, olhos) ficam em arquivos de dados no jogo, com **4 tons por rampa**. A direção de arte define os valores; o código só os aplica.

**Opções iniciais propostas** (a direção de arte pode alterar)
- **Pele:** 6 tons (da mais clara à mais escura, cobrindo a diversidade brasileira).
- **Olhos:** 6 cores (castanho escuro, castanho claro, mel, verde, azul, preto).
- **Cabelo (estilos):** 6: curto/raspado, liso médio, cacheado, black power, rabo de cavalo, maria-chiquinha.
- **Cabelo (cores):** 5: preto, castanho escuro, castanho, loiro, ruivo.
- **Roupas:** 3 (ex.: camisa de time genérica + bermuda; regata + bermuda jeans; camiseta + vestido/short). **Camisas de clube, seleção e PROERD: só versão "inspirada" (cores e listras, sem escudo, patrocinador ou nome oficial), salvo decisão contrária. Ver [ELEMENTOS_BRASILEIROS.md](ELEMENTOS_BRASILEIROS.md).**
- **Calçados:** chinelo (genérico, sem marca) e chinelo quebrado (usado na missão do M5).

Novas opções entram só adicionando arquivos e uma linha nos dados. O contrato não muda.

## 7. Construções, props e vegetação

**Princípio:** cada objeto é **uma imagem única** com a origem na base. A ordenação por profundidade (seção 8) cuida de quem fica na frente.

| Tipo | Canvas | Origem | Exemplo |
|---|---|---|---|
| Construção | múltiplos de 16 em largura e altura | **canto inferior esquerdo**, alinhada à grade de 16 px | casa 160×96 |
| Prop e vegetação | largura **par** | **centro-base** (x = largura/2, y = altura) | orelhão 16×32, árvore 32×48 |

Cada construção, prop ou vegetação com colisão ou interação vem com um **arquivo sidecar `.json`** com o mesmo nome, descrevendo (em px, relativo ao canto superior esquerdo do canvas):

```json
{
  "canvas": [160, 96],
  "origin": "bottom_left",
  "footprint": { "x": 0, "y": 64, "w": 160, "h": 32 },
  "interaction": [ { "id": "porta", "x": 72, "y": 96, "w": 16, "h": 16 } ],
  "overhead": "bld_casa_familia_overhead.png"
}
```

- **`footprint`**: área do chão que o objeto ocupa (colisão sólida). Em construções, por padrão fica nos **2 tiles (32 px) de baixo**, na largura toda. O artista só *indica* a área; a colisão é montada no jogo.
- **`interaction`**: ponto no chão, **logo abaixo da linha de base**, onde o jogador pode interagir (ex.: em frente à porta). O ícone/visual da porta faz parte da arte. Por ficar à frente do objeto, a área **pode passar do canvas**: começa na base ou acima dela (`y` de 0 até a altura do canvas) e vai **até 16 px abaixo da base** e 8 px para cada lado. O `footprint` (colisão), ao contrário, fica sempre dentro do canvas. (Esclarecido junto com o validador em `tools/validate_assets.py`.)
- **`overhead`** (opcional): PNG de **mesmo canvas e origem** só com o que desenha **por cima** do jogador (toldo, beiral, copa de árvore onde se anda por baixo). O PNG principal vem sem esses pixels.
- Colisão de **árvore e poste**: só o tronco/base, por exemplo 8×6 px na base.
- O **orelhão passa a ser sólido** (footprint pequeno, ex.: 10×6), com a interação na frente. Hoje ele é atravessável.

**Terrenos (tileset)**
- Atlas PNG com tiles **16×16**, **sem margem e sem espaçamento**, largura múltipla de 16.
- Tiles de chão são **opacos** e **repetem sem emenda** nos dois eixos. Cada terreno tem **3 a 4 variações** contra repetição.
- Transições entre terrenos (grama ↔ calçada ↔ asfalto) como **autotile de 47 peças** (Match Corners and Sides). A ordem exata das peças é validada com **o primeiro terreno entregue**, antes de produzir os demais.
- Decalques (rachaduras, poças, folhas) em atlas separado, **com transparência**.
- Cada atlas vem com um **índice** `tileset_<tema>.json` (nome → posição na grade, propriedades como "sólido").

**Rua** (a medida do mapa atual): calçada 1 tile de altura, asfalto de 4 tiles com **uma única faixa central** (não uma por linha).

## 8. Colisão, origem e ordenação por profundidade

**Camadas de física:** 1 = mundo (sólido) · 2 = interagível · 3 = NPCs (reservada).

**Colisão do jogador (referência, definida no código):** retângulo **12×6** na base, centro em (0, −3), isto é, de y = −6 a y = 0. É mais estreito que o corpo (14 px) para dar folga ao passar por vãos de 16 px. A arte **não** define a colisão.

**Ordenação (y-sort):** a ordem de desenho de personagens, props, árvores e construções é pela **posição Y da origem** (a linha dos pés ou da base). Quem tem Y maior fica na frente.
- Por isso a origem tem que estar **exatamente na base** do objeto.
- Terreno é sempre desenhado por baixo de tudo.
- Partes que o jogador atravessa **por baixo** (copa, toldo) vão no PNG `_overhead`, que fica acima de todos.
- O jogador atrás de uma construção (a norte dela) fica **escondido por ela**. É o comportamento esperado, mas é decisão de design em aberto (seção 13).

## 9. Convenção de nomes e diretórios

**Regras:** minúsculas, `snake_case`, sem acento, sem espaço, sem versão no nome (use o Git).

**Padrão:** `<categoria>_<nome>[_<variante>][_<animação>].png`

| Categoria | Prefixo | Exemplo |
|---|---|---|
| Personagem (camadas) | `char_<quem>_<camada>_<opção>` | `char_player_hair_front_cacheado_walk.png` |
| NPC | `npc_<nome>` | `npc_mae_walk.png` |
| Terreno | `tileset_<tema>` | `tileset_rua.png` |
| Construção | `bld_<nome>` | `bld_casa_familia.png`, `bld_casa_familia_overhead.png` |
| Prop | `prop_<nome>` | `prop_orelhao.png` |
| Vegetação | `veg_<nome>` | `veg_arvore_grande.png` |
| Item (ícone) | `item_<nome>` | `item_prego.png` |
| Interface | `ui_<nome>` | `ui_dialog_box.png` |
| Efeito | `fx_<nome>` | `fx_shadow_s.png` |
| Retrato | `portrait_<nome>` | `portrait_mae.png` |

**Diretórios**

```
assets/
├── sprites/
│   ├── characters/
│   │   └── player/{body,hair_back,hair_front,eyes,outfit,footwear,accessory}/
│   ├── npcs/<nome>/
│   ├── buildings/        (png + json + _overhead.png)
│   ├── props/            (png + json)
│   └── vegetation/       (png + json)
├── tilesets/             (atlas png + json)
├── items/                (ícones 16×16)
├── ui/
├── fx/
├── fonts/
└── audio/
art_source/               (arquivos editáveis .aseprite/.pxo e paleta; contém .gdignore)
```

Os arquivos **editáveis** (Aseprite, Pixelorama) ficam em `art_source/`, com um arquivo `.gdignore` na pasta para o Godot não importá-los.

**Cada entrega** (PR ou pacote) traz: o PNG, o sidecar `.json` quando houver, o arquivo editável e a linha correspondente no **registro de licenças** do `ASSETS.md` (autor, licença e se foi criado à mão, com IA ou a partir de pack).

## 10. Efeitos e interface (requisitos de formato)

| Asset | Tamanho | Origem | Observação |
|---|---|---|---|
| `fx_shadow_s` | 16×8 | centro | sob criança (elipse ~12×5) |
| `fx_shadow_m` | 32×12 | centro | sob adulto, prop pequeno |
| `fx_shadow_l` | 48×16 | centro | sob árvore, poste |
| `ui_dialog_box` | 32×32 | — | **9-slice**: cantos de 8 px, bordas esticáveis |
| `ui_keycap` | 16×16 | — | tecla vazia; a letra ("E") é escrita pela fonte |
| `ui_dialog_arrow` | 16×8 (2 quadros de 8×8) | — | indicador "continuar", pisca |
| Fonte | 1 fonte pixel, 1 tamanho nativo (ex.: 8 px) | — | usar só em múltiplos inteiros; **suporte a pt-BR** (áàâãéêíóôõúüçÁÀÂÃÉÊÍÓÔÕÚÜÇ); licença OFL ou própria |

## 11. Assets necessários para substituir as artes provisórias do M3

O que existe hoje de provisório, e o que o substitui:

### 11.1 Mínimo para trocar (prioridade P0)

| # | Substitui | Arquivo(s) | Canvas | Origem | Observações |
|---|---|---|---|---|---|
| 1 | Quadrado laranja do jogador | `char_player_body_base_{idle,walk}.png` | 24×128 / 96×128 | centro-base do frame | 1 corpo, com cores-chave de pele |
| 2 | (idem) | `char_player_eyes_padrao_{idle,walk}.png` | idem | idem | cores-chave dos olhos |
| 3 | (idem) | `char_player_hair_front_<estilo>_{idle,walk}.png` (+ `hair_back` se o estilo tiver) | idem | idem | no mínimo **1 estilo** |
| 4 | (idem) | `char_player_outfit_<roupa>_{idle,walk}.png` | idem | idem | no mínimo **1 roupa** |
| 5 | (idem) | `char_player_footwear_chinelo_{idle,walk}.png` | idem | idem | chinelo normal |
| 6 | Tileset de 5 tiles | `tileset_rua.png` + `.json` | múltiplo de 16 | — | grama (3 var.), asfalto (3 var. + faixa central), calçada (2 var.) + meio-fio, transições grama↔calçada e calçada↔asfalto |
| 7 | Prédio "casa da família" (tiles `#` + retângulo da porta) | `bld_casa_familia.png` + `.json` (+ `_overhead.png`) | 160×96 | canto inf. esq. | porta no interior da fachada; footprint 160×32 |
| 8 | Prédio "mercearia" | `bld_mercearia.png` + `.json` | 192×96 | canto inf. esq. | toldo/placa; vitrine |
| 9 | Prédio "casa do vizinho" | `bld_casa_vizinho.png` + `.json` | 128×96 | canto inf. esq. | muro/portão visível |
| 10 | Retângulo do orelhão | `prop_orelhao.png` + `.json` | 16×32 | centro-base | footprint ~10×6; interação na frente |
| 11 | Árvores (tile `T` e borda) | `veg_arvore_grande.png` + `.json` | 32×48 | centro-base | footprint do tronco ~8×6; copa em `_overhead` se andar-se por baixo |
| 12 | Borda de árvores do mapa | `tileset_rua.png` (cerca viva ou tile de mata) | 16×16 | — | sólida, para delimitar o mapa |
| 13 | Caixa de diálogo (`StyleBoxFlat`) | `ui_dialog_box.png` | 32×32 | — | 9-slice, cantos de 8 px |
| 14 | Prompt "E: ..." (texto com contorno) | `ui_keycap.png` | 16×16 | — | |
| 15 | Fonte padrão do Godot | `assets/fonts/<fonte>.ttf` ou `.fnt`+`.png` | — | — | pt-BR completo, OFL |
| 16 | Sem sombra hoje | `fx_shadow_s.png`, `fx_shadow_m.png`, `fx_shadow_l.png` | ver seção 10 | centro | |

### 11.2 Complementos (P1, ainda do M3 ao M5)

- `ui_dialog_arrow.png` (indicador "continuar").
- `char_player_footwear_chinelo_quebrado_{idle,walk}.png` (missão do M5).
- Mais opções de cabelo (5 estilos) e roupas (mais 2), para a criação de personagem.
- Ícones 16×16 do M4/M5: `item_prego`, `item_cartao_telefonico`, `item_moeda`, `item_chinelo`.

## 12. O que o código precisará mudar na integração (não feito agora)

1. Trocar o `ColorRect` do jogador por camadas de `Sprite2D` (hframes=4, vframes=4) sincronizadas; animação por estado (`Idle`/`Walk`).
2. Mover a âncora do jogador para os pés e ajustar a colisão para 12×6 com base em y=0.
3. Introduzir **y-sort** (nó `Entities` com `y_sort_enabled`) e uma camada `Overhead` acima de todos.
4. Trocar tiles sólidos `#`/`T` por **prefabs** (`bld_*.tscn`, `veg_*.tscn`) lidos dos sidecars, posicionados pelo mapa em texto.
5. Mover as áreas de interação para o ponto `interaction` de cada sidecar; transformar o orelhão em objeto sólido.
6. Configurar importação padrão de texturas e o snap de pixel (seção 5).
7. Aplicar a troca de paleta por shader e os dados de opções de personalização (peles, cabelos, olhos).
8. Trocar o estilo da caixa de diálogo e do prompt pelos assets de UI e pela fonte nova.

## 13. Decisões em aberto

| # | Pergunta | Recomendação |
|---|---|---|
| A1 | Frame de criança 24×32 (em vez de 16×24 do `ASSETS.md`)? | 24×32: dá folga para cabelo volumoso e braços |
| A2 | Andar com 4 quadros (8 FPS) ou 6? | 4 quadros: mais barato de produzir, suficiente no estilo |
| A3 | Esquerda/direita desenhadas separadas? | Sim (cabelos assimétricos) |
| A4 | O jogador pode andar **atrás** das construções (ficando oculto pelo telhado)? | Sim para quintais; senão fechar os fundos com cerca |
| A5 | Terreno em autotile de 47 peças? | Sim, validando com um terreno primeiro |
| A6 | Palette swap (cores-chave) em vez de um arquivo por cor? | Sim |
| A7 | Quem cria a paleta mestra e quando? | Antes de qualquer asset definitivo |

## 14. Checklist de entrega (por asset)

- [ ] Tamanho do canvas e do frame conforme a seção 3/7
- [ ] Origem na posição correta e sem pixels fora da área do corpo
- [ ] PNG RGBA, alpha só 0 ou 255, sem anti-aliasing
- [ ] Só cores da paleta mestra (e cores-chave nas camadas de personagem)
- [ ] Nome e pasta conforme a seção 9
- [ ] Sidecar `.json` (quando houver colisão, interação ou overhead)
- [ ] Arquivo editável em `art_source/`
- [ ] Linha no registro de licenças do `ASSETS.md`
- [ ] Testado sobre o fundo do jogo na escala 4× (1920×1080)
