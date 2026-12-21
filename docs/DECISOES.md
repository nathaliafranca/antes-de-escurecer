# Registro de decisões

Formato: **Decisão** — por quê — consequência.

## 001 — Jogo leve e acessível (2026-12-20)
Cozy RPG estilo Stardew/Pokémon clássico, para qualquer pessoa. Build web (itch.io) + Windows, renderer Compatibility, controles mínimos, sem game over, acessibilidade desde o início.

## 002 — Stack
Godot 4.x, GDScript, Git/GitHub. Testes com GUT. Código em inglês, textos do jogo em pt-BR com chaves de tradução.

## 003 — Visual
Tiles 16x16, viewport 320x180, movimento suave em 4 direções (sem diagonal). Assets provisórios; packs só com licença CC0 verificada.

## 004 — Regras de negócio
Valores da paciência da mãe (e demais atributos) só são definidos na implementação do M4, com aprovação da autora.

## 005 — Versões
Godot 4.8 (winget) e GUT 9.6.1 (em addons/gut). Renderer Compatibility.

## 006 — Movimento em 4 direções
Na diagonal o personagem mantém o eixo anterior (padrão: vertical, pois começa virado para baixo). Evita zigue-zague entre eixos. Lógica pura em `MovementRules`.

## 007 — Mapa em texto
A rua é definida em `data/maps/rua_01.txt` (1 caractere = 1 tile) e montada por `Street` via `MapLayout` (lógica pura, testável). Tileset provisório gerado em `assets/placeholder/`. Trocar para pintura no editor do Godot fica para quando houver arte final.

## 008 — Resolução 480x270
Sobe de 320x180 para 480x270 (tiles 16x16) para comportar cenário mais denso. Mapa ampliado para 48x24 tiles. Lista de assets e direção de arte em `docs/ASSETS.md`.

## 009 — Interação (M3)
`Interactable` (Area2D, camada 2) + `InteractionDetector` no jogador escolhem o objeto mais próximo; `EventBus` (autoload) leva diálogo e alvo para HUD/DialogBox. Objetos definidos em `data/interactables/*.tres` e posicionados por letras minúsculas no mapa de texto. Jogador ganha o estado `Interacting`.

## 010 — Art Asset Contract
`docs/ART_GUIDELINES.md` v1.0 (proposta): frame de criança 24x32, âncora centro-base, camadas com palette swap, y-sort pela origem, sidecars .json. Nenhuma mudança visual aplicada no código ainda.

## 011 — M4: relógio, paciência e inventário
Lógica pura em `ClockModel`, `PatienceModel`, `Inventory`; estado global em autoloads `GameClock` e `GameState`; números em `data/config/balance.tres`. **Valores PROVISÓRIOS aguardando aprovação** (regra de negócio, ver decisão 004): dia 8h→19h em 420 s reais; paciência 0–100 começando em 100, caindo 5 por hora de jogo; barra amarela abaixo de 50 e vermelha abaixo de 25; inventário com 6 espaços. O relógio pausa durante diálogos. O dia termina às 19h ou com paciência zero; o fim de dia completo fica para o M6.

## 012 — M5: missão do chinelo
Regras puras em `ChineloQuest` (idle → broken → fixed), narração em `ChineloQuestController`, estado em `GameState.chinelo`. Pegar itens do chão é genérico (`InteractableData.give_item`). Mapa: dígito = objeto sobre grama. A cadeira de plástico (calçada) é onde se conserta. **Valores PROVISÓRIOS aguardando aprovação** (regra de negócio): chinelo arrebenta após 20 s andando (não há atividades ainda para ser o gatilho real) e a velocidade cai para 60% (40% mais lento). Em `data/config/balance.tres`.

## 013 — M6: fim de dia, aviso da mãe e build
O fim do dia mostra uma tela de resumo (`DaySummary`, lógica pura) e "dormir" começa o dia seguinte mantendo inventário e missões (`GameState.start_new_day`). A mãe avisa na tela, sem pausar, 30 min antes de escurecer e quando a paciência fica baixa (uma vez por dia). **Valor PROVISÓRIO aguardando aprovação:** `mother_call_minutes_before_end = 30`. Presets de exportação Web e Windows em `export_presets.cfg` (NÃO testados: faltam os export templates do Godot 4.8 na máquina).

## 014 — Exportação
Export templates do Godot 4.8 instalados (Web e Windows). O filtro de inclusão `data/maps/*.txt` é obrigatório: arquivos .txt não entram no pacote por padrão (sem ele o mapa some na build). Windows verificado rodando; Web exportada mas não confirmada em navegador real. Novos dados em formato não-recurso (txt/json) precisam entrar no `include_filter`.

## 015 — Colaboração entre agentes
Divisão: Codex + PixelLab produzem a arte; Claude Code faz engenharia e integração; a autora decide e faz o merge. Regras em `docs/COLABORACAO.md`, `CLAUDE.md` e `AGENTS.md`; validador de assets em `tools/validate_assets.py`; CI em `.github/workflows/ci.yml` (ainda não executado no GitHub).

## 016 — Regra absoluta de identidade
Nada sobe com e-mail corporativo/de trabalho. Hooks versionados em `tools/git-hooks/` (pre-commit, commit-msg, pre-push) + `tools/setup-git-guard.sh`; e-mails e termos proibidos ficam só na config local de cada clone. Regra também em `AGENTS.md`, `CLAUDE.md` e `docs/COLABORACAO.md` (sem nomes de empresa nem e-mails).

## 017 — M7: a mãe vira mecânica
Entrar em casa (`MotherController`), tarefa do lixo (`ChoreQuest`), chamado no portão (`MotherSummons` + `SummonsSchedule`) e água no fim da tarde com risco de a mãe segurar em casa (`HomeEntry`). Regras puras e testáveis; sorte injetável (`roll_provider`). **Valores PROVISÓRIOS aguardando aprovação** (todos em `data/config/balance.tres`): tarefa do lixo +20 de paciência; 2 chamados por dia entre 10h e 17h (mín. 2 h entre eles), 40 s para atender, +10 se atender e -15 se ignorar; a partir das 17:30, entrar em casa tem 15% de chance de a mãe segurar (sobe até 65% com paciência zerada). O dia só termina depois da fala da mãe (motivo `home`).

## 018 — Integração do jogador em camadas (PR #2) e paleta (PR #1)
O `ColorRect` provisório deu lugar a `PlayerVisual`: cinco camadas (body, footwear, outfit, eyes, hair_front) definidas em `data/character/player_default.tres`, âncora no centro-base do frame 24x32, quatro direções (baixo, esquerda, direita, cima) e ciclo de andar de 4 quadros a 8 FPS. **Troca de cores feita na CPU ao carregar (`PaletteSwap`), e não por shader**: é testável sem janela e não depende de espaço de cor do renderizador; custa 10 imagens pequenas no início. Isso diverge da frase "por shader" do item 7 da seção 12 de `ART_GUIDELINES.md` (a atualizar com a autora). O passo também desacelera com o chinelo arrebentado (mesmo multiplicador do movimento). Colisão dos pés agora 12x6 com base em y=0; câmera centrada no corpo. Importação padrão de texturas sem mipmaps e snap de pixel ligado em `project.godot`. Pendências de arte: chinelo arrebentado (só existe o chinelo normal) e sombra do personagem (`fx_shadow_s`).

## 019 — Terreno da rua (PR #3) integrado
O chão passa a usar o atlas `assets/tilesets/tileset_rua.png`. `tools/build_tileset.py` gera `data/tilesets/rua.tres` a partir do `tileset_rua.json` do Codex (rode de novo se o JSON ou o atlas mudarem; o CI confere com `--check`). `TerrainPlan` (lógica pura) aplica as regras do pedido: meio-fio norte/sul, rampa (variante 3) na frente da casa, caquinhos de x=20 a 28 na frente da venda, faixa tracejada única em x múltiplo de 3, remendos moderados, bueiros e borda de mata. A grama usa o terreno automático Match Corners and Sides (testado contra as máscaras do JSON, também para o asfalto). **Duas camadas:** `Ground` (chão, sem colisão) e `Structures` (mata da borda, prédios e árvores provisórios, com colisão); sob prédios e árvores há grama, para não aparecer borda de calçada ao redor deles. Escolhas determinísticas por célula (mesma rua em toda execução, salvo a variação de grama, sorteada pelo Godot). O fundo da árvore provisória ficou transparente. O tileset provisório antigo (`tileset.tres`) foi removido; o PNG segue como fonte 1 (prédio e árvore).

## 021 — Interiores com transição de cena (casa)
`AreaManager` troca a área com fade: a rua (chão, estruturas e objetos) sai da árvore e fica guardada com o estado dela, a sala `Interior` é montada e o jogador **é o mesmo nó** (reparentado para o y-sort da sala), então inventário, relógio, paciência, missões, HUD e diálogos seguem iguais. O relógio fica congelado durante o fade (`GameClock.frozen`). Ao voltar, o jogador reaparece onde estava na rua, perto da porta. Um novo dia sempre começa na rua, mesmo que o dia tenha acabado dentro de casa. **Dados:** `tools/build_interiors.py` gera `data/tilesets/interior_<sala>.tres` e `data/interiors/<sala>.json` a partir do `layout.json`, do atlas e dos sidecars do Codex; os textos provisórios ficam em `data/interiors/<sala>_texts.json`. As propostas de interação dos `layout.json` viram `Interactable` (ids `sala:chave`, sem colidir com os da rua). A lógica da mãe (M7) roda **uma vez por entrada** (`EventBus.area_entered`); dentro, conversar com ela só lembra ou reconhece a tarefa e **não sorteia a água de novo**. A avó conversa com falas provisórias que giram (não são regra de negócio). Paredes e saída (tapete) montadas a partir da área de piso do PR #5.

## 022 — Mercearia por dentro
A porta da mercearia (rua) passa a entrar na sala (`AreaManager.DOORS`). O balcão é sólido (footprint do Codex) com o vendedor atrás; a interação do balcão (id da proposta: `mercearia`) tem o id `mercearia:mercearia`, que não colide com o da porta (`mercearia`), então **não reabre o interior**, e usa o mesmo vendedor (`alias`). O diálogo que já existia na venda ("o dono está de olho no troco" + "(Compras: em breve.)") foi conservado como a primeira fala do vendedor. Nenhuma regra de compra foi criada (regra de negócio, depende da autora). A mãe e o chamado não interferem na mercearia. O orelhão passou a ser o objeto genérico dos testes de interação da rua.

## 023 — Caixa de diálogo com retratos (PR #12)
Cada fala agora tem **quem fala** (`DialogLine`): personagem conhecido (`data/dialog/speakers.json`: nome, identificação e retrato) ou narração/mensagem do sistema (painel simples, sem retrato). Uma mesma conversa mistura os dois (ex.: a mãe pede o lixo com retrato e "Você ganhou um saco de lixo." vem sem). Convenção para os textos já escritos: **entre aspas = fala do personagem**; o resto é narração. Diálogos antigos (`PackedStringArray`) seguem funcionando como narração. `EventBus.dialog_requested` aceita os dois formatos. Medidas e cores do PR #12; fonte Varanda (BMFont) em 12 px e 24 px para o nome. Texto quebrado por palavra e paginado em 2 linhas (`DialogPaginator`, lógica pura); o contador conta falas, não páginas. Digitação gradual (`Typewriter`, 40 caracteres/s): E ou Espaço completa o texto e, no toque seguinte, avança. **Valor PROVISÓRIO:** 40 caracteres por segundo (`GameSettings.dialog_chars_per_second`; 0 = instantâneo, base para uma opção de acessibilidade). Nos testes a digitação fica desligada (`tests/pre_run.gd`). A identificação "Em casa" da mãe e da avó e "Venda Sol" do vendedor são provisórias. (Desde a decisão 027 o vendedor se chama **Seu Zé**.)

## 024 — Cenário principal da rua (PR #10)
Os blocos `#` e as árvores isoladas do mapa em texto deixam de ser tiles provisórios (continuam sendo grama no chão): as fachadas definitivas, os postes, os fios, as pipas, as árvores (com copa), a bicicleta, o varal e os demais objetos vêm de `data/street/scenery.json`, gerado por `tools/build_street.py` a partir do `layout.json` e dos sidecars do Codex (o jogo não depende de `art_source`). **A rua inteira é y-sort** e o jogador é irmão dos sprites das entidades: dá para passar atrás das construções (colisão só nos 32 px de baixo) e das árvores (só o tronco colide; a copa fica acima do jogador). Camadas: `Decals` (z -2, acima do piso), entidades (y-sort), telhados (filhos da construção), `Overhead` (z 10, sem colisão: fios, pipas e copas). Os `Interactable` existentes ficam no centro indicado (`interaction_center`), só sem os retângulos provisórios. O prego some junto com a coleta (`Interactable.picked_up`). Sombras `fx_shadow_s/m/l` a 35% de opacidade, origem central. Ao entrar numa sala, todo o cenário sai da árvore e volta ao sair (`Street.detachable_nodes`). O orelhão e a cadeira são sólidos nos 6 px de cima da calçada: dá para passar pela faixa de baixo.

## 025 — Missão do chinelo (PR #18): sentar, consertar, comemorar e recompensa
Na cadeira da calçada o personagem **senta de verdade**: `ChairSequence` trava o controle (`Player.begin_cutscene`, estado `Cutscene`), esconde o HUD e retém o relógio; só o **visual** vai até a cadeira (base (88,149), +6 em pé e +3 sentado, linha "baixo"), o corpo fica numa posição segura. Sucesso (chinelo arrebentado + prego): sentar → consertar → `repair()` **uma única vez** → comemorar → tela de recompensa; sem prego ou sem avaria, senta e segue as falas, sem consumir nada nem premiar. Ao terminar tudo volta (controle, posição, HUD e direção); troca de dia cancela a cena. O calçado muda de arte conforme `ChineloQuest` (idle/broken/fixed) e o chinelo **continua visualmente consertado** depois (o reset de novo dia não desfaz a missão, como já era). Tempos e quadros vêm da `sequencia.json` do Codex, convertidos por `tools/build_player.py` em `data/character/player_default.tres` e `player_clips.tres` (o jogo não depende de `art_source`). **Recompensa reutilizável:** `RewardData` (.tres) + `RewardScreen` + `EventBus.reward_requested/reward_closed`; espera diálogo aberto, tem fila, retém o relógio e trava o jogador; qualquer missão cria um `RewardData` e emite o sinal. `GameClock` ganhou retenções por motivo (`hold`/`release_hold`). A troca de cores passou a percorrer bytes (35 imagens em vez de 10 no início). O ícone do prego (`item_prego`) entrou no inventário. **Pergunta aberta:** "durante aquele dia" — hoje o chinelo fica consertado também nos dias seguintes (missão concluída); se o chinelo deve voltar a ficar quebrável a cada dia, é uma regra nova.

## 026 — Missão do lixo refinada: saco na mão, jogar de verdade e continuidade
O saco de lixo tem ícone no inventário e **aparece na mão do personagem** (`CarryView`, irmão do `PlayerVisual`, então a roupa e a customização não mudam): um sprite ancorado na alça, com posição da mão por direção em `CarryItem` (.tres em `data/character/`, registrado em `CarryRegistry`); de costas o saco fica **atrás** do corpo, nas outras direções na frente; acompanha o balanço do andar e o inventário (por isso sobrevive à troca de área). A mesma estrutura serve para a sacola de compras. **Prompt dinâmico:** `InteractionRules` decide o que a lixeira oferece agora ("Jogar o lixo fora" só com a tarefa pedida e o saco; senão "Olhar a lixeira", com falas que não repetem em seguida, `LinePool`) e o HUD atualiza na hora (`chore.state_changed`, `inventory.changed`). **Jogar:** `TrashSequence` vira o personagem para a lixeira, trava o controle e o relógio, e o saco sai da mão num arco (~0,7 s; windup, voo, queda dentro). O saco só é gasto e a tarefa só vira "feita" no **pouso** (um ponto de confirmação); cancelar antes (novo dia) devolve tudo intacto; não dá para jogar duas vezes nem trocar de área no meio. Pede dois efeitos sonoros por `EventBus.sfx_requested` (`sfx_saco_plastico`, `sfx_lixeira_impacto`), ainda sem áudio. A mãe, ao saber: "Já jogou? Obrigada, meu bem." + "Agora vai brincar. Mas volta antes de escurecer, hein!", e não pede de novo. O HUD passou a listar objetivos de todas as missões (`ObjectiveList`). **Arte provisória** em `assets/placeholder/` (ícone e saco de mão); pedidos para o Codex em `docs/PEDIDOS_DE_ARTE.md`. Duração e arco da animação (0,7 s, pico de 10 px) são provisórios.

## 027 — O vendedor é o "Seu Zé"
Tudo que o jogador lê (nome na caixa de diálogo, prompts, falas, objetos da mercearia) passa a dizer **Seu Zé**; o id interno `vendeiro` (retrato, speaker, interação `mercearia:vendeiro`) não mudou, então nenhuma referência quebra. Personalidade: dono de venda de cidade pequena, simpático e brincalhão, falas curtas ("Ô, freguesia! O que vai levar hoje?", "Foi sua vó que mandou, né?", "Vai querer uma balinha também?", "Manda lembrança pra sua vó!"). Um teste garante que "vendedor" não aparece nos textos visíveis. Pendente: trotes do orelhão (PR #19, ainda não integrado) devem usar "Seu Zé" quando forem integrados.
