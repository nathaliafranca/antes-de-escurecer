# Revisão da fase 1 — o que existe, o que está fraco e o que melhorar antes de criar coisas novas

Escrita depois das rodadas 1 a 4. Números: ~123 scripts do jogo (~11 mil linhas), ~61 arquivos de teste (674 testes), 28 menções a "provisório/proposta" nas decisões. Nada abaixo é arte nova: é o que consertar, enxugar e aprofundar no que já existe.

## 1. Minigames (a maior fraqueza hoje)
**Diagnóstico.** Os dez jogos são uma única ação repetida ("aperta no momento certo"), sem tensão: acertou uma vez, acabou; errou, "Quase!" e nada acontece. Faltam **tentativas**, **pontuação**, **recorde**, **dificuldade que cresce**, **consequência** (erro com graça) e **recompensa**. A entrada é rara (os amigos só aparecem de 14h30 a 16h30, uma vez por dia) e a lista com dez opções diluiu tudo. Os cenários de arte cobrem só quatro dos dez.

**Proposta: cinco minigames, bem feitos, com o mesmo esqueleto.**
Esqueleto comum (`MinigameModel` por jogo + resultado único):
- **Rodadas e tentativas** (vidas), **pontos**, **estrelas (1 a 3)**, **recorde pessoal** salvo por jogo, **dificuldade progressiva** e tela de resultado ("Novo recorde!", estrelas, o que ganhou).
- **Recompensas:** estrelas dão figurinha de chiclete/moeda pequena/energia; recorde bate vira lembrança no caderno. Gastar energia e tempo continua.
- **Entrada:** além dos amigos no portão, o jogo se faz **no próprio cenário** (campinho, calçada, quintal) com uma interação "Jogar".

| # | Jogo | Regra nova |
|---|---|---|
| 1 | **Gol de chinelo** | 5 chutes. Mira (esquerda/direita) + **força** (barra que enche). A **bola voa em arco** com animação; gol no meio do chinelo vale 3, na trave 1. **Erro feio = "estoura o dedão"**: a criança pula de dor, o jogo acaba na hora e o dedão fica machucado (ver 1.1). Recorde = pontos em 5 chutes. |
| 2 | **Amarelinha** | 8 casas em ordem **contra o relógio**, com pedrinha para jogar na casa certa; erro volta ao 1 e custa tentativa (3). Recorde = menor tempo. |
| 3 | **Corrida até o poste** | Contra o amigo, **melhor de 3 corridas**; o amigo fica mais rápido a cada vitória. Recorde = menor tempo e vitórias seguidas. |
| 4 | **Equilíbrio no meio-fio** | Aguenta o máximo possível: a deriva **aumenta** com o tempo, 3 quedas. Recorde = segundos. |
| 5 | **Bolhas de sabão** | 30 s: sopra e estoura em **combo** (bolhas seguidas multiplicam), bolhas douradas valem mais. Recorde = pontos. |

Ficam **guardados para depois**: chutar pedrinha, avião de papel, pular poças (hoje já existe pulo real na chuva), plástico-bolha e bater perna no sofá.

### 1.1 Gol de chinelo e o dedão (decisão da Nath)
Erro feio → "ai, o dedão!" → pé machucado (estado `toe_hurt`): a criança **manca** (anda a 90%) e a mãe/vó comentam até passar **mertiolate** (interação com a vó ou o armário do banheiro; "arde, arde!"). Sem tratar, o machucado some só no dia seguinte. Pede **arte**: animação do dedão machucado, mertiolate (frasco) e o curativo.

### 1.2 Álbum de figurinhas (ideia da Nath)
Cada chiclete dá uma figurinha **aleatória** de um álbum (ex.: 24 figurinhas em 3 páginas); repetidas viram "para trocar". Pede **arte**: capa e páginas do álbum e as 24 figurinhas. Só depois dos minigames.

## 2. O que já existe e merece ajuste
1. **Pilha de PRs muito funda** (#23 a #60 empilhados sobre `eng/missao-chinelo`): o merge precisa seguir a ordem e qualquer conflito se propaga. **Recomendo consolidar** (um PR de "integração da fase 1" revisado por partes) antes de crescer mais.
2. **Save não guarda o relógio nem o dia**: recarregar volta às 8h do dia 1 (o calendário, a rotina da casa e as mangas dependem do dia). Precisa salvar `day`, hora e clima.
3. **Valores provisórios espalhados** (energia, preços, horários, moedas, chance de chuva): hoje estão em `balance.tres` e em constantes de scripts. **Centralizar tudo em `balance.tres`** e ter uma tela/arquivo de "ajuste fino" para a Nath testar.
4. **Rotina da casa e do bairro** (mãe cozinha, vó novela/soneca, vizinha, galinhas): são horários fixos. Falta variar por dia e reagir (ex.: chover na hora da novela).
5. **Compras da vó** repetem a mesma lista; precisa de **receitas por dia** com quantidades (o balcão hoje só aceita 1 de cada).
6. **Chamados da mãe** têm motivo, mas poucos textos; vão repetir em poucos dias. Falta um banco maior de falas por motivo.
7. **Energia:** o número de células e o gasto estão no jogo, mas **falta um mapa de recompensas coerente** (quanto cada comida dá) e uma tela de resumo no fim do dia (o que cansou, o que comeu).
8. **HUD:** barras alinhadas e cartão de missão corrigidos; ainda falta testar em outras resoluções (480×270 ampliado) e com a caixa de diálogo aberta.
9. **Sons:** todos provisórios por código (rádio, sininho, latido...). Definir uma lista de efeitos e pedir ao Codex/áudio.
10. **Textos:** ainda há muitas falas provisórias aguardando aprovação; vale uma passada de voz (pt-BR de interior, 2005) para uniformizar.
11. **Testes:** 674 testes levam ~5 min; alguns dependem de estado estático (cache de textos, `GameSettings`). Já houve vazamento entre testes (lambdas conectados no `EventBus`). Vale um helper de teste que limpa conexões e estado.
12. **Performance web:** não medimos a build web depois da chuva, do bairro e dos minigames (muitos `queue_redraw` por quadro). Medir antes de crescer.

## 3. Ordem sugerida
1. **Minigames (5) com métricas, tentativas e recorde**, mais o dedão/mertiolate no gol de chinelo.
2. Salvar dia, hora e clima.
3. Consolidar a pilha de PRs.
4. Compras por dia (receitas com quantidades) e mais falas dos chamados.
5. Só então: álbum de figurinhas, escolha de personagem, Natal, gato, cenários novos.
