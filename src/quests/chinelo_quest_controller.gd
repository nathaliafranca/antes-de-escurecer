class_name ChineloQuestController
extends Node
## Liga a missão do chinelo ao jogo: conta as falas (arrebentou, sentar na cadeira, consertar).
## As regras estão em ChineloQuest; aqui só há narração. Textos provisórios.

const CHAIR_ID := &"cadeira"

func _ready() -> void:
	GameState.chinelo.state_changed.connect(_on_state_changed)
	EventBus.interaction_performed.connect(_on_interaction)

func _on_state_changed(state: StringName) -> void:
	if state == ChineloQuest.BROKEN:
		_say(["Plact! O chinelo arrebentou.", "Agora dá pra andar só devagar. Um prego deve resolver."])

func _on_interaction(id: StringName) -> void:
	if id != CHAIR_ID:
		return
	var quest := GameState.chinelo
	if quest.state == ChineloQuest.BROKEN:
		if quest.repair(GameState.inventory):
			_say(["Você sentou na cadeira de plástico e ajeitou o chinelo com o prego.",
				"Tec, tec, tec... Consertado! Agora dá pra correr de novo."])
		else:
			_say(["O chinelo está arrebentado. Falta um prego pra consertar.",
				"Quem sabe tem algum perdido no mato por aí."])
	else:
		_say(["Você sentou na cadeira de plástico. Ela range um pouco.",
			"Dá pra ver a rua inteira daqui."])

func _say(lines: Array[String]) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))
