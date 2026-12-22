# Lista de assets e direção de arte

> **Medidas, formatos, âncoras, camadas e nomes: ver [ART_GUIDELINES.md](ART_GUIDELINES.md) (fonte da verdade).** Este arquivo é a lista geral de assets e prioridades.

Resolução base **480×270**, tiles **16×16**, pixel art, visão top-down. Referência de vibe: cozy RPG (cenário denso, cores quentes) com **identidade brasileira de 2005**. As referências são só inspiração: **não usar nem copiar assets de outros jogos**.

**Registro de licenças · Expressões** — `assets/ui/portraits/expressoes/` e [estudo](../art_source/expressoes/). Codex (IA), retrabalho pixel a pixel dos retratos originais do projeto (#26 e #44). Licença do projeto. 2026-12-21.

## 1. Direção de arte

- **Hora do dia:** luz de fim de tarde (laranja, rosa, sombras longas e azuladas). O jogo é "antes de escurecer".
- **Paleta:** poucas cores por objeto (4 a 6), sombras em azul-arroxeado, nunca preto puro. Limite alvo: 32 a 48 cores no jogo todo.
- **Contorno:** contorno interno mais escuro que o preenchimento (não preto). Consistente em todos os assets.
- **Detalhe:** pequenos objetos contam a história (cadeira de plástico, varal, antena, mancha de umidade).
- **Camadas de render:** chão → sombras → objetos sólidos → personagens → copas/telhados que passam por cima do jogador → HUD.
- **Animação:** poucos quadros (andar: 4 por direção). Vegetação com leve balanço (2 quadros).

**Registro de licenças · Vizinhança** — `assets/sprites/npcs/vizinhanca/`, `assets/ui/{portraits/vizinhanca,vizinhanca}/` e [estudo e editável](../art_source/vizinhanca/). Codex (IA), pixel art original por código, retratos da família e protótipo do acervo do jogo. Licença do projeto. 2026-12-21.

## 2. Especificações técnicas

| Item | Regra |
|---|---|
| Tile | 16×16 px |
| Personagem | frame 24×32 px (criança) / 24×40 (adulto); ver ART_GUIDELINES.md |
| Prédio | múltiplos de 16 px |
| Formato | PNG com transparência, sem anti-aliasing, sem escala fracionada |
| Nome | `categoria_nome_variante.png` (ex.: `prop_orelhao_01.png`) |
| Pasta | `assets/sprites/` (personagens/props), `assets/tilesets/` (terreno), `assets/audio/` |
| Sheets | andar em 4 direções × 4 quadros: 96×128 px (criança); ver ART_GUIDELINES.md |

**Registro de licenças · Café em família** — `assets/ui/cafe/`, `assets/sprites/{props,npcs}/cafe/`, `assets/items/item_cafe_*.png` e [editáveis e estudo](../art_source/cafe/). Codex (IA), pixel art por código e adaptação do acervo do projeto (interior, personagens, fonte Varanda, lixo e protótipo do primeiro dia). Licença do projeto. 2026-12-20.

## 3. Lista de assets

**Registro de licenças · A plantinha da vó** — `assets/items/item_regador_vo.png`, `assets/sprites/characters/player/accessory/rega/`, `assets/fx/rega/`, `assets/ui/rega/` e [estudo e editável](../art_source/rega/). Codex (IA), pixel art por código e adaptação do acervo do jogo. Licença do projeto. 2026-12-21.

Prioridade: **P0** MVP · **P1** logo após · **P2** depois · **P3** futuro.

**Registro de licenças · manha** — Abertura, primeiro café das férias e descobertas em casa. `art_source/manha`, `assets/ui/manha`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.

### 3.1 Terreno (tilesets)
| Asset | Detalhe | Prio |
|---|---|---|
| Grama | 3 variações + com flores/mato | P0 |
| Terra batida / areia | campinho e trilhas | P0 |
| Asfalto | liso, com remendos, com faixa central (1 linha, não 4) | P0 |
| Calçada | cimento, junção, rampa de garagem, meio-fio | P0 |
| Paralelepípedo | rua secundária | P1 |
| Poça / enxurrada | para o evento de chuva | P2 |
| Piso interno | taco, cerâmica, cimento queimado | P1 |

**Registro de licenças · Sorveteiro** — `assets/sprites/npcs/sorveteiro/`, `assets/fx/sorveteiro/`, `assets/ui/sorveteiro/` e [fontes](../art_source/sorveteiro/). Codex (IA), pixel art original por código e adaptação do carrinho, personagens e protótipo do projeto. Licença do projeto. 2026-12-21.

### 3.2 Construções (fachadas, vistas de cima/frente)

**Registro de licenças · casa** — Geladeira, congelador, pote de feijão, ventilador e interações da casa. `art_source/casa`, `assets/fx/casa`, `assets/ui/casa`, `assets/sprites/props/casa`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.
| Asset | Detalhe | Prio |
|---|---|---|
| Casa da família | telhado de cerâmica, portão, grade, garagem simples | P0 |
| Mercearia / "venda" | toldo, placa pintada à mão, caixotes na frente | P0 |
| Casa do vizinho | muro com portão, quintal visível | P0 |
| [Natal de 2005](../art_source/natal/integracao.md) | 19 faixas de arte e gravação própria de Jingle Bells (James Lord Pierpont, domínio público), arranjo eletrônico por código, licença do projeto para arte e gravação, 21/12/2026 | P1 |
| Casa da avó | varanda, plantas, cadeira de balanço | P1 |
| Padaria | vitrine, placa | P1 |
| Lan house | placa neon, janela com monitores | P2 |
| Locadora | cartazes de filmes na vitrine | P2 |
| Escola | muro, portão, pátio | P2 |
| Campinho | terra, traves de madeira, alambrado | P2 |
| Praça | coreto/banco, canteiros | P2 |

**Registro de licenças · recreio** — Bichos, dez minigames e protótipo do primeiro dia. `art_source/recreio`, `assets/fx/recreio`, `assets/ui/recreio`, `assets/items/item_chinelo_gol.png`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.

### 3.3 Props de rua (o que dá cara de Brasil)

**Registro de licenças · bairro** — Cachorro no portão, vizinha varrendo, galinha, varal, luzes e carrinho de picolé. `art_source/bairro`, `assets/fx/bairro`, `assets/sprites/npcs/bairro`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.
| Asset | Prio |
|---|---|
| **Orelhão** (azul-turquesa/laranja, 2 versões) | P0 |
| Poste com fios e transformador | P0 |
| Muro com reboco descascado e pichação leve | P0 |
| Portão de ferro / grade | P0 |
| Cadeira de plástico (branca e colorida) + mesinha | P0 |
| Caixa de correio, hidrante, bueiro | P1 |
| Varal com roupas (2 variações) | P1 |
| Antena de TV no telhado, caixa d'água azul | P1 |
| Bandeirinhas de festa junina | P2 |
| Carrinho de pipoca / picolé | P2 |
| Bicicleta encostada, bola, chinelo largado | P1 |
| Placa "Vende-se", "Cuidado com o cão" | P1 |
| Latas de lixo, sacolas, sacos de entulho | P1 |

**Registro de licenças · bolso** — Mochila, moedas, guloseimas e caderno de férias. `art_source/bolso`, `assets/fx/bolso`, `assets/ui/bolso`, `assets/items/item_moeda_10.png`, `assets/items/item_moeda_50.png`, `assets/items/item_nota_cinco.png`, `assets/items/item_gude.png`, `assets/items/item_disco.png`, `assets/items/item_figurinha.png`, `assets/items/item_pedra.png`, `assets/items/item_chiclete.png`, `assets/items/item_pirulito.png`, `assets/items/item_geladinho.png`, `assets/items/item_pacoca.png`, `assets/items/item_salgadinho.png`, `assets/items/item_saquinho.png`, `assets/items/item_picole.png`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.

### 3.4 Vegetação
| Asset | Prio |
|---|---|
| Árvore (copa + tronco separados, para passar por cima do jogador) | P0 |
| Palmeira, coqueiro | P1 |
| Mangueira / goiabeira com frutas | P1 |
| Arbusto, cerca viva, flores (hibisco, margarida) | P1 |
| Vaso de planta (samambaia, espada-de-são-jorge) | P1 |
| Mato alto | P1 |

### Mobiliário da cozinha · registro de licenças

| Arquivo | Autor | Licença | Fonte | Desenho | Data |
|---|---|---|---|---|---|
| `assets/sprites/props/cadeiras/prop_cadeira_cafe_{esquerda,direita}.png` | Codex (IA por código) | do projeto | [Original editável](../art_source/cadeiras/cadeiras.ora) | Perfis em 18×27 para a mesa de café | 2026-12-21 |

### 3.5 Personagens

**Registro de licenças · familia** — Mãe, vó e Seu Zé em duas roupas, com caminhada, repouso e retratos. `art_source/familia`, `assets/sprites/npcs/familia`, `assets/ui/portraits/familia`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.
| Asset | Detalhe | Prio |
|---|---|---|
| Jogador | sprite base + andar 4 direções × 4 quadros | P0 |
| Chinelo quebrado (estado do jogador) | variação | P0 |
| Mãe | sprite + animação "chamando no portão" | P1 |
| Avó, vizinho, amigos (3) | sprite + andar | P1 |
| [Vizinha](../art_source/vizinha/previa.png) | [Prévia](../art_source/vizinha/vizinha.html) · [Camadas](../art_source/vizinha/vizinha.ora) · 24×40 em quatro direções, varrida, conversa e três expressões de 48×48. Arte original por código com IA (Codex), acervo e licença do projeto, 21/12/2026. | P1 |
| Cachorro do vizinho | andar + latir | P2 |
| [Turma de férias](../art_source/turma/turma.ora) | Arte original com o acervo do projeto · Codex (IA por código), licença do projeto, 21/12/2026 | P1 |
| Customização: olhos, cabelos (estilos × cores), roupas (3), tons de pele | camadas separadas | P3 |
| Retratos para diálogo | rosto 48×48 por personagem | P2 |

#### Registro de licenças da missão do chinelo

| Pacote | Origem | Licença | Data |
|---|---|---|---|
| `char_player_*_{sentar,consertar,comemorar}`, calçados quebrado e consertado | Codex (IA), poses originais por código sobre o jogador em camadas do PR #2 | do projeto, mesmas condições da referência do jogador | 2026-12-20 |
| Ícones `item_chinelo*` e `item_prego`, `ui_chinelo_consertado`, `ui_painel_recompensa`, `fx_brilho_conserto` | Codex (IA), desenho original em grade | do projeto | 2026-12-20 |
| [Editáveis e sequência](../art_source/conserto/) | Codex (IA), composição com a rua do PR #10 e a fonte do PR #12 | mesmas condições dos componentes | 2026-12-20 |

### 3.6 Itens e UI

#### Registro de licenças do orelhão

| Pacote | Autor | Licença | Fonte | Conteúdo | Data |
|---|---|---|---|---|---|
| `assets/ui/orelhao/`, `assets/items/item_cartao_telefonico.png` e [editáveis e prévia](../art_source/orelhao/) | Codex (IA), pixel art original por código | do projeto | Acervo do jogo, paleta Entardecer, fonte Varanda e rua do nível 1 | Teclado, concha, adesivos, seis cartões e estudo interativo offline | 2026-12-20 |

#### Lista de itens e interface

| Asset | Prio |
|---|---|
| Ícones: prego, cartão telefônico, moeda, chinelo | P0 |
| [Missões, energia e sacolinha](../art_source/missoes/missoes.ora) · `assets/ui/missoes/` e `assets/items/item_sacola_plastica.png` · Codex (IA por código), arte original, licença do projeto, 21/12/2026 | P1 |
| Relógio (HUD) | P0 |
| [Leitura na fase 1](../art_source/telas/telas.ora) | Codex (IA por código), licença do projeto, 21/12/2026 · P1 |
| Barra/indicador de paciência da mãe | P0 |
| [Recados e lembranças](../art_source/recados/recados.ora) | Codex (IA por código), licença do projeto, 21/12/2026 · P1 |
| Caixa de diálogo, prompt "E: interagir" | P0 |
| [Álbum de férias](../art_source/album/album.ora) | Codex (IA por código), licença do projeto, 21/12/2026 · P1 |
| Ícones: tubaína de saquinho, figurinhas, bolinha de gude, pipa, doces | P2 |
| [Confirmação de novo jogo](../art_source/confirmacao/confirmacao.ora) · `assets/ui/confirmacao/` · Codex (IA por código), arte original, licença do projeto, 21/12/2026 | P1 |
| Menu, inventário (grade) | P1 |
| Fonte pixel pt-BR (com acentos, licença OFL) | P0 |

#### Registro de licenças da interface de diálogo

| Pacote | Origem | Licença | Data |
|---|---|---|---|
| `assets/ui/ui_*.png` e `assets/fonts/varanda.*` | Codex (IA), ornamentos e fonte bitmap originais desenhados em grade, incluindo glifos pt-BR | do projeto | 2026-12-20 |
| `assets/ui/portraits/portrait_{mae,avo,vendeiro}.png` | [PixelLab](https://www.pixellab.ai/) Pro Flash (IA), na paleta Entardecer. IDs abaixo | termos PixelLab, conferir antes de publicar o jogo | 2026-12-20 |
| `art_source/dialogo/` | Editáveis e montagens com os elementos acima e artes dos PRs #2, #3, #5, #6 e #10 | mesmas condições dos componentes | 2026-12-20 |

- Mãe `0fbe9b3c-f3d3-5b7b-9162-1fad237ed55d`
- Avó `51190759-590f-5e66-a18e-9329e354d456`
- Vendeiro `56ef9390-6d0d-5682-9e37-166c29d5cf7f`

### 3.7 Efeitos

**Registro de licenças · garoa** — Barquinhos de papel, goteira, reflexos e roupa molhada. `art_source/garoa`, `assets/fx/garoa`, `assets/sprites/characters/player/outfit/garoa`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.
| Asset | Prio |
|---|---|
| Sombras (círculo suave sob personagens e objetos) | P0 |
| [Cinco brincadeiras](../art_source/brincar/brincar.ora) | Codex (IA por código), licença do projeto, 21/12/2026 · P1 |
| Poeira ao andar | P2 |
| [Pracinha, quarto, banheiro e janelas](../art_source/pracinha/pracinha.ora) | Codex (IA por código), arte e paleta do projeto, licença do projeto, 21/12/2026 · P1 |
| Chuva, respingos | P2 |
| [Varal, mangas e tênis](../art_source/varal/varal.ora) | Codex (IA por código), paleta e sprites do projeto, licença do projeto, 21/12/2026 · P1 |
| Filtro de luz do entardecer (shader/overlay) | P1 |
| [Lanche, moeda e bichinhos](../art_source/lanche/lanche.ora) | Codex (IA por código), arte e paleta do projeto, licença do projeto, 21/12/2026 · P1 |
| Balão de fala, exclamação, emoji (!) | P1 |

**Registro de licenças · lixo** — Saco de lixo, inventário, arremesso e lixeira vazia ou cheia. `art_source/lixo`, `assets/sprites/props/lixo`, `assets/sprites/characters/player/accessory/lixo`, `assets/fx/lixo`, `assets/items/item_saco_lixo.png`. Codex (IA), pixel art original por código e adaptação do acervo de Antes de Escurecer. Licença do projeto. 2026-12-20.

### 3.8 Áudio
| Asset | Prio |
|---|---|
| [Sons e rotinas da casa](../art_source/rotinas/rotinas.ora) | Codex (IA por código), licença do projeto, 21/12/2026 · P1 |
| Trilha: tarde calma (violão, melancólica) | P1 |
| Ambiente: cigarras, rua, rádio distante | P1 |
| SFX: passos, interação, moeda, orelhão, chamado da mãe | P1 |
| Trilhas de minigames, chuva | P2 |

### 3.9 Registro de licenças dos efeitos

**Chuva de verão e enxurrada** · 2026-12-20 · `assets/fx/chuva/` e `art_source/chuva/` · Efeitos originais por Codex (IA), licença do projeto. Prévia com o estudo de rua do #3 e jogador do #2.

## 4. Registro de licenças (obrigatório)

**Interior da casa com mãe e avó** · 2026-12-20 · `tileset_interior_casa`, `props/interior_casa`, `npc_mae_idle`, `npc_avo_idle` e `art_source/interior_casa`. Codex + IA, desenho original com referência [PixelLab](https://www.pixellab.ai/) Pro Flash 407708bd-b26f-5fcd-8e43-176a552d4a9a e jogador do PR #2. Licença do projeto para o desenho. Conferir termos das referências antes da publicação.

Todo asset de terceiros entra aqui **antes** de ser usado.

**Venda Sol com balcão, vendeiro e prateleiras** · 2026-12-20 · `tileset_interior_mercearia`, `props/interior_mercearia`, `npc_vendeiro_idle` e `art_source/interior_mercearia`. Desenho original por Codex (IA) na paleta Entardecer, licença do projeto. Prévia com jogador do PR #2.

| Arquivo/pack | Autor | Licença | Fonte (URL) | Alterações | Data |
|---|---|---|---|---|---|
| `assets/sprites/characters/player/*/char_player_*.png` (10), `art_source/jogador/` (2 ORA e prévias) | Codex + PixelLab/IA | termos do PixelLab para a referência, licença de publicação a confirmar | [PixelLab](https://www.pixellab.ai/) · Pro Flash · 6e174a27-382d-576c-8167-fa97547b6c67 | Redesenho em camadas, cores-chave, quatro vistas e caminhada original | 2026-12-20 |
| `assets/placeholder/tileset.png` | gerado por script (autoria do projeto) | do projeto | — | — | 2026-12 |
| `art_source/palette/entardecer.png` e `.gpl` | Codex (IA), seleção original de 48 cores por valores RGB | do projeto | criação própria, sem material externo | PNG e paleta editável | 2026-12-20 |

### Rua Entardecer

| Arquivo/pack | Autor | Licença | Fonte (URL) | Alterações | Data |
|---|---|---|---|---|---|
| `assets/tilesets/tileset_rua.{png,json}` e `art_source/rua/` | Codex + PixelLab/IA | autoria do projeto para o desenho, verificar termos das referências antes da publicação | [PixelLab](https://www.pixellab.ai/) Pro Flash 6821a345-1415-5d21-9a5d-b16fcc8befa1 e jogador do PR #2 | Arte original em grade, atlas, máscaras, estudo de fachadas e prévia | 2026-12-20 |

## 5. Estratégia de arte

### Registro de licenças das compras da vó

| Arquivo/pack | Autor | Licença | Fonte | Alterações | Data |
|---|---|---|---|---|---|
| `assets/ui/compras/`, `assets/items/item_{acucar,bala,cafe,lista_vo,margarina,moeda,pao_frances,sacola_compras,tubaina}.png` e [editáveis e protótipo](../art_source/compras/) | Codex (IA), pixel art original por código | do projeto | Acervo do jogo, paleta Entardecer, fonte Varanda, interiores e retratos | Balcão, lista, dinheiro fictício, produtos e dois finais | 2026-12-20 |

### Etapas

1. **Agora (placeholder):** tileset provisório do projeto.
2. **Próximo passo:** definir o caminho (pack CC0 como base, arte própria/IA com limpeza, ou artista contratado) e começar pelo kit **P0**.
3. **Regra:** a arte nunca bloqueia código. Props novos entram por cena (`.tscn`) reutilizável + registro aqui.

## 6. Registro de licenças por pacote

| Arquivo/pack | Autor | Licença | Fonte (URL) | Alterações | Data |
|---|---|---|---|---|---|
| `bld_*`, `props/rua/`, `veg_*`, `fx_shadow_*`, `art_source/rua_nivel_1/` | Codex (IA), pixel art original por código | do projeto | estudos próprios dos PRs #2 e #3 (referências PixelLab) | 29 PNGs, metadados e mapa de montagem | 2026-12-20 |
