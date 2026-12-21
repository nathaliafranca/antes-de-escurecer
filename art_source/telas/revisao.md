# Revisão visual da fase 1

[Comparador local de 20 casos](telas.html) · [Camadas editáveis](telas.ora)

As capturas são da versão de engenharia 7d10ad4, das mesmas cenas após receber a arte em b9b7db8 e da seleção em abdcca2. A revisão foi feita no Godot 4.8 em 480×270 com persistência desativada. Foram simulados horários, conteúdo da mochila e telas de resultado para conferir a composição. Os testes de layout não validam pontuação, passagem de tempo real, áudio ou gravação. As imagens de proposta não representam mudanças já incorporadas à engenharia.

## Soneca e fim do dia

Na versão 557e584, a transição escura na camada 8 cobre o resumo na camada 3. No teste isolado, elevar DayEndScreen para 9 manteve o quarto escuro e o texto legível. Ocultar a instrução de deitar ao iniciar a soneca. Quando a criança já estiver dormindo, usar “[E] Acordar no dia seguinte”. Conferir também o encerramento das 18h antes de integrar a mudança.

A sequência simulada de troca de camiseta, soneca e despertar chegou ao dia 2 às 08h com a camiseta Pitanga e a fala sobre a soneca. A continuidade foi conferida na mesma sessão.

## Convites na rua

Na versão 7cf1529, às 15h simuladas, os diálogos de Bia e Dudu aparecem com seus retratos. O balão “Bora brincar?” encobre o início do pedido da mãe. Ocultar o convite flutuante enquanto o pedido estiver visível e preservar a conversa com cada amigo.

## Sala e recados

1. Em interiores, com HUD ativo, colocar o cartão em (7,228) e aplicar o mesmo deslocamento de 162 px ao título, à etapa e ao indicador de outras missões. Há 42 px abaixo da sala e do quarto. Em diálogo, loja e telas modais, esconder o conjunto para preservar as ações. Na rua manter a posição da versão atual.
2. No cochilo, a vó está em y 62 e o sofá em y 67. A ordem por Y coloca o sofá por cima dela. O teste usou um quadro de 40×24 da faixa de soneca da PR #70, base em (86,68) e deslocamento do desenho de (-20,-30). Assim a imagem mantém o topo em (66,38) e aparece sobre o sofá. Manter a colisão e a interação nos pontos originais, compensando os 6 px ou usando um nó visual à parte. Restaurar a âncora na troca de rotina. Testar também a posição da conversa, a frente do sofá e a passagem da criança.
3. O recado original começa em x 90 e fica atrás das barras até x 117. Durante o aviso, ocultar a fileira de itens e exibir ui_recado_mae em (121,1). Usar Varanda 12 centralizada no retângulo (148,4,300,32) com duas linhas. Ao terminar, restaurar os itens. Reservar a direita do rodapé para o contador durante o chamado, a esquerda para a missão e o meio para o prompt. Com prompt longo, preferir duas linhas ou uma etiqueta curta. Aguardar o fim do diálogo para exibir um novo chamado sem perder tempo de resposta.

## Minigames

- A função de texto usa deslocamento de 10 px para todos os tamanhos. Na fonte 24, o topo invade a moldura. Testei ui_titulo_brincadeira em (69,4), título com linha de base y 26 e instrução com linha de base y 42. O controle ui_controles em (60,250) usa linha de base y 263. ui_placar da PR #67 em (8,51). Preservar as informações dinâmicas, os tempos, as vidas, o combo e os recordes do jogo. Conferir mensagens longas na largura útil de 310 px.
- No gol, deixar a bola visível ao lado do pé e iniciar o arco na mesma posição. Na amarelinha testar casas a partir de y 97, passo 56, e criança em escala 1, base y 243. Na corrida alternar os rivais da PR #66. Para os caracteres ausentes da Varanda, usar a palavra Setas ou os ícones da PR #70.
- Para resultado usar ui_resultado_ferias em (100,104) e linha de base do título y 126. Reservar o rodapé para controles e manter o placar de resultado legível. Os exemplos são simulações estáticas da distribuição de elementos. Os dados reais vêm dos modelos.

## Inventário e escolha

- Troco e caderno confirmados no jogo. Aplicar [medidas da PR #70](../rotinas/revisao.md). As comparações usam exemplos de conteúdo, inclusive quantias diferentes.
- O desenho da tecla duplicada foi removido em abdcca2. Como refinamento opcional, usar ui_escolha_sem_legenda, desenhar [R] Girar uma vez em (86,222) com largura 96 e aceitar o clique em (86,216,96,22). A faixa ui_foco_escolha usa (282,63 + linha × 30) inclusive na linha 5, sem o contorno anterior. Testar as seis opções e teclado.
- Menu de confirmação, introdução, orelhão e preço do picolé ficaram legíveis nas amostras. Verificar a máscara da chuva quando a veneziana estiver fechada.

Os PNG de interface usam a paleta Entardecer. A prévia de captura preserva a renderização real do motor, com efeitos de luz e texto.
