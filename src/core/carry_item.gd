class_name CarryItem
extends Resource
## Como um item aparece com o personagem (dados; a arte definitiva troca só os arquivos).
## `sheet` é uma camada de sobreposição 96×128 (4 quadros × 4 direções, linhas baixo/esquerda/
## direita/cima, quadros de 24×32 com a âncora dos pés), com o item já desenhado na posição da mão
## em cada quadro do andar. Parado usa o quadro 0. `behind[i]` = nessa direção a camada fica
## ATRÁS do corpo (de costas); `arm_sheet` (opcional) é a camada do braço que arremessa o item.

@export var item_id: StringName = &""
@export var sheet: Texture2D
@export var behind: Array[bool] = [false, false, false, true]
## Braço do descarte: 4 quadros por direção (mesma grade). As cores de pele dela seguem a pele do jogador.
@export var arm_sheet: Texture2D
## Item pequeno sem camada própria (ex.: a sacolinha de compras): um sprite 10×12 ancorado no
## topo-centro, na mão da criança. `hands[i]` = onde fica a âncora (relativo aos pés) para baixo,
## esquerda, direita e cima; o sprite balança com o andar. Usado só se `sheet` for nulo.
@export var sprite: Texture2D
@export var hands: PackedVector2Array = PackedVector2Array([Vector2(-7, -12), Vector2(-2, -12), Vector2(2, -12), Vector2(-8, -12)])

## Voo do item (sprite 10×12 × 4 quadros girando) e item parado na mão (10×12, topo-centro).
@export var flight_sheet: Texture2D

func is_behind(facing: Vector2) -> bool:
	return behind[SpriteDirection.row_for(facing)]
