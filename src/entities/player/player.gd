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
	velocity = direction * speed * GameState.chinelo.speed_multiplier()
	move_and_slide()

func stop() -> void:
	velocity = Vector2.ZERO

@onready var _detector: InteractionDetector = $InteractionDetector
@onready var _state_machine: StateMachine = $StateMachine
@onready var visual: PlayerVisual = $Visual

func _ready() -> void:
	EventBus.dialog_requested.connect(_on_dialog_requested)
	EventBus.dialog_finished.connect(_on_dialog_finished)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.day_started.connect(_on_day_started)

func _process(delta: float) -> void:
	# O visual só acompanha o estado: andando = Walk; parado, falando ou fim do dia = idle.
	visual.set_pose(_state_machine.current_state.name == &"Walk", facing)
	# Com o chinelo arrebentado o passo também fica mais lento (mesmo multiplicador do movimento).
	visual.tick(delta, GameState.chinelo.speed_multiplier())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _state_machine.current_state.name != &"Interacting":
		if _detector.interact():
			get_viewport().set_input_as_handled()

func _on_dialog_requested(_lines: PackedStringArray) -> void:
	_state_machine.transition_to(&"Interacting")

func _on_dialog_finished() -> void:
	if GameClock.day_over:
		return  # o dia acabou: continua parado (o fim de dia completo vem no M6)
	_state_machine.transition_to(&"Idle")

func _on_day_ended(_reason: StringName) -> void:
	_state_machine.transition_to(&"Interacting")  # parado até o jogador escolher dormir

func _on_day_started(_day: int) -> void:
	_state_machine.transition_to(&"Idle")

## Para o personagem e volta ao estado parado (usado nas transições entre áreas).
func reset_to_idle() -> void:
	stop()
	_state_machine.transition_to(&"Idle")
