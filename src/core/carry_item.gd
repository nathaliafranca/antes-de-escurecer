class_name CarryItem
extends Resource
## Como um item aparece na mão do personagem (dados; a arte definitiva troca só a textura).
## O sprite é ancorado no topo-centro (a alça); `hands[i]` é onde fica essa âncora, em pixels,
## relativo aos pés do personagem, para a direção i (0 baixo, 1 esquerda, 2 direita, 3 cima).
## `behind[i]` = o item é desenhado atrás do corpo naquela direção (ex.: de costas).

@export var item_id: StringName = &""
@export var texture: Texture2D
@export var hands: PackedVector2Array = PackedVector2Array([Vector2(-7, -12), Vector2(-2, -12), Vector2(2, -12), Vector2(-8, -12)])
@export var behind: Array[bool] = [false, false, false, true]

func hand_for(facing: Vector2) -> Vector2:
	return hands[SpriteDirection.row_for(facing)]

func is_behind(facing: Vector2) -> bool:
	return behind[SpriteDirection.row_for(facing)]
