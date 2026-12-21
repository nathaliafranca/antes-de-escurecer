# Pracinha, quarto e rotina

[Protótipo offline](pracinha.html) · [Camadas editáveis](pracinha.ora) · [Prévia](previa.png)

Referência de engenharia 2fe9b94. O HTML simula as interações, amplia recortes do mapa e usa amostras de itens e valores. Não altera o jogo nem salva progresso. Os 18 PNG em assets/fx/pracinha seguem escala nativa. As posições abaixo indicam o canto superior esquerdo, exceto quando indicado.

## Corrigir primeiro

1. GameState.start_summons e _on_time_changed agendam chamados sem conferir a área. Conferir também a missão das plantas e os avisos do fim do dia. Na casa, quarto e banheiro, não criar objetivo de voltar, balão nem contador. Se entrar durante um chamado, encerrar sem perda de paciência e encaminhar o assunto pessoalmente. Preservar o pedido da vó. Às 18h em casa, iniciar a rotina noturna e evitar a saída para brincar. Ao restaurar um save em interior, não ressuscitar o contador.
2. O quadrado branco relatado não foi reproduzido nas capturas disponíveis. Conferir no Godot as duas janelas da casa e a do quarto. Em WeatherView._RainGlass, testar manter referências fortes às três texturas fora de _draw, conferir importação, região e modulação. Animar fx_janela_48x28 e fx_janela_50x28 em (66,7) e (225,7) e fx_janela_48x38 em (105,8). Oito quadros a 8 fps. Estas faixas já incluem o fundo. Não acumular com o vidro anterior. Respeitar veneziana fechada e remover a camada ao secar ou mudar de área. Testar começar e terminar chuva em cada cômodo, entrar molhado e carregar durante chuva.
3. Em MorningController._build_bedroom, estante aponta para y 178 até 188, mas o chão termina em y 182. O baú também usa a borda inferior. Mudar o acesso para cima e laterais. Ajustar o bloco da cama que atualmente chega a y 162, muito além dos pés desenhados em y 123. Validar colisões com o tamanho real do jogador.

## Quarto

- Manter o fundo aprovado. Aplicar fx_piso_mesa em (12,142) e fx_piso_bau em (185,129) sobre os desenhos antigos e abaixo dos móveis. Conferir também a camada ui_detalhes_quarto para evitar duplicatas. Cadeira em (39,132), criança ao sentar em (41,126) no último quadro frontal de sentar, mesa em (24,152), papel em (30,141). Ordem de desenho conforme a lista. Aproximar por cima em torno de (54,130). Usar E para sentar e desenhar. Ao sair, devolver o controle em piso livre. Lápis, borracha e desenho no caderno, com persistência por save a cargo da engenharia.
- Baú em (186,132), 56×40, quatro quadros a 7 fps e manter o último enquanto aberto. Reservar a base sólida em y 149 a 172 e ativar acima, em torno de (214,141). Ordenar desenho pelos pés, sem deixar o jogador atravessar. Exibir a mola, a pipa e o pião como brinquedos para observar. Conservar o urso e carrinho já existentes se couberem. Proteger a saída à direita.
- Banheiro proposto em 192×136, centrado em (144,67). Pia e espelho à esquerda, vaso central e banho atrás da cortina à direita. Definir acesso, colisões e saída. Lavar o rosto, pentear e escovar pela manhã. Jantar, banho, escovação e oração antes de dormir. A oração e demais cuidados são sugestões de sequência, sem penalidade. Proteger a soneca diurna e salvar a etapa da rotina.

## Rua

O recorte do protótipo começa em (228,234). Retirar apenas prop_varal_0 em (380,348), seu desenho e colisão. Manter o varal da vizinha. Areia em (259,278), balanço em (265,276), escorregador em (358,276), gira-gira em (323,313). Verificar todos os acessos, galinhas, colecionáveis, bola e mangueiras na cena real. Propor interações por E com saída por Esc e evitar consumo contínuo de energia. Bia e Dudu ficam próximos e mantêm convites e diálogos. Recolher a turma na chuva. No HTML as animações repetem para inspeção.

Guarda-chuva amarelo de 40×40 alinhado à base dos pés, deslocado 8 px à esquerda e acima da origem de desenho da criança. Animar a 5 fps só quando está na rua e chove. Suspender em interiores e durante gestos que exigem as mãos. Conferir caminhada nas quatro direções e impedir conflito com itens equipados.

## Controles e progressão

- M abre a mochila, C o caderno. M estava atribuído às missões, por isso proponho J. Preservar L para a lista. Revisar tutoriais, menu, prompts e mensagens antigas de B e N. Teclas 1 a 9 e 0 escolhem os dez espaços da esquerda para a direita. A mesma tecla guarda. Mostrar o item na mão, sem gastar. Manter seleção pelo item, limpar ao remover a última unidade. Não equipar em diálogos, desenho, telefone, lojas, minigames ou outros modais. Testar mudanças de ambiente, quantidade e inventário vazio.
- Café obrigatório antes de sair todos os dias. A introdução e o estado diário precisam ser independentes. Hoje morning.reset aparece no início da partida e start_new_day chama _begin_day. Usar uma flag diária persistida e testar dia 2, soneca, continuar e troca de cômodo. Não repetir a história inicial.
- As duas barras usam ceili por célula. Desenhar o preenchimento parcial e mostrar o valor ao variar. Testar primeiro isso. A energia atual gasta 0,25/s andando e a água soma 8. Testar 72 ao acordar, café até 92, manter caminhada e acrescentar 3 a 5 pontos por brincadeira concluída, uma vez. Sem perda por menus. Comparar depois de 60 s andando e duas brincadeiras com custo 4. Resultado esperado de 69 antes de comer. Não esgotar em uma tarde tranquila.
- A paciência perde 5 por hora e uma tarefa pode devolver 20. Testar recuperação de 8 por tarefa, só uma vez, e perda apenas em tempo jogável e em chamados externos realmente ignorados. Exemplo sem penalidades, após quatro horas e uma tarefa, 88. Testar também dia sem tarefas, demora no retorno, chamados dentro de casa e fim de tarde. Os valores do HTML são exemplos de roteiro para visualizar as barras, não o cálculo real.
