class_name CharacterPalette
extends RefCounted
## Cores-chave do contrato de arte (docs/ART_GUIDELINES.md §6). Os PNGs das camadas usam estas
## cores; o jogo as troca pela rampa escolhida (PlayerAppearance).

const SKIN_KEYS := [Color("FFC0FF"), Color("FF80FF"), Color("C040C0"), Color("802080")]
const HAIR_KEYS := [Color("C0FFC0"), Color("60E060"), Color("30A030"), Color("106010")]
const EYE_KEYS := [Color("80FFFF"), Color("20A0A0")]

static func keys_for(ramp: StringName) -> PackedColorArray:
	match ramp:
		&"skin":
			return PackedColorArray(SKIN_KEYS)
		&"hair":
			return PackedColorArray(HAIR_KEYS)
		&"eyes":
			return PackedColorArray(EYE_KEYS)
	return PackedColorArray()
