# Recados e lembranças

[Comparar as 17 composições](recados.html) · [Camadas editáveis](recados.ora)

Referência de engenharia ccc428b. Todas as posições usam o canto superior esquerdo em 480×270, inclusive as caixas de texto Varanda 12. Ao usar draw_string no Godot, somar a ascensão da fonte ao y. Usar escala inteira e filtro nearest. Os valores, tempos e fundos do protótipo ilustram a composição. Manter os dados e controles do jogo.

## Mãe

Substituir as duas frases soltas e o painel sugerido na PR #72 por ui_chamado em (122,4). Ocultar a fileira de itens enquanto o cartão estiver ativo. Retrato em (130,10) com 40×40, título em (179,10), segundos centralizados em (443,11). Para a fala usar 284 px em (179,26), entrelinha de 13 px e duas linhas. Centralizar verticalmente a linha única. No lanche, quebrar antes de “e comer”. Usar o mesmo cartão sem segundos para recados sem prazo. Não repetir o chamado em outro texto solto. Restaurar a barra de itens ao encerrar.

## Caderno

Usar ui_caderno_aberto em (16,9). Títulos em (42,26) e (262,26), em creme. Primeira linha em y 59 e passo de 15 px. À esquerda, estrela em x 33 e texto em x 50 com 168 px. Medir em pixels, quebrar por palavra e paginar por linhas, até dez por página. Levar o registro inteiro à página seguinte quando faltar espaço. As 21 lembranças de Memories ocupam três páginas na ordem de referência. O estado vazio usa duas linhas. À direita, começar em x 270 e alinhar valores à direita em x 446. Usar tinta azul escura e valores em vinho.

Usar ui_rodape_caderno em (16,232). Teclas em y 237 com altura 15 px. Setas e página em x 30 quando houver mais de uma página, E para álbum em x 296 e Esc para fechar em x 373. Manter os atalhos da engenharia.

## Introdução e quarto

Usar ui_abertura em (40,203), fala em (68,212) de até 357 px. As quatro falas cabem na Varanda 12. Reservar (54,235) para E e Continuar. Indicadores de 6 px em (385 + 11 × índice,240). Usar ui_pular em (394,5) e alinhar sua área clicável ao cartão.

No cenário jogável, trocar apenas a referência de ui_quarto_base por ui_quarto_bolinhas (480×270). Preservar o deslocamento existente, os detalhes da turma, as colisões e o cobertor da soneca. A abertura usa outro fundo.

## Fim do dia

Manter o resumo acima da transição escura conforme a PR #72. Desativar a indicação de deitar durante a soneca. Usar ui_noite em (57,20). As coordenadas a seguir são locais ao cartão.

Centralizar o conjunto do título em x 183, y 13. Desenhar ui_fim_do_dia, avançar 12 px após sua largura e usar um quadro de 18×27 de ui_dias por algarismo (0 a 9). Para quatro ou mais algarismos, usar Varanda 12 centralizada. Motivo em (183,56) centralizado, com quebra em até duas linhas a partir de y 50 se necessário.

Linhas em y 89, 125 e 163. Rótulos em x 58 e valores alinhados à direita em x 343. Os três ícones já estão na arte. Preencher dez segmentos de 9×8 em (187 + 11 × índice,91) conforme a paciência. No bolso reservar até 234 px. Se a lista exceder, paginar os itens por palavra dentro do mesmo espaço, com indicador de página e setas, mantendo todos os dados disponíveis. Centralizar a ação em (183,198) com E e texto adequado à causa. Conferir soneca, jantar, escurecer, perda de paciência e mochila cheia.
