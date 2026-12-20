class_name State
extends Node
## Estado base da máquina de estados. Estados concretos sobrescrevem os métodos.

## Pedido de troca de estado, tratado pela StateMachine.
signal transition_requested(next_state: StringName)

func enter() -> void:
	pass

func exit() -> void:
	pass

func physics_update(_delta: float) -> void:
	pass
