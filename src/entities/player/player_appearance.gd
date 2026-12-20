class_name PlayerAppearance
extends Resource
## Aparência do jogador: camadas (de baixo para cima) e rampas de cor.
## Novas opções (cabelos, roupas, tons de pele) = novos arquivos .tres, sem mexer em código.

@export var layers: Array[CharacterLayer] = []
## Cores finais, na MESMA ordem das cores-chave (CharacterPalette).
@export var skin_ramp: PackedColorArray = PackedColorArray()
@export var hair_ramp: PackedColorArray = PackedColorArray()
@export var eye_ramp: PackedColorArray = PackedColorArray()

func targets_for(ramp: StringName) -> PackedColorArray:
	match ramp:
		&"skin":
			return skin_ramp
		&"hair":
			return hair_ramp
		&"eyes":
			return eye_ramp
	return PackedColorArray()
