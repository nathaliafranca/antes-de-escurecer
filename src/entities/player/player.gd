class_name Player
extends CharacterBody2D
## Personagem controlável. Anda em 4 direções; o comportamento vive nos estados.

@export var speed: float = 60.0

## Há uma cena em andamento (o jogador fica parado e o visual é controlado de fora).
var in_cutscene := false

## Última direção em que o personagem andou (usada para desempate e, depois, animação).
var facing: Vector2 = Vector2.DOWN

## Lê a direção desejada (sem efeitos colaterais).
func read_direction() -> Vector2:
	var raw := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	return MovementRules.cardinal(raw, facing)

func move(direction: Vector2) -> void:
	facing = direction
	velocity = direction * speed * GameState.chinelo.speed_multiplier() * GameState.energy.speed_multiplier() * GameState.condition.speed_multiplier()
	move_and_slide()

func stop() -> void:
	velocity = Vector2.ZERO

@onready var _detector: InteractionDetector = $InteractionDetector
@onready var _state_machine: StateMachine = $StateMachine
@onready var visual: PlayerVisual = $Visual
## O item na mão (saco de lixo, sacola...). Criado aqui para valer em qualquer cena com jogador.
var carry: CarryView

func _ready() -> void:
	carry = CarryView.new()
	carry.name = "Carry"
	add_child(carry)
	move_child(carry, visual.get_index() + 1)
	EventBus.dialog_requested.connect(_on_dialog_requested)
	EventBus.dialog_finished.connect(_on_dialog_finished)
	EventBus.day_ended.connect(_on_day_ended)
	EventBus.day_started.connect(_on_day_started)
	EventBus.reward_requested.connect(_on_reward_requested)
	EventBus.reward_closed.connect(_on_reward_closed)
	EventBus.modal_opened.connect(func(_id): if not in_cutscene: _state_machine.transition_to(&"Interacting"))
	EventBus.modal_closed.connect(func(_id): if not GameClock.day_over: _state_machine.transition_to(&"Cutscene" if in_cutscene else &"Idle"))

func _process(delta: float) -> void:
	if visual.clip_active:
		return    # numa cena, quem escolhe o quadro é a cena
	# O visual só acompanha o estado: andando = Walk; parado, falando ou fim do dia = idle.
	visual.set_pose(_state_machine.current_state.name == &"Walk", facing)
	# Com o chinelo arrebentado o passo também fica mais lento (mesmo multiplicador do movimento).
	visual.tick(delta, GameState.chinelo.speed_multiplier() * GameState.energy.speed_multiplier() * GameState.condition.speed_multiplier())

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _state_machine.current_state.name not in [&"Interacting", &"Cutscene"]:
		if _detector.interact():
			get_viewport().set_input_as_handled()

func _on_dialog_requested(_lines) -> void:
	_state_machine.transition_to(&"Interacting")

func _on_dialog_finished() -> void:
	if GameClock.day_over:
		return  # o dia acabou: continua parado (o fim de dia completo vem no M6)
	_state_machine.transition_to(&"Cutscene" if in_cutscene else &"Idle")

func _on_reward_requested(_reward) -> void:
	if not in_cutscene:
		_state_machine.transition_to(&"Interacting")

func _on_reward_closed(_reward_id: StringName) -> void:
	if GameClock.day_over:
		return
	_state_machine.transition_to(&"Cutscene" if in_cutscene else &"Idle")

func _on_day_ended(_reason: StringName) -> void:
	_state_machine.transition_to(&"Interacting")  # parado até o jogador escolher dormir

func _on_day_started(_day: int) -> void:
	in_cutscene = false
	_state_machine.transition_to(&"Idle")

## Para o personagem e volta ao estado parado (usado nas transições entre áreas).
func reset_to_idle() -> void:
	stop()
	_state_machine.transition_to(&"Idle")

## Começa uma cena: o jogador para e ignora comandos até end_cutscene().
func begin_cutscene() -> void:
	in_cutscene = true
	stop()
	_state_machine.transition_to(&"Cutscene")

func end_cutscene() -> void:
	in_cutscene = false
	stop()
	_state_machine.transition_to(&"Idle")
