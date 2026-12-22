class_name Memories
extends RefCounted
## Lembranças do caderno de férias: id do evento → título. Só aparecem as que a criança já viveu
## (nada de spoiler das futuras). Os eventos vêm de GameState.notebook_events.

const TITLES := {
	&"primeira_manha": "Café com a família",
	&"primeira_descoberta_cartao": "O primeiro cartão telefônico",
	&"primeiro_trote": "Meu primeiro trote",
	&"picole_de_limao": "Picolé de limão do sorveteiro",
	&"pote_de_feijao": "O pote do congelador",
	&"plantinha_da_vo": "A plantinha da vó",
	&"moeda_de_um_real": "A moeda de um real",
	&"brincadeira_gol": "Gol de chinelo no campinho",
	&"brincadeira_amarelinha": "Amarelinha até o céu",
	&"brincadeira_corrida": "Corrida até o poste",
	&"brincadeira_equilibrio": "Equilíbrio no meio-fio",
	&"brincadeira_pedrinha": "Chutar pedrinha",
	&"brincadeira_aviao": "Avião de papel",
	&"brincadeira_pocas": "Pular poças",
	&"brincadeira_bolha": "Plástico-bolha",
	&"brincadeira_sofa": "Bater perna no sofá",
	&"brincadeira_sabao": "Bolhas de sabão",
	&"album_pagina_1": "Álbum: página dos bichos do bairro",
	&"album_pagina_2": "Álbum: página da hora de brincar",
	&"album_pagina_3": "Álbum: página dos doces da venda",
	&"album_completo": "O álbum de férias completo!",
	&"brincadeira_pracinha": "Tarde na pracinha",
	&"natal_arvore": "A árvore de Natal da sala",
	&"natal_compras": "Compras da ceia com a mãe",
}

## Os títulos das lembranças já vividas, na ordem em que aconteceram.
static func unlocked(events: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for e in events:
		if TITLES.has(e):
			out.append(TITLES[e])
	return out
