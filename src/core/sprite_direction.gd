class_name SpriteDirection
extends RefCounted
## Linha do spritesheet para cada direção (contrato de arte): baixo, esquerda, direita, cima.

const DOWN := 0
const LEFT := 1
const RIGHT := 2
const UP := 3

static func row_for(facing: Vector2) -> int:
	if facing == Vector2.ZERO:
		return DOWN
	if absf(facing.x) > absf(facing.y):
		return RIGHT if facing.x > 0.0 else LEFT
	return DOWN if facing.y >= 0.0 else UP
