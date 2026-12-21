class_name GreetingController
extends Node
## Quem trata a primeira conversa do dia com a mãe e com a vó (ver DailyGreetings). Os outros
## controladores ficam de fora enquanto o cumprimento estiver pendente, para não falarem junto.

func _ready() -> void:
	EventBus.interaction_performed.connect(_on_interaction)

func _on_interaction(id: StringName) -> void:
	var who := &""
	if id == &"casa:mae":
		who = DailyGreetings.MOTHER
	elif id == &"casa:avo":
		who = DailyGreetings.GRANDMA
	if who == &"":
		return
	var lines := DailyGreetings.take(who)
	if not lines.is_empty():
		EventBus.dialog_requested.emit(lines)
