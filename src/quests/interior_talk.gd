class_name InteriorTalk
extends Node
## Conversas e falas dos interiores que dependem do jogo: a avó (e outros), o rádio-relógio (hora).
## Os textos ficam em data/interiors/<sala>_texts.json. A mãe é do MotherController.
## Textos provisórios, aguardando aprovação.

var _counters: Dictionary = {}   # id → quantas vezes já falou (para rodar as falas)

func _ready() -> void:
	EventBus.interaction_performed.connect(_on_interaction)

func _on_interaction(id: StringName) -> void:
	if id == &"mercearia:mercearia" or id == &"mercearia:vendeiro":
		return        # a Venda Sol é do ShoppingController (compras e conversa)
	talk(id)

## Fala do ponto `id` (rodízio de falas do interior). `force` ignora quem "toma a conversa".
func talk(id: StringName, force: bool = false) -> void:
	var parts := String(id).split(":")
	if parts.size() != 2:
		return
	var area := StringName(parts[0])
	var key := StringName(parts[1])
	if area == &"casa" and key == &"mae":
		return   # MotherController
	if id == &"casa:avo" and DailyGreetings.pending(DailyGreetings.GRANDMA):
		return        # o cumprimento do dia é do GreetingController
	if id == &"casa:avo" and GameState.condition.toe_hurt:
		GameState.condition.treat_toe()      # mertiolate e curativo: o dedão sara
		_treat_toe()
		return
	if id == &"casa:avo" and not ShoppingController.takes_over(id):
		var shoe := ContextLines.take_avo_shoe(GameState.chinelo)
		if shoe != "":
			EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"%s\"" % shoe], &"avo", &"serio"))
			return
	if not force and (HouseController.takes_over(id) or ShoppingController.takes_over(id) or GardenController.takes_over(id)):
		return   # ShoppingController (compras da vó)
	if InteriorTexts.is_dynamic(area, key):
		var hora := ClockModel.format_minutes(GameClock.model.whole_minutes())
		var lines := PackedStringArray()
		for line in InteriorTexts.dynamic_lines(area, key):
			lines.append(line.replace("{hora}", hora))
		EventBus.dialog_requested.emit(lines)
	elif InteriorTexts.is_talk(area, key):
		var pools := InteriorTexts.pools(area, key)
		if pools.is_empty():
			return
		var n: int = _counters.get(id, 0)
		_counters[id] = n + 1
		# entre aspas = fala do personagem (com retrato); o resto é narração
		EventBus.dialog_requested.emit(DialogLine.speech_lines(pools[n % pools.size()],
				InteriorTexts.speaker(area, key), &"normal", RoutineController.reaction_for(key, int(GameClock.model.minutes))))

## A vó trata o dedão: dor, antisséptico (mertiolate), curativo e dedão novo, uma fala por quadro.
func _treat_toe() -> void:
	var view := ToeTreatmentView.new()
	add_child(view)
	var scenes := [
		[0, ["\"Ai, meu Deus, o dedão! Vem cá que a vó passa mertiolate.\""], &"serio"],
		[1, ["Arde, arde, arde!"], &"normal"],
		[2, ["\"Pronto, até curativo! Da próxima vez chuta com mais jeito, tá?\""], &"alegre"],
		[3, ["Dedão novinho em folha."], &"normal"],
	]
	for s in scenes:
		view.show_frame(s[0])
		var lines: Array[String] = []
		lines.assign(s[1])
		if lines[0].begins_with("\""):
			EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"avo", s[2]))
		else:
			EventBus.dialog_requested.emit(PackedStringArray(lines))
		await EventBus.dialog_finished
		if not is_instance_valid(view):
			return
	view.queue_free()
