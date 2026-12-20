extends State

func enter() -> void:
	owner.stop()

func physics_update(_delta: float) -> void:
	if owner.read_direction() != Vector2.ZERO:
		transition_requested.emit(&"Walk")
