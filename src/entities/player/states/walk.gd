extends State

func physics_update(delta: float) -> void:
	var direction: Vector2 = owner.read_direction()
	if direction == Vector2.ZERO:
		transition_requested.emit(&"Idle")
		return
	owner.move(direction)
	EventBus.player_walked.emit(delta)
