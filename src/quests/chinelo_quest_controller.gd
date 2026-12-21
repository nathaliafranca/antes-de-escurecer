class_name ChineloQuestController
extends Node
## Narra a missão do chinelo: o aviso de que arrebentou. O conserto na cadeira (sentar, consertar,
## comemorar e a recompensa) é do ChairSequence. As regras estão em ChineloQuest. Textos provisórios.

func _ready() -> void:
	GameState.chinelo.state_changed.connect(_on_state_changed)

func _on_state_changed(state: StringName) -> void:
	if state == ChineloQuest.BROKEN:
		_say(["Plact! O chinelo arrebentou.", "Agora dá pra andar só devagar. Um prego deve resolver."])

func _say(lines: Array[String]) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))
