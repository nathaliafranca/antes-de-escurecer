# Antes de Escurecer — Planejamento inicial

Status: **aguardando aprovação**. Nenhum código do jogo foi escrito.

---

## 1. Análise do contexto

- **Você**: experiência em IA, design de produto e conversação; iniciante em games. Eu explico cada decisão e o problema que ela resolve.
- **Jogo**: RPG cozy top-down, pixel art, Brasil rural/interior, férias de 2005. O coração é o **relógio + paciência da mãe**: o dia é um recurso finito que o jogador gasta.
- **Risco principal**: escopo. A lista de atividades é enorme. A defesa é um MVP minúsculo (1 rua, 1 missão) e uma arquitetura em que cada atividade nova é *dado + um pequeno script*, não uma reescrita.
- **Risco secundário**: arte. Resolvido com placeholders (retângulos coloridos / assets CC0), conforme seu pedido.
- **Fora do MVP, mas que a arquitetura não pode impedir**: customização de personagem, save, novos mapas, NPCs com IA.

---

## 2. Game Design Document (inicial)

### 2.1 Visão
Uma tarde livre e dois reais no bolso. O jogador administra o tempo de um dia de férias: cada escolha custa minutos, energia ou a paciência da mãe, e rende diversão, amizade ou dinheiro.

### 2.2 Pilares (viram critérios de decisão)
| Pilar | Pergunta de teste para qualquer feature |
|---|---|
| Nostalgia brasileira | Um brasileiro dos anos 2000 reconheceria isso? |
| Exploração | Existe algo para descobrir fora do caminho óbvio? |
| Humor cotidiano | Tem uma situação ou diálogo que arranca um sorriso? |
| Amizades | Isso muda a relação com alguém? |
| Liberdade de escolha | Há mais de uma forma de agir? |
| Consequências | O jogo lembra o que o jogador fez? |

### 2.3 Loop principal
```
Acordar → tarefa em casa (+paciência) → sair → explorar/brincar/interagir
   → eventos do dia (missões, chuva, bola no quintal…)
   → relógio avança / paciência cai
   → mãe chama OU escurece OU paciência = 0
   → entrar em casa → fim do dia → resumo → novo dia
```

### 2.4 Atributos
| Atributo | Faixa | Efeito (proposta, a validar) |
|---|---|---|
| Energia | 0–100 | Baixa → anda mais devagar, não joga bola |
| Fome / Sede | 0–100 | Altas → perde energia mais rápido; mãe pode usar como motivo de chamar |
| Diversão | 0–100 | Meta "emocional" do dia; alimenta o resumo final |
| Dinheiro | centavos (inteiro) | Compras na mercearia/lan house |
| Machucados | lista/estado | Dedão machucado → mancar |
| Amizades | por NPC, 0–100 | Desbloqueia interações |
| Inventário | lista de itens | Prego, cartão telefônico, moedas |
| Paciência da mãe | 0–100 | Zero → dia termina |

### 2.5 Paciência da mãe (regra central)
- **Sobe**: ajudar em tarefas, obedecer, cumprir horário.
- **Desce**: chegar sujo, ignorar chamado, brigar com amigo, fazer algo proibido.
- **Zero**: a mãe manda entrar; fim das brincadeiras do dia.
- **Entrar para beber água no fim da tarde**: a mãe pode não deixar sair de novo (probabilidade que depende de paciência e hora).
- **Imprevisibilidade**: o limiar de "mãe chama" tem uma pequena variação aleatória, mas sempre com **aviso prévio** (grito de longe) para parecer justo.
- **Princípio de design**: o jogador nunca deve perder o dia sem um sinal anterior (exceto no caso cômico e deliberado da enxurrada).

### 2.6 Eventos e missões (MVP e futuro)
| Evento | Fase |
|---|---|
| Chinelo arrebentado (prego → conserto) | **MVP** |
| Bola no quintal (pular vs. bater palma; 2ª vez no dia = não devolve) | Pós-MVP |
| Dedão machucado + antisséptico | Pós-MVP |
| Chuva e enxurrada | Pós-MVP |
| Pedido da avó | Pós-MVP |
| Videogame novo | Pós-MVP |
| Trote no orelhão | Pós-MVP (MVP só tem o orelhão como objeto interagível) |

### 2.7 Customização
Nome, gênero, tom de pele, olhos, cabelo (cor/estilo), 3 roupas. Estrutura em **camadas de sprite** (corpo, olhos, cabelo, roupa) com opções definidas em dados, para adicionar novas sem mexer em código. Fora do MVP.

---

## 3. Arquitetura técnica (MVP)

**Stack**: Godot 4.x, GDScript, Git/GitHub. Sem serviços pagos.

### 3.1 Conceitos que vamos usar (e por quê)
| Conceito | Problema que resolve | Onde |
|---|---|---|
| **Cenas e nós** (nativo do Godot) | Montar o jogo por blocos reaproveitáveis | Tudo |
| **Signals** | Quem causa um fato não precisa conhecer quem reage (o relógio avisa "bateu 18h" sem saber quem se importa) | Relógio, HUD, paciência |
| **Autoloads (singletons) enxutos** | Estado que vive entre cenas (relógio, estado do jogador) sem passar referência por todo lado | `GameState`, `GameClock`, `EventBus` |
| **Componentes** | Evitar herança profunda; "interagível" e "colisão" viram peças que se encaixam | `Interactable`, `InteractionDetector` |
| **Máquina de estados** | Personagem andando/parado/mancando/interagindo sem `if` espalhado | Player |
| **Resources (.tres) como dados** | Itens, missões e eventos definidos em arquivos editáveis, sem código | `data/` |
| **Testes automatizados** | Regras de negócio (paciência, relógio) não quebram em silêncio | GUT |

### 3.2 Regra de ouro: lógica separada de apresentação
Regras do jogo (paciência, relógio, inventário) ficam em classes puras (`RefCounted`/`Resource`), **sem depender de nós de tela**. Isso permite testá-las sem abrir o jogo. A cena só *mostra* e *reage*.

### 3.3 Autoloads (apenas 3 no MVP)
- `EventBus`: sinais globais (`day_ended`, `item_collected`, `quest_updated`…).
- `GameClock`: hora do jogo, velocidade, sinais `time_changed` / `day_ended`.
- `GameState`: guarda `PlayerStats` (paciência, energia…) e `Inventory`.

Evitamos mais autoloads: cada um é estado global, e global demais vira bagunça.

### 3.4 Missões no MVP
Uma missão = um `Resource` (`QuestData`) com passos simples. **Sem sistema genérico de missões ainda**: para uma só missão, um pequeno `QuestTracker` com 3 estados (`não iniciada → em andamento → concluída`) basta. Generalizamos quando a 2ª missão existir (evita abstração prematura).

---

## 4. Estrutura de diretórios

```
antes-de-escurecer/
├── project.godot
├── README.md
├── docs/
│   ├── PLANEJAMENTO.md        (este arquivo)
│   ├── DECISOES.md            (registro de decisões, estilo ADR curto)
│   └── ARQUITETURA.md
├── assets/
│   ├── placeholder/           (arte provisória)
│   ├── sprites/  tilesets/  audio/  fonts/
├── data/                      (Resources .tres: itens, missões, eventos)
│   ├── items/  quests/
├── src/
│   ├── autoload/              (EventBus, GameClock, GameState)
│   ├── core/                  (lógica pura: PlayerStats, Inventory, Clock)
│   ├── components/            (Interactable, InteractionDetector, StateMachine)
│   ├── entities/
│   │   ├── player/            (player.tscn, player.gd, estados)
│   │   └── npcs/
│   ├── world/                 (maps/, buildings/, props/)
│   ├── ui/                    (hud/, dialogs/)
│   └── quests/
├── tests/                     (espelha src/)
└── .gitignore                 (.godot/, exports)
```
Organização por **feature/tipo de responsabilidade**, com cena e script lado a lado.

---

## 5. Roadmap incremental

Cada marco termina com algo **jogável ou verificável**.

| Marco | Entrega | Aprendizado principal |
|---|---|---|
| **M0 — Fundação** | Repo, projeto Godot, estrutura, GUT rodando, README, DECISOES | Git, projeto Godot, testes |
| **M1 — Personagem controlável** | Quadrado andando em 4 direções numa cena vazia | Cenas, input, `CharacterBody2D`, state machine |
| **M2 — Mundo** | Rua com tilemap provisório, câmera, colisões | TileMap, câmera, colisão |
| **M3 — Interação** | Prédios (casa, mercearia, vizinho), orelhão, sistema de interação com prompt | Componentes, signals |
| **M4 — Sistemas de estado** | Relógio, paciência da mãe (+HUD), inventário simples | Autoloads, lógica pura, testes |
| **M5 — Missão do chinelo** | Prego no mapa → coleta → conserto; velocidade reduzida com chinelo quebrado | Resources, integração |
| **M6 — Polimento do MVP** | Fim de dia básico (mãe chama), balanceamento, build | Exportação |
| **Pós-MVP** | Save, customização, eventos, minigames, depois IA | — |

---

## 6. Backlog priorizado

**P0 — MVP (nessa ordem)**
1. Projeto Godot + estrutura + GUT + Git
2. Personagem 4 direções (state machine mínima: idle/walk)
3. Mapa de rua provisório + colisão
4. Câmera que segue o jogador, limitada ao mapa
5. Componente de interação + prompt "E: interagir"
6. Casa da família, mercearia, casa do vizinho, orelhão (placeholders interagíveis)
7. Inventário simples (adicionar/remover/listar) + UI
8. Relógio do jogo + HUD
9. Paciência da mãe (lógica + HUD + gatilho de fim de dia)
10. Missão do chinelo (estado do chinelo, prego, conserto, penalidade de velocidade)

**P1 — logo após o MVP**: save/load, resumo do dia, entrar em casa/novo dia, atributos de energia/fome/sede/dinheiro, diálogos básicos, áudio.
**P2**: bola no quintal, dedão, pedido da avó, chuva, mãe "não deixa sair".
**P3**: criação de personagem, minigames (gude, figurinhas), lan house, locadora, festa junina.
**P4 (experimental)**: NPCs com IA, memória, rotinas, narrativas emergentes.

---

## 7. Dependências e decisões a tomar

### Decisões que preciso de você
| # | Decisão | Minha recomendação |
|---|---|---|
| D1 | Versão do Godot | Última **4.x estável** (confirme se já tem instalado) |
| D2 | Framework de testes | **GUT** (maduro, boa documentação) vs. gdUnit4 |
| D3 | Tamanho de tile / resolução | **16×16**, viewport 480×270 escalado (look pixel art clássico, fácil de produzir) |
| D4 | Idioma do código | Código/identificadores em **inglês**, textos do jogo em **pt-BR** com chaves de tradução desde o início |
| D5 | Assets provisórios | Formas coloridas feitas por mim no início; depois pack **CC0** (ex.: Kenney), checando licença |
| D6 | Duração de um dia | Proposta: 1 dia ≈ **8–10 min reais** (de 8h a 19h do jogo) |
| D7 | Valores iniciais da paciência | Proposta: começa em 100; só definimos números ao implementar M4, **consultando você** (é regra de negócio) |
| D8 | Controles | Setas/WASD + **E** interagir; gamepad depois |
| D9 | Repositório | Nome e visibilidade no GitHub; licença do código |
| D10 | Plataforma-alvo | Desktop (Windows) primeiro; web depois, se quiser |

### Dependências externas
- Godot instalado, Git instalado, conta GitHub (não verifiquei o que existe na sua máquina).
- Nenhum serviço pago necessário.

### Riscos
- **Escopo crescer** → regra: nada entra sem ir ao backlog e ser priorizado.
- **Autoloads virarem lixeira** → máximo 3 no MVP.
- **Abstração cedo demais** → sistemas genéricos só na 2ª ocorrência real.

---

## 8. Plano: primeiro personagem controlável (M0 + M1)

### O que vamos construir
Um quadrado colorido (placeholder) que anda em 4 direções numa cena vazia, com estrutura pronta para crescer.

### Passos
1. **M0**: `git init`, criar projeto Godot, pastas do item 4, `.gitignore`, instalar GUT, primeiro teste trivial passando, README.
2. Criar `Player` como `CharacterBody2D` com sprite placeholder e `CollisionShape2D`.
3. Mapear ações no Input Map (`move_up/down/left/right`) em vez de teclas fixas (resolve: trocar controles sem mexer em código).
4. Movimento em 4 direções (sem diagonal, para o visual de pixel art clássico; **decisão D11**: 4 direções estritas ou 8 com diagonal?).
5. `StateMachine` mínima com estados `Idle` e `Walk` (já prepara para `Limping`, `Interacting`).
6. Cena de teste `test_world.tscn` com o jogador.
7. Teste automatizado: lógica de direção/velocidade como função pura (ex.: `direction_from_input(vector) → Vector2`).
8. Registrar decisões em `docs/DECISOES.md`.

### Critérios de aceitação
- [ ] Projeto abre no Godot sem erros ou avisos.
- [ ] Personagem se move nas 4 direções com as setas e WASD.
- [ ] Para imediatamente ao soltar a tecla.
- [ ] Velocidade é constante e configurável (variável exportada).
- [ ] Não atravessa um bloco sólido de teste.
- [ ] Os testes automatizados passam em linha de comando.
- [ ] Estados `Idle`/`Walk` alternam corretamente.
- [ ] Commit inicial no Git com estrutura limpa.

### Arquivos previstos
`project.godot`, `.gitignore`, `README.md`, `docs/DECISOES.md`, `src/entities/player/player.tscn`, `player.gd`, `src/components/state_machine.gd`, `src/entities/player/states/{idle,walk}.gd`, `src/world/test_world.tscn`, `tests/…`.

---

## 8.1 Ajuste de direção: jogo leve e para qualquer pessoa

Referências: Stardew Valley e Pokémon clássico. Cozy RPG, acessível, sem estresse.

Efeitos nas decisões:
- **Plataforma (D10)**: build **Web (navegador)**, hospedado de graça no itch.io, mais Windows. Exige o renderer *Compatibility* do Godot e poucos recursos pesados. Mobile (touch) fica como possibilidade futura.
- **Controles (D8)**: poucos botões. Mover + 1 botão de ação + 1 de menu. Setas/WASD, gamepad e, depois, touch.
- **Visual (D3)**: tiles 16×16, viewport pequeno (320×180), pixel art limpo e legível.
- **Movimento (D11)**: movimento suave travado em 4 direções, sem diagonal. Dá a sensação simples de Pokémon sem a complexidade de uma grade rígida.
- **Sem game over**: a paciência da mãe zerada encerra o dia de forma leve e cômica, nunca "perde o jogo". Nada punitivo.
- **Acessibilidade desde o início**: opção de relógio mais lento/pausado, texto grande, paleta amigável a daltonismo, sem flashes, textos curtos.
- **Idioma**: pt-BR primeiro, com chaves de tradução para inglês depois.
- **Dia mais curto (D6)**: 6–8 min reais, para sessões rápidas.
- **Save automático** no fim de cada dia (entra cedo no backlog P1).

## 9. Próximo passo
Aprovação deste plano + respostas às decisões D1–D11 (ou "use suas recomendações").

## Diretrizes aprovadas para funcionalidades futuras (registro, sem implementação)
Decididas pela autora; nenhum sistema novo de grande porte foi criado por elas.
- **Mochila = o próprio inventário** (hoje 8 espaços, provisório).
- **Moedas acumulativas** e **dinheiro sempre em centavos** (já é assim em `Money` e nas compras).
- **Objetos colecionáveis** virão depois.
- **Minigames têm cenários próprios** (a chuva e o portão já deixam ganchos: "brincar com os amigos: em breve").
- A **mercearia venderá guloseimas** (a bala escondida do caixa é o primeiro passo).
- **Caderno de férias** com memórias desbloqueáveis (a descoberta do feijão, o barquinho e as compras são candidatas).
- **Tela inicial interativa** e **introdução narrativa**, no **primeiro dia de férias** da criança.
O Codex produz as propostas visuais correspondentes.

## Ideias anotadas pela autora (ainda não implementadas)
- **Sistema de pausa pela tecla P.** Verificado em 22/12/2026: **não existe** pausa por tecla. Hoje o relógio só para dentro de diálogos, menus (mochila, caderno, lista, minigames) e cenas (`GameClock.hold`); a tecla P não está atribuída a nada. Para fazer: ação de entrada `pausar` (P), tela de pausa com "Continuar", "Configurações" (som e velocidade do texto) e "Voltar ao título"; congelar o relógio, o clima, a chuva e os personagens da rua (`process_mode`) e abaixar a música; não abrir durante diálogos, cartões de missão, minigames, cenas ou o fim do dia; P de novo ou Esc fecha; no navegador, pausar também quando a aba perde o foco. Antes de começar, confirmar com a autora o que a tela de pausa mostra.
- **Comer direto do item na mão.** Verificado em 22/12/2026: hoje o item escolhido nas teclas 1–9 só aparece na mão da criança (`HandController`), e comer exige abrir a mochila (M) e usar o item lá (`PocketScreens.use_selected`). Para fazer: com um item de comer na mão, apertar **E** come na hora, sem passar pela mochila, com o mesmo efeito de hoje (energia, bônus, lembrança, gesto de comer e item gasto uma vez). Pontos a decidir antes: o E já interage com objetos e pessoas (a interação perto de algo continua valendo primeiro, e comer só quando não houver nada para interagir? ou outra tecla?); não comer em diálogos, menus, cenas, minigames e telas modais; o que acontece quando acaba a última unidade (a mão esvazia, como já ocorre); itens que não são de comer continuam só na mão.
- **Jogar no navegador do celular (toque, sem teclado).** Verificado em 22/12/2026: tudo hoje usa teclado (setas ou WASD, E, Esc, M, C, J, L, 1–9, Enter, Tab, Z, R...) e alguns minigames e telas aceitam o mouse. A demo no navegador já abre no celular, mas não dá para jogar de fato. Para pensar com a autora antes de implementar: controle de andar na tela (direcional virtual ou arrastar), botão de interagir (o E), botão de voltar/fechar (o Esc) e botões de acesso a mochila, caderno, missões e lista (M, C, J, L); a escolha do item na mão (1–9) por toque na barra de itens do topo, que já existe; menus, diálogos e telas (caderno, compras, árvore, desenho, álbum) respondendo a toque direto, no tamanho de um dedo (os alvos de hoje são pequenos); minigames que usam teclas (setas, E) precisam de alternativa por toque; tela inteira e orientação horizontal, com aviso para girar o aparelho; botões que só aparecem quando há toque (e não atrapalham no computador); o jogo pausar quando a aba perde o foco. O Codex pode propor a arte dos botões virtuais.
