# Plano do sistema climático

Status: **plano, sem código ainda.** Cobre a chuva de verão e a enxurrada entregues no PR #7 (Codex). As regras de gameplay dependem da autora; o que está marcado como **DECISÃO** não será inventado.

## 1. O que existe

Arte do PR #7 (`assets/fx/chuva/`), todos RGBA, **8 quadros em linha**, prévia a **10 FPS** com fundo mais frio para sugerir céu fechado:

| Efeito | PNG | Quadro | Uso pedido pelo Codex |
|---|---|---|---|
| `fx_chuva` | 1024×128 | 128×128 | repetido pela tela, **abaixo do HUD** |
| `fx_enxurrada` | 512×16 | 64×16 | repetido no asfalto em **y=160** e espelhado na vertical em **y=208**; fluxo para a direita |
| `fx_poca` | 384×16 | 48×16 | no chão, **abaixo das entidades** |
| `fx_respingo` | 128×8 | 16×8 | nas superfícies externas, com **fase alternada** |

Pedidos gerais do Codex: camadas **opcionais** na rua (sem recriar o mapa), efeitos **independentes**, nearest sem mipmaps, **preservar colisões e acesso às portas**, **ocultar nos interiores** e **manter o estado do tempo ao voltar**, testar chuva ligada/desligada, transições e legibilidade do HUD. "Brincadeira na água" e "reação da mãe" são mecânicas futuras, dependentes de regras da autora.

O que já existe no jogo e se encaixa: `GameClock` (tempo e pausa), `AreaManager` (rua ↔ interiores, `EventBus.area_changed`), `MotherSummons` (modelo de evento com janela de tempo), `SummonsSchedule` (sorteio de horários). O GDD já prevê o evento *Chuva e enxurrada*: ao chover, os amigos podem sair para brincar; a mãe aparece no portão de tempos em tempos; se flagrar o personagem na enxurrada, a paciência vai a zero.

## 2. Arquitetura proposta

Separação habitual: **regras puras** (testáveis sem janela) e **camada visual** que só reage.

### 2.1 Regras (puras)
- `WeatherModel` (`RefCounted`): estado (`clear` | `rain`) e **intensidade 0 a 1** (rampa de entrada e saída, para a chuva não "ligar" de repente). Sinal `changed(state, intensity)`. Avança com o tempo do jogo (`tick`), então **para quando o relógio para** (diálogo, transição) e continua igual ao voltar de um interior.
- `WeatherSchedule` (puro, como `SummonsSchedule`): decide **quando** chove no dia. A regra é **DECISÃO** da autora (ver §6). Entra por dados em `data/config/balance.tres`.
- Estado guardado em `GameState.weather` (vive entre áreas, entra no save quando existir).

### 2.2 Visual (só reage ao modelo)
Um nó `Weather` filho do `Street`, com camadas independentes, cada uma ligada a um interruptor do modelo (`rain_layer`, `runoff`, `puddles`, `splashes`):

| Camada | Como | Onde fica |
|---|---|---|
| Chuva | `TextureRect` em modo `TILE` com um `AtlasTexture` por quadro, trocado a 10 FPS; cobre os 480×270 (4×3 tiles de 128) | `CanvasLayer` **acima do mundo e abaixo do HUD** |
| Céu fechado | `CanvasModulate` frio, com a cor interpolada pela intensidade | mundo da rua |
| Enxurrada | tiras de 64×16 repetidas na largura da pista, em **y=160** e **y=208 espelhada** (derivados da faixa de asfalto do mapa, não fixos); animadas, fluxo para a direita | entre `Ground` e `Structures` |
| Poças | sprites 48×16 em posições planejadas (função pura do mapa, determinística); aparecem com a intensidade e **secam** depois da chuva | `Decals`, **abaixo** de objetos e do jogador |
| Respingos | pool pequeno de sprites 16×8, posições sorteadas na área visível, **fases desencontradas**; quantidade ∝ intensidade | `Decals` |

Ordem das `CanvasLayer` (a renumerar quando entrar): **mundo 0 → clima 1 → HUD 2 → diálogo 3 → fim de dia 4 → fade 20.** Hoje HUD=1, diálogo=2, fim de dia=3.

### 2.3 Regras de convivência
- **Interiores:** o `Weather` se esconde em `area_changed` (e o `CanvasModulate` desliga); o modelo **continua** contando. Ao voltar, mostra o estado atual, com a fase da animação retomada.
- **Colisão e portas:** nenhum efeito tem corpo físico nem `Area2D`; `mouse_filter` ignorado. Teste garante que as portas seguem interagíveis e que a colisão da rua não muda.
- **Legibilidade do HUD:** a chuva fica sob o HUD; opacidade máxima limitada (ex.: 0,7) e conferida em captura.
- **Pausa:** em diálogos o relógio para e o clima congela junto (a animação também, via `process_mode`).
- **Acessibilidade:** opção **"Reduzir efeitos"** (chuva mais rala, animação parada em um quadro, sem piscar). Mesmo princípio do relógio lento.
- **Web:** custo previsto baixo (1 textura em tile, ≤ 12 tiras, ≤ 40 respingos, sem shader). Medir na build web antes de ampliar.

## 3. Entrega em etapas (uma branch e um PR por etapa)

| Etapa | Entrega | Aceite |
|---|---|---|
| **C1 — Chuva visual** | `Weather` com a camada de chuva e o céu fechado, ligados por **tecla de teste** (só em desenvolvimento) | liga/desliga; some nos interiores e volta igual; HUD legível em captura; sem custo de colisão; GUT |
| **C2 — Enxurrada, poças e respingos** | as três camadas, posicionadas a partir do mapa | y=160/208 derivados do asfalto; poças sob as entidades; respingos com fases desencontradas; portas e colisões intactas; GUT |
| **C3 — Modelo e agenda** | `WeatherModel` + `WeatherSchedule` + estado em `GameState`, rampas de entrada/saída, relógio congela o clima | determinístico com semente; sobrevive às transições; novo dia reinicia; GUT |
| **C4 — Gameplay da chuva** | amigos, enxurrada brincável e mãe no portão | **só depois das regras da autora** (§6) |

C1 e C2 só têm visual e não criam regra de negócio.

## 4. Testes planejados (GUT)
- Modelo: rampa de intensidade, ligar/desligar, congela com o relógio, novo dia, sinais.
- Agenda: quantidade, janela, intervalo mínimo e determinismo com semente.
- Visual: animação em 10 FPS e volta ao quadro 0 depois do 8º; tiles cobrem a tela; enxurrada em y=160 e 208 espelhada, derivadas do mapa; poças abaixo das entidades (ordem das camadas); respingos com fases diferentes.
- Convivência: escondido nos interiores e de volta na rua, sem perder fase/estado; portas e colisões da rua iguais com a chuva ligada e desligada; ordem das `CanvasLayer` (clima abaixo do HUD); "Reduzir efeitos".
- Captura do jogo com chuva, como já fazemos, anexada ao PR.

## 5. Dependências e riscos
- **A rua ainda não tem y-sort** (depende da arte de fachadas e objetos do Codex). As poças usam uma camada fixa abaixo dos objetos; quando o y-sort chegar, revisar.
- **Cor do fim de dia:** o filtro frio da chuva e um futuro filtro de entardecer precisam compor (ordem e opacidade). Resolver quando o do entardecer existir.
- **Interiores:** janelas das salas hoje mostram sempre o dia aberto; com chuva isso pode destoar. Opcional (arte): variante fechada.
- **Áudio** (chuva, trovão distante) ainda não existe; deixar o gancho no modelo (`changed`).

## 6. DECISÕES para a autora (nada disto será assumido)

| # | Pergunta | Opções / minha sugestão |
|---|---|---|
| W1 | **Quando chove?** | a) sorteio por dia (chance e horário) · b) dia fixo do roteiro (ex.: dia 2 à tarde) · c) só por evento/missão. Sugestão: **a)**, 1 chuva de verão por dia com chance de ~30%, só à tarde |
| W2 | **Quanto dura?** | Sugestão: 90 s a 150 s reais (1/3 do dia), com rampa de 5 s |
| W3 | **Há mais de um tipo de tempo?** (garoa, temporal) | Sugestão: começar só com **um** (chuva de verão) |
| W4 | **A chuva muda o gameplay além do visual?** (velocidade, sujar a roupa, mais paciência da mãe) | Sugestão: **não** nas etapas C1 a C3 |
| W5 | **Evento "brincar na enxurrada"**: o que é "brincar", quantos amigos, quanto tempo a mãe leva para aparecer, o que acontece quando flagra? | GDD: flagrou = paciência a zero e o dia acaba. Preciso dos números e do gatilho |
| W6 | **O chamado da mãe e a água do fim da tarde** mudam quando chove? | Sugestão: iguais |
| W7 | **Reduzir efeitos** entra desde a C1? | Sugestão: **sim** (acessibilidade já é um pilar) |
| W8 | **Tecla de teste** (C1): pode existir só em desenvolvimento? | Sugestão: sim, desligada nas builds de publicação |

## 7. Próximo passo
Com o seu OK, **C1** (chuva visual com tecla de teste). Não depende das decisões W1 a W6.
