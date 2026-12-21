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
}

## Os títulos das lembranças já vividas, na ordem em que aconteceram.
static func unlocked(events: Array[StringName]) -> Array[String]:
	var out: Array[String] = []
	for e in events:
		if TITLES.has(e):
			out.append(TITLES[e])
	return out
