# Natal de 2005

[Protótipo offline](natal.html) · [Prévia](previa.png) · [Camadas editáveis](natal.ora) · [Melodia](../../assets/audio/natal/pisca_de_dezembro.wav)

## O que experimentar

A primeira tela mostra um exemplo pronto. Abrir a caixa começa uma árvore nova. Encaixar os galhos e a copa, escolher enfeites, clicar para colocar, arrastar para mover e usar Remover para guardar. Desfazer recupera a montagem anterior. O botão das luzes alterna entre desligado, colorido e dourado. Ouvir o pisca-pisca liga o som original sob demanda.

A árvore da sala usa os mesmos enfeites. Na rua, visitar as três fachadas de dia e à noite. Na Venda Sol, selecionar produtos para ver o nome. Na lista, pegar as quantidades, escolher o sabor de gelatina e entregar o troco. O protótipo guarda a montagem e a sacola no armazenamento local quando disponível. Preços e quantidades servem para teste. Nada é gravado no save do jogo.

## Integração proposta

Referência de engenharia 7d88e17. As cenas da demonstração usam panoramas e prévias anteriores do projeto para testar escala e composição. Integrar os PNG transparentes individualmente sobre as cenas vivas, sem substituir o cenário ou a personalização da criança. Resolução de 480×270 e filtro nearest. Coordenadas abaixo pelo canto superior esquerdo. Os arquivos em assets/fx/natal usam o prefixo fx_ e têm JSON com quadros e dimensões. Converter a origem bottom_center ao instanciar. Faixas de variantes são selecionadas manualmente.

### Montagem e sala

- Pedido da mãe para buscar a caixa sobre o guarda-roupa e montar a árvore na sala. caixa_natal tem os estados fechada, aberta cheia e aberta vazia. Usar fundo_montagem no minigame e ampliar a árvore três vezes no editor. No mapa manter escala nativa de 64×88.
- Ordem de desenho local em (0,0) para arvore_montagem nos estágios suporte, ramos inferiores e árvore completa. Sobrepor festao opcional, enfeites de 12×12 pelo centro de cada escolha, pisca_arvore e estrela_topo em (23,0). Os nove tipos na ordem são bola vermelha, dourada, azul, prateada, verde, laço, algodão, estrela e bengala. Guardar coordenadas relativas, tipo, luz, fita e topo por save. Permitir editar sem repetir recompensas.
- Sala na prévia em (193,68), ou (129,28) em relação ao interior deslocado de (64,40). Conferir a circulação, a estante, as rotinas da família, o filtro de barro e a cozinha na versão integrada. Colisão somente no pé. A caixa vazia fica no tapete. Presentes em (190,134) para a prévia de fim de capítulo. No jogo, introduzi-los aos poucos. Panetone em (331,137) sobre a mesa fora das refeições. O adesivo de 32×32 é uma lembrança para o caderno. O limite de três enfeites e estrela da prévia é ilustrativo.
- Pisca_arvore e as três faixas externas usam quadro 0 apagado, 1 a 4 coloridos e 5 a 8 dourados a 4 fps. O refrão instrumental de Jingle Bells tem 15,36 segundos. Usar baixo volume e respeitar a configuração de áudio. Sequência de notas em melodia.json.

### Rua e Venda Sol

- No mapa, escadinha em (146,76). Noel de 24×32 em x 146. A 6 fps usar n = quadro % 32, y = 108 − 2 × min(n,32 − n), recorte n % 8. O enfeite sobe e desce sem bloquear a porta. Não há guirlanda. Conferir janela, entrada e interações da calçada.
- Pisca_casa em (64,86), pisca_venda em (304,87), pisca_vizinha em (576,85) e venda_estrelas em (304,56). Usar a iluminação existente, evitando escurecer as lâmpadas. A prévia usa uma simulação do anoitecer. Manter a rua brasileira de verão, sem neve.
- Gorro_seu_ze foi alinhado à pose frontal de 24×40, dois pixels acima da origem do sprite. Ocultar ou adaptar nas outras direções. A vitrine de produtos usa a faixa produtos_ceia de 12 quadros 16×16. Conferir a lista abaixo e depois panetone, chocotone, bombons e papel de presente.

### Compras para a mãe

Não misturar dinheiro da mãe, carteira pessoal e troco da vó. Exemplo da lista com orçamento de R$ 10,00 e preços fictícios em centavos.

| Quadro | Produto | Quantidade | Unitário |
|---|---|---:|---:|
| 0 | Leite condensado | 2 | 135 |
| 1 | Creme de leite | 1 | 110 |
| 2 | Gelatina de morango | 2 | 45 |
| 3 | Batata palha | 1 | 130 |
| 4 | Coco ralado | 1 | 85 |
| 5 | Refrigerante | 2 | 90 |
| 6 | Uva-passa | 1 | 75 |
| 7 | Gelatina de uva, substitui o quadro 2 | 2 | 45 |

A troca de sabor repõe as unidades anteriores sem custo duplicado. O total é R$ 9,40 e o troco é R$ 0,60. Riscar só após completar a quantidade. Usar a sacolinha existente. Testar interrupção, save, recarga, entrega única e escolha refletida na sobremesa futura.

## Escopo posterior

Esta rodada prepara a decoração e a compra. Confirmar com a Nath a progressão antes de fixar datas ou travar o calendário. Cartinha, amigo secreto, família ampliada, ceia, presentes jogáveis e viagem de Réveillon não estão implementados nesta entrega.


## Personagens e camadas

Usar os sprites ativos do jogo. As referências estáticas usam a família de NpcCatalog e uma combinação das camadas originais da criança. Nunca desenhar o elenco por cima de uma captura que já o contém. Manter o Seu Zé atrás do balcão, com rosto e avental visíveis, e a criança inteira fora do painel. O panetone fica sobre a mesa xadrez, com a cadeira do fundo atrás dela. A escadinha fica na parede, com os personagens da rua em primeiro plano.

Na prévia foram comparados os pixels da mãe, da vó, da criança e do rosto do Seu Zé nos nove estados de iluminação e da criança na rua nos 32 passos do Noel. Na integração, verificar também os deslocamentos, as poses de rotina, a abertura dos diálogos, os limites das colisões e a passagem em volta da árvore. Ocultar o gorro em poses sem encaixe.

## Crédito musical

Jingle Bells, de James Lord Pierpont (1822–1893). Refrão instrumental em arranjo eletrônico próprio para o pisca-pisca. Síntese direta das notas em melodia.json, sem amostras, letra ou gravações de terceiros. WAV mono PCM de 16 bits a 22.050 Hz. A composição original de 1857 está em domínio público no Brasil. Referências na [Biblioteca do Congresso](https://www.loc.gov/item/2023812429/), na [Boston University](https://www.bu.edu/articles/2016/jingle-bells-history) e nos artigos 41 e 96 da [Lei 9.610/1998](https://www.planalto.gov.br/ccivil_03/leis/l9610.htm).
