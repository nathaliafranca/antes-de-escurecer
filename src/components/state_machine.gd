class_name StateMachine
extends Node
## Máquina de estados: os filhos são os estados (nós `State`). Só um fica ativo.

signal state_changed(previous: StringName, current: StringName)

@export var initial_state: NodePath

var current_state: State
var _states: Dictionary = {}

func _ready() -> void:
	for child in get_children():
		if child is State:
			_states[StringName(child.name)] = child
			child.transition_requested.connect(transition_to)
	if not initial_state.is_empty():
		current_state = get_node(initial_state)
		current_state.enter()

func _physics_process(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)

func transition_to(next_state: StringName) -> void:
	if not _states.has(next_state):
		push_error("Estado inexistente: %s" % next_state)
		return
	var previous := StringName(current_state.name) if current_state else &""
	if previous == next_state:
		return
	if current_state:
		current_state.exit()
	current_state = _states[next_state]
	current_state.enter()
	state_changed.emit(previous, next_state)
