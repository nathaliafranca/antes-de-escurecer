# Uma tarde no bairro

[Protótipo interativo](varal.html) · [Arte editável](varal.ora) · [Prévia](previa.png)

Composição baseada em 651549e e no panorama da rua. A prévia amplia recortes duas vezes para mostrar os detalhes. Usar as artes em escala nativa no jogo, com filtro nearest. PNG e JSON ficam em assets/fx/varal e assets/sprites/npcs/varal. Nas coordenadas de mapa abaixo, os pontos descritos como canto usam a origem superior esquerda.

## Varal

A vizinha varre em (650,148). A rotina atual usa outro varal em (76,12) e o cenário ainda tem o varal estático de base (380,348). Usar somente o varal da vizinha para esta sequência. Preservar o varal estático do quintal. Proposta de canto para o varal animado ao lado da casa vizinha em (503,110). Conferir a passagem, a bicicleta e a porta na cena final.

- Com tempo seco usar fx_bairro_varal já existente. Ao chover trocar por fx_varal_recolher, cinco estados manuais de 72×34 da direita para a esquerda. O quadro 4 mantém os postes e a corda. Manter esse quadro enquanto estiver molhado.
- Reutilizar npc_vizinha_walk para ir até a roupa, voltar à porta da casa e entrar. Sem vassoura durante o percurso. No protótipo são dois segundos até a primeira peça, quatro para recolher e pouco mais de três até entrar. Ajustar os três segundos atuais. Sincronizar posição do corpo e área de conversa e suspender o som da vassoura.
- npc_vizinha_recolher tem 32 quadros de 24×40 em uma faixa. Para a peça i de 0 a 3 usar quadros 8i até 8i+7 a 8 fps. Canto do quadro em (546 − 17i,106). No quarto quadro de cada grupo avançar o estado do varal para i+1. Fazer a vizinha caminhar entre as posições. Ao secar, retomar a rotina e o varal ao vento.

## Mangueiras

- Manter os cinco pontos e a lógica de MangoHarvest. Trocar a arte overhead de cada árvore, preservando base e z. fx_copa_verde, fx_copa_madura e fx_copa_vazia têm 32×48. Usar vazia também após a colheita. Retirar o par de ícones flutuantes e substituir a copa original que tem frutas pintadas. Usar fx_manga_madura e fx_manga_verde como ícones de 16×16.
- Tocar os seis quadros a 9 fps uma vez após uma coleta aceita. fx_galhos usa 36×48, mesma base da copa. Na criança voltada para cima, sobrepor fx_braco_colher e fx_manga_caindo em 24×32. Deslocar a criança e as duas camadas juntas para cima em 0, 2, 5, 3, 1, 0 px. Preservar a aparência escolhida e remapear o tom de pele do braço. No protótipo os pés estão 16 px abaixo da base. Ajustar a trajetória à posição real do jogador.
- Bloquear a repetição durante o gesto, manter uma única recompensa e só então mostrar a confirmação. Testar fruta verde, árvore vazia, mochila cheia e dia seguinte.

## Tênis

Usar uma instância de fx_tenis_no_fio de 32×32 com canto em (261,64), nó local em (16,2), sobre prop_fios_272_0 entre a casa e a Venda Sol. Oito quadros em loop, 4 fps na brisa e até 10 fps com vento. Sem colisão ou interação obrigatória.

O HTML simula os movimentos e o clima. Não grava progresso. Conferir no Godot o alinhamento com o mapa real, o caminho da vizinha e as camadas durante a chuva.
