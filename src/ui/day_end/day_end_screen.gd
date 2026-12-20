class_name DayEndScreen
extends CanvasLayer
## Tela de fim de dia: resumo e "dormir" para começar o dia seguinte.

## Tempo, em ms, em que a tela ignora a tecla (evita pular o resumo sem querer).
@export var input_delay_ms: int = 700

@onready var title: Label = $Panel/Title
@onready var body: Label = $Panel/Body

var _shown_at := 0

func _ready() -> void:
	visible = false
	EventBus.day_ended.connect(_show_summary)
	EventBus.day_started.connect(func(_day): visible = false)

func _show_summary(reason: StringName) -> void:
	var summary := DaySummary.build(reason, GameState.day, GameState.patience.ratio(),
			GameState.inventory.items(), GameState.chinelo.state)
	title.text = summary.title
	body.text = "\n".join(summary.lines)
	_shown_at = Time.get_ticks_msec()
	visible = true

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _shown_at >= input_delay_ms:
		GameState.start_new_day()
