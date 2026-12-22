# Pedidos de arte (engenharia → Codex)

Lista do que o jogo já usa com arte **provisória** (em `assets/placeholder/`) e o que o Codex precisa entregar. A troca é só de arquivo: o código e os `.tres` já apontam para os nomes abaixo; ao entregar a arte definitiva, mantenha o contrato de `docs/ART_GUIDELINES.md` (pixel art, sem filtro, fundo transparente) e avise a engenharia para trocar o caminho no `.tres`.

## Saco de lixo — entregue (PR #25) e integrado
Ícone, saco na mão (camada de sobreposição 96×128), braço do descarte, saco girando e lixeira vazia/cheia vieram do Codex e já estão no jogo. Para um item novo carregável (ex.: sacola de compras) o formato é o mesmo: camada 96×128 de sobreposição (4 quadros × 4 direções, item já na mão), ícone 16×16 e, se houver arremesso, o braço e o item girando.

## NPCs (mãe, vó, Seu Zé)
Ao refazer a arte, manter nomes e medidas, para entrar sem mudança de código:
- Sprites de adulto: quadro **24×40**, âncora centro-base, linhas baixo/esquerda/direita/cima, parado (24×160) e, se houver, andando (96×160).
- Retratos: **48×48**, um por personagem (mãe, vó, Seu Zé), mesmo enquadramento.
- Caminho: `assets/sprites/npcs/<nome>/npc_<nome>_idle.png` e `assets/ui/portraits/` conforme `docs/ASSETS.md`.

## Compras da Vó
| O quê | Hoje | Pedido |
|---|---|---|
| Ícone da nota de R$ 5 (inventário) | `assets/placeholder/item_nota_cinco.png` (provisório) | 16×16, nota de cinco reais (pode derivar de `ui_nota_cinco.png`) |
| Moedas no inventário | as duas usam `item_moeda.png` | 16×16 separados: moeda de 50 e de 10 centavos (derivar de `ui_moeda_50/10`) |
| Sacola de compras na mão | não aparece na mão (só ícone) | camada de sobreposição 96×128 como `char_player_saco_walk`; engenharia cria o `CarryItem` |
| Seu Zé, vó e mãe | arte atual | ver seção NPCs: nenhuma mudança de código ao trocar |

## Casa interativa
- **Foto da estante** (inspeção ampliada): hoje `assets/placeholder/ui_foto_estante.png` (recorte de 18×16 da prévia). Pedido: foto de aniversário (a criança dormindo antes do parabéns), ~48×40.
- **Canal "chiado" da TV** (imagem com interferência): um quadro extra em `fx_tv_casa` (22×12).
- **Sofá com a criança sentada**: hoje usa o clipe `sentar` da cadeira; se quiser pose própria de sofá, 4 quadros 24×32.

## Bairro ao entardecer
- **Luzes** (`fx_bairro_luzes`, 4 quadros): hoje só cobrem x 0 a 480; a rua tem 768 px. Faltam as janelas e os postes da parte direita (vizinho, postes em x 512 e 720).
- **Retrato da vizinha** (48×48 + expressões) e **sprite dos amigos** (hoje montados por código a partir da criança).
- **Pose da mãe no portão** (ver PR do chamado da mãe).

## Chamado da mãe no portão
- **Pose da mãe chamando** (mão em concha na boca ou na cintura), 4 quadros 24×40 voltada para a rua; hoje ela usa o quadro parado olhando para baixo.

## Pedidos novos da Nath (fase 1, rodada 2) — para o Codex
O código já tem os ganchos; falta a arte. Nada foi improvisado: o jogo usa os ícones provisórios indicados.

### Manga (design + animações)
- **Ícone da manga madura** 16×16 (`assets/items/item_manga.png`) e **manga verde** 16×16 (`item_manga_verde.png`).
- **Mangueira com fruta**: variantes **verde** e **madura** da copa das árvores grandes (os mesmos 5 locais; a cena já sabe quando cada uma amadurece: 11h, 12h30, 14h, 15h30 e 17h).
- **Animação de colher**: a criança estica o braço, a manga cai e é pega (4 a 6 quadros 24×32, quatro direções ou só a de cima) + um balançar rápido dos galhos.
- Hoje: a manga usa um quadrado de cor e a colheita é instantânea.

### Comer (animações)
- **Comer picolé, doces (pirulito, paçoca, chiclete, geladinho, salgadinho), manga, lanche e pão**: 4 quadros 24×32 por tipo (mão à boca, mordida, mastigar), sobrepondo o corpo; chiclete faz bola.
- Hoje: comer é instantâneo na mochila.

### Regador (estilo Stardew Valley)
- **Encher o regador na pia**: a criança segura o regador sob a torneira, água caindo e o nível subindo (6 quadros) + brilho de cheio.
- **Regar melhor**: inclinar o regador com um leve balanço do corpo, gotas em arco (não uma faixa), respingos no vaso, a folha da planta "levantando" e a terra escurecendo; 8 a 10 quadros. Verter hoje só tem 4 quadros virados para a esquerda.

### Moeda no chão (esconderijo)
- **Moeda pequena no mapa** (8×8, uma por valor: R$ 0,10, 0,50 e 1,00) + **brilho discreto** de 4 quadros. Hoje o jogo mostra o ícone de 16×16 só quando a criança chega perto.

### Próximo cenário: "a rua da frente"
Ver a proposta no chat/PR; precisamos da decisão da Nath antes de qualquer arte.

## Rodada 3 (Nath) — fila para o Codex (14h)
Feitos por mim por código, só para não travar (o Codex pode refinar/substituir): `item_manga.png` e `item_manga_verde.png`.
1. **Escolha de personagem (menina ou menino):** camadas de cabelo e roupa de menina (as quatro direções, parado e andando, mais os clipes) e o retrato; hoje só existe o menino.
2. **Natal brasileiro (a partir de 23/12):** árvore de Natal na sala, pisca-pisca nas janelas e na rua, enfeites na Venda Sol.
3. **Gato preto de rua:** parado, andando, deitado, comendo petisco, fazendo carinho (4 direções).
4. **Postes típicos do Brasil** (com transformador, fios e a lâmpada de rua) e os insetos como sprites (hoje são pontinhos por código).
5. **Retrato de aniversário:** melhorar o rosto da criança.
6. **Soneca da vó deitada/dormindo no sofá**, mãe mexendo a panela e vó vendo novela (hoje usam a pose sentada e a de costas).
7. **Roupas no varal sendo recolhidas** (animação da criança tirando as roupas) e **vizinha entrando em casa** (andando).
8. **Cenários novos:** campinho de terra com terreno baldio, locadora de DVD (interior), ponto de ônibus e praça com banco e orelhão.

## Gol de chinelo (minigame 1)
1. **Bola de futebol de rua** (8 a 10 px, com giro em 4 quadros) no lugar do quadradinho provisório.
2. **Criança chutando** (preparar, chutar) e **pulando de dor** segurando o pé (dedão machucado).
3. **Frasco de mertiolate** (ícone) e **curativo** no dedão; cena curta da vó passando o remédio, se possível.
4. **Estrelas** (cheia e vazia) e um selo de "Novo recorde!" para a tela de resultado.

## Amarelinha (minigame 2)
1. **Casas desenhadas no chão** (giz) com números 1 a 8, estado normal, feita e errada.
2. **Criança pulando num pé só** (pulo e aterrissagem) e **pedrinha** (ícone pequeno).

## Corrida até o poste (minigame 3)
1. **O amigo** como personagem jogável da corrida (correndo, de lado), diferente da criança; hoje é a criança com uma cor avermelhada.
2. **Poste de chegada** com fita ou faixa, e a criança tropeçando (queda curta).

## Equilíbrio no meio-fio (minigame 4)
1. **Criança de braços abertos** equilibrando (parada e balançando para os dois lados) e **caindo** (queda curta); hoje a imagem é a criança normal inclinada por código.
2. **Meio-fio** em perspectiva e um **vento visível** (folhas e papéis voando).

## Bolhas de sabão (minigame 5)
1. **Bolha dourada** (a normal já existe) e **estouro** (3 quadros), mais a **mira** (aro com ponto) no estilo do jogo.

## Sobras da integração das artes do Codex (fase 1)
1. **Mira das bolhas** (aro com ponto) e **estouro** na mesma linguagem das bolhas novas; hoje a mira é desenhada por código.
2. **Quarto:** o armário aberto não mostra a criança escolhendo; uma pose da criança de frente, de braços para a prateleira, ajudaria.
3. **Fotografia da família:** compor com a aparência escolhida (menina/menino, camiseta) nas três camisetas e dois cabelos novos; hoje usa a criança padrão.
4. **Roupa molhada** do cabelo novo (maria-chiquinha e franja) e a **cena de sentar/consertar** de cada camiseta: conferir no jogo, estão ligadas mas sem revisão de arte.
5. **Estrela do hub** (a lista de brincadeiras usa estrelas pequenas desenhadas por código) e selo "Novo recorde!".
6. **Reações** de "brilho" para conquistas (hoje só carinho, música e sono estão ligadas).

## Sobras da rodada de recados (PR #82)
1. **Teclas desenhadas** (Setas, E, Esc) como cartões de arte: hoje as teclas do caderno, da abertura e do fim do dia são retângulos dourados desenhados por código com texto da fonte.
2. **Estrela de lembrança** do caderno: hoje uma estrela de pixels por código (a do PR #82 aparece só na capa dos títulos).
3. **Selo e setas de página do bolso** no fim do dia (usam os ícones do PR #70).

## Sobras da rodada do varal (PR #84)
1. **Braço da colheita:** a faixa é um retângulo de braço sobreposto à criança; conferir com os três cabelos e as três camisetas (hoje só o tom de pele é remapeado).
2. **Vizinha recolhendo:** a faixa tem o corpo inteiro; a troca do corpo andando para a faixa acontece num único quadro (sem quadro de transição). Um quadro de "parar e olhar o varal" suavizaria.
3. **Volta do varal:** quando ela volta, as roupas aparecem de uma vez; uma animação de pendurar as quatro peças fecharia o ciclo.

## Sobras da rodada do lanche (PR #86): áudio e arte
**Sons que faltam** (hoje só há o estouro do chiclete com o som de bolha, o plim da moeda e o canto provisório do pardal): mastigar e lamber (picolé, geladinho, pirulito, paçoca, salgadinho, pão), o gole de água e de achocolatado, o crocante da manga, o ronronar do gato, o piado dos pintinhos e o bater de asas do pardal.
**Arte:** (1) as flores onde as borboletas rodam não têm lugar marcado no cenário: usei três pontos do gramado (346,256), (88,262) e (560,258); se houver flores desenhadas, me diga onde. (2) O gesto da moeda tem só quatro quadros; um quadro de "olhar a moeda" antes de levantá-la ajudaria. (3) O gato no muro tem 4 quadros de cochilo; um quadro de "acorda e olha para a criança" quando ela passa por perto daria vida.

## Natal de 2005 — pendências para o Codex
- Ícone de 16×16 da caixa de enfeites para a mochila (hoje um placeholder reduzido de `fx_caixa_natal`, em `assets/placeholder/item_caixa_natal.png`) e, se possível, a caixa na mão da criança (carry de 10×12).
- Vitrine de produtos de dezembro (panetone, chocotone, bombons, papel de presente) dentro da Venda Sol: a faixa `fx_produtos_ceia` já existe, falta o posicionamento nas prateleiras.
- Presentes: hoje aparecem em três recortes da mesma imagem; se quiserem, uma folha com os presentes separados.
- Conferir a posição dos pisca-piscas das fachadas à noite com a luz real do jogo (o protótipo usa uma simulação).

## Pracinha e guarda-chuva — pendências para o Codex
- `char_player_segurar_haste` nas poses de costas, esquerda e direita (hoje só a de frente; nas outras o guarda-chuva aparece sem a mão no cabo).
- Bia e Dudu sentados no balanço (para ocuparem o outro lugar com o relógio independente) e a turma se abrigando na chuva em pose própria.
- Conferir o encaixe da criança sentada no balanço, no escorregador e no gira-gira com o recorte final (hoje usa o último quadro de "sentar").

## Portas da casa — pendência para o Codex
- Porta do banheiro e porta do quarto na parede da esquerda da casa (8×34 cada, em (-1,107) e (-1,147) do interior). Hoje são placeholders de engenharia em `assets/placeholder/porta_*_casa.png`; a interação já existia, mas sem desenho.
