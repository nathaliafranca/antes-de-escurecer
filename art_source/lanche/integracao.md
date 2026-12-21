# Hora do lanche

[Protótipo offline](lanche.html) · [Camadas editáveis](lanche.ora) · [Ideias para depois](ideias.md)

## Montagem dos gestos

Em assets/sprites/characters/player/accessory/lanche, usar o prefixo char_player_lanche_. Cada gesto tem quatro quadros frontais de 24×32, origem na base central. O corpo_lanche é um quadro fixo. Usar a mesma posição e o mesmo filtro nearest em todas as camadas.

1. Guardar a direção e mostrar a criança de frente durante a ação. Trocar apenas a base pelo corpo_lanche sem braços, mantendo as camadas de olhos, camiseta, cabelo e calçado da aparência ativa em repouso frontal.
2. Desenhar por cima a faixa do gesto. Aplicar CharacterPalette.keys_for(&"skin") nas duas artes com as chaves de pele e a rampa de PlayerAppearance. Sem remapeamento as mãos ficam magenta.
3. Exibir uma vez a 6 fps. Depois de chiclete, tocar estouro uma vez a 10 fps. Restaurar o corpo original, a direção e o controle ao terminar ou interromper. O HTML repete os gestos em câmera mais lenta para inspeção.

## Eventos

- Quando Consumables.use retornar ok, usar o nome do item como sufixo para picole, chiclete, geladinho, pacoca, pirulito, salgadinho, manga e lanche (pão com mortadela). Garantir que a mochila não esconda o gesto. Não debitar outra unidade, duplicar a energia, o bônus ou a lembrança. Sem sucesso, manter a mensagem e não tocar o gesto.
- agua acompanha a ação válida de beber em casa. pao e achocolatado representam o café da manhã. Evitar mudar os itens do pedido da vó. moeda é uma comemoração de coleta, independente do consumo.
- Testar com várias aparências, camiseta molhada, chinelo quebrado, último item, repetição de teclas e interrupção por fim do dia.

## Bichinhos

Em assets/fx/lanche, cada faixa tem quatro quadros. Usar as dimensões e velocidades do JSON. O exemplo no HTML amplia um recorte do panorama da rua.

- fx_gato_preto cochila no muro, com os pés em (550,88) no recorte de referência. Acorda brevemente no terceiro quadro.
- fx_pardal pousa no fio. Ao se aproximar, trocar por fx_pardal_voo e mover para cima e longe da criança. Voltar ao poleiro quando estiver livre.
- fx_borboleta circula perto das flores. fx_pintinho acompanha a galinha existente com atraso e uma pequena diferença de fase entre os filhotes.
- Manter os bichinhos fora do caminho, sem colisão. Na chuva, recolher os pintinhos junto com a galinha e ocultar as borboletas. Conferir posições com os novos elementos da rua e o varal da vizinha.

O protótipo é visual. Os comportamentos ligados ao estado do jogo dependem da integração.
