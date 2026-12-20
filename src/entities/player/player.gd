class_name Player
extends CharacterBody2D
## Personagem controlável. Anda em 4 direções; o comportamento vive nos estados.

@export var speed: float = 60.0

## Última direção em que o personagem andou (usada para desempate e, depois, animação).
var facing: Vector2 = Vector2.DOWN

## Lê a direção desejada (sem efeitos colaterais).
func read_direction() -> Vector2:
	var raw := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return MovementRules.cardinal(raw, facing)

func move(direction: Vector2) -> void:
	facing = direction
	velocity = direction * speed
	move_and_slide()

func stop() -> void:
	velocity = Vector2.ZERO
