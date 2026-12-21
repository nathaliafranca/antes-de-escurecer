# Revisão visual da fase 1

Referência de engenharia 8b10ec1 e controle do equilíbrio em c02511d. Resolução de 480×270 com fonte Varanda. Esta revisão por leitura do código, medição da fonte e composição de exemplos precisa de conferência no jogo integrado.

## Ajustes encontrados

- **Mochila.** Em PocketScreens, o texto do troco da vó com R$ 0,60 e o parêntese mede 168 px a partir de x 300. Termina em 468, enquanto o painel termina em 458. A [proposta](interface.png) reserva a esquerda para a carteira e a direita para o troco. O item 12 começa em y 230 e pode ocupar o espaço das instruções em y 238. Usar y 72 + 13 × índice, com rodapé em y 234 e mensagens longas paginadas.
- **Caderno.** A frase inicial tem 241 px a partir de x 50 e invade a coluna de coleção. Dividir em duas linhas. O título em tamanho 24 chega à espiral. Encurtei para “Minhas férias”. Mover a segunda coluna para x 267 e oferecer paginação quando houver mais de 10 lembranças. Reservar posição para o álbum.
- **Brincadeiras.** Varanda não contém a marca de conclusão nem as setas laterais dos controles. Usar os três quadros de ui_simbolos_brincar ou os nomes das teclas. Desenhar placar sobre fundo escuro e manter os números das casas livres durante o salto.
- **Quarto.** Sobrepor o relógio e o calendário depois da decoração. A janela usa a área local (105,8,48,38). A chuva deve seguir o mesmo estado salvo da rua, inclusive quando o jogador troca de ambiente.
- **Diálogo e reação.** As três expressões existentes são normal, séria e alegre. Usar a reação de sono só no cochilo, música durante o rádio, carinho nos agradecimentos e brilho para conquistas. Ocultar a reação assim que a fala terminar. A [folha de exemplos](interface.png) mostra combinações para inspeção.
- **Menu e HUD.** O aviso de 219 px cabe em 244 e “Apagar e recomeçar” mede 101 px no botão de 136. O título “Chinelo arrebentado!” ocupa exatamente os 104 px disponíveis. Evitar prefixo de seleção nesse campo. Manter M +n separado. O próximo passo dispõe de 138 px em duas linhas.

## Conferência na versão integrada

Testar Novo jogo e Continuar com progresso, introdução em duas linhas, diálogos com e sem retrato, escolhas perto da borda, inventário cheio, venda com troco e sem saldo, rádio e chuva simultâneos, resultados das cinco brincadeiras, resumo do dia e despertar. Verificar se música e efeitos respeitam a configuração de som e se as falas e os recordes vêm do estado real do jogo.

## Áudio

O arquivo [partituras.py](partituras.py) contém as melodias e a síntese original dos efeitos. Rodar a partir da raiz do projeto recria os WAV em assets/audio/bairro. Os cinco temas e a chuva usam repetição. A [prévia](rotinas.html) lê os arquivos pela estrutura relativa do projeto. Ajustar o volume por escuta no jogo, com atenção a rádio, panela e chiado da televisão.
