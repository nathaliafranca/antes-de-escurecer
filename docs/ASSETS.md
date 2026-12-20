# Lista de assets e direção de arte

> **Medidas, formatos, âncoras, camadas e nomes: ver [ART_GUIDELINES.md](ART_GUIDELINES.md) (fonte da verdade).** Este arquivo é a lista geral de assets e prioridades.

Resolução base **480×270**, tiles **16×16**, pixel art, visão top-down. Referência de vibe: cozy RPG (cenário denso, cores quentes) com **identidade brasileira de 2005**. As referências são só inspiração: **não usar nem copiar assets de outros jogos**.

## 1. Direção de arte

- **Hora do dia:** luz de fim de tarde (laranja, rosa, sombras longas e azuladas). O jogo é "antes de escurecer".
- **Paleta:** poucas cores por objeto (4 a 6), sombras em azul-arroxeado, nunca preto puro. Limite alvo: 32 a 48 cores no jogo todo.
- **Contorno:** contorno interno mais escuro que o preenchimento (não preto). Consistente em todos os assets.
- **Detalhe:** pequenos objetos contam a história (cadeira de plástico, varal, antena, mancha de umidade).
- **Camadas de render:** chão → sombras → objetos sólidos → personagens → copas/telhados que passam por cima do jogador → HUD.
- **Animação:** poucos quadros (andar: 4 por direção). Vegetação com leve balanço (2 quadros).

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

## 3. Lista de assets

Prioridade: **P0** MVP · **P1** logo após · **P2** depois · **P3** futuro.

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

### 3.2 Construções (fachadas, vistas de cima/frente)
| Asset | Detalhe | Prio |
|---|---|---|
| Casa da família | telhado de cerâmica, portão, grade, garagem simples | P0 |
| Mercearia / "venda" | toldo, placa pintada à mão, caixotes na frente | P0 |
| Casa do vizinho | muro com portão, quintal visível | P0 |
| Casa da avó | varanda, plantas, cadeira de balanço | P1 |
| Padaria | vitrine, placa | P1 |
| Lan house | placa neon, janela com monitores | P2 |
| Locadora | cartazes de filmes na vitrine | P2 |
| Escola | muro, portão, pátio | P2 |
| Campinho | terra, traves de madeira, alambrado | P2 |
| Praça | coreto/banco, canteiros | P2 |

### 3.3 Props de rua (o que dá cara de Brasil)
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

### 3.4 Vegetação
| Asset | Prio |
|---|---|
| Árvore (copa + tronco separados, para passar por cima do jogador) | P0 |
| Palmeira, coqueiro | P1 |
| Mangueira / goiabeira com frutas | P1 |
| Arbusto, cerca viva, flores (hibisco, margarida) | P1 |
| Vaso de planta (samambaia, espada-de-são-jorge) | P1 |
| Mato alto | P1 |

### 3.5 Personagens
| Asset | Detalhe | Prio |
|---|---|---|
| Jogador | sprite base + andar 4 direções × 4 quadros | P0 |
| Chinelo quebrado (estado do jogador) | variação | P0 |
| Mãe | sprite + animação "chamando no portão" | P1 |
| Avó, vizinho, amigos (3) | sprite + andar | P1 |
| Cachorro do vizinho | andar + latir | P2 |
| Customização: olhos, cabelos (estilos × cores), roupas (3), tons de pele | camadas separadas | P3 |
| Retratos para diálogo | rosto 48×48 por personagem | P2 |

### 3.6 Itens e UI
| Asset | Prio |
|---|---|
| Ícones: prego, cartão telefônico, moeda, chinelo | P0 |
| Relógio (HUD) | P0 |
| Barra/indicador de paciência da mãe | P0 |
| Caixa de diálogo, prompt "E: interagir" | P0 |
| Ícones: tubaína de saquinho, figurinhas, bolinha de gude, pipa, doces | P2 |
| Menu, inventário (grade) | P1 |
| Fonte pixel pt-BR (com acentos, licença OFL) | P0 |

##### Registro de licenças da interface de diálogo

| Pacote | Origem | Licença | Data |
|---|---|---|---|
| `assets/ui/ui_*.png` e `assets/fonts/varanda.*` | Codex (IA), ornamentos e fonte bitmap originais desenhados em grade, incluindo glifos pt-BR | do projeto | 2026-12-20 |
| `assets/ui/portraits/portrait_{mae,avo,vendeiro}.png` | [PixelLab](https://www.pixellab.ai/) Pro Flash (IA), na paleta Entardecer. IDs abaixo | termos PixelLab, conferir antes de publicar o jogo | 2026-12-20 |
| `art_source/dialogo/` | Editáveis e montagens com os elementos acima e artes dos PRs #2, #3, #5, #6 e #10 | mesmas condições dos componentes | 2026-12-20 |

- Mãe `0fbe9b3c-f3d3-5b7b-9162-1fad237ed55d`
- Avó `51190759-590f-5e66-a18e-9329e354d456`
- Vendeiro `56ef9390-6d0d-5682-9e37-166c29d5cf7f`

## 3.7 Efeitos
| Asset | Prio |
|---|---|
| Sombras (círculo suave sob personagens e objetos) | P0 |
| Poeira ao andar | P2 |
| Chuva, respingos | P2 |
| Filtro de luz do entardecer (shader/overlay) | P1 |
| Balão de fala, exclamação, emoji (!) | P1 |

### 3.8 Áudio
| Asset | Prio |
|---|---|
| Trilha: tarde calma (violão, melancólica) | P1 |
| Ambiente: cigarras, rua, rádio distante | P1 |
| SFX: passos, interação, moeda, orelhão, chamado da mãe | P1 |
| Trilhas de minigames, chuva | P2 |

## 4. Registro de licenças (obrigatório)

Todo asset de terceiros entra aqui **antes** de ser usado.

| Arquivo/pack | Autor | Licença | Fonte (URL) | Alterações | Data |
|---|---|---|---|---|---|
| `assets/placeholder/tileset.png` | gerado por script (autoria do projeto) | do projeto | — | — | 2026-12 |

## 5. Estratégia de arte

1. **Agora (placeholder):** tileset provisório do projeto.
2. **Próximo passo:** definir o caminho (pack CC0 como base, arte própria/IA com limpeza, ou artista contratado) e começar pelo kit **P0**.
3. **Regra:** a arte nunca bloqueia código. Props novos entram por cena (`.tscn`) reutilizável + registro aqui.
