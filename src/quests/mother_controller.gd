class_name MotherController
extends Node
## A mãe no jogo: entrar em casa (chamado, água no fim da tarde, tarefa do lixo). A lixeira é do TrashSequence.
## As regras estão em ChoreQuest, MotherSummons e CallReasons; aqui só há narração. Textos provisórios.

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

## Fonte da sorte (0 a 1). Os testes trocam por um valor fixo.
var roll_provider: Callable = func() -> float: return GameState.rng.randf()

var _pending_end: StringName = &""
## Expressão do retrato da próxima fala da mãe (volta a normal depois de usada).
var _mood: StringName = &"normal"
var _talks := 0
## A mãe já comentou a roupa molhada (só uma vez por vez que a criança se molha).
var _noticed_wet := false

func _ready() -> void:
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.dialog_finished.connect(_on_dialog_finished)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.day_started.connect(func(_d): _pending_end = &""; _noticed_wet = false)
	GameState.condition.changed.connect(func(): if not GameState.condition.wet: _noticed_wet = false)

func _on_interaction(id: StringName) -> void:
	match id:
		&"casa:mae":
			if not DailyGreetings.pending(DailyGreetings.MOTHER) and not ChristmasController.takes_over(id):      # o cumprimento do dia é do GreetingController; o Natal, do ChristmasController
				_talk_to_mother()

## A lógica da mãe roda UMA vez por entrada em casa (a porta da rua leva para dentro).
func _on_area_entered(area_id: StringName) -> void:
	if area_id == &"casa":
		_enter_house()

## Conversa com a mãe lá dentro: tarefa do lixo (pede, lembra ou reconhece) e, depois, papo.
## Não sorteia a água de novo: isso só acontece na entrada.
func _talk_to_mother() -> void:
	if GameState.morning.is_active():
		match GameState.morning.stage:
			MorningState.WOKE:
				_say(["\"Bom dia, meu bem! Vai ao banheiro: %s. Depois vem tomar café.\"" % MorningState.HYGIENE_NAMES[GameState.morning.next_hygiene()]])
			MorningState.WASHED:
				_say(["\"Senta aí que o café tá na mesa.\""])
			_:
				_say(["\"Come com calma, que ninguém vai te apressar.\""])
		return
	if GameState.chore.state == ChoreQuest.REWARDED:
		_say(_small_talk())
	else:
		_say(_chore_lines())

func _small_talk() -> Array[String]:
	var pools := InteriorTexts.pools(&"casa", &"mae")
	var lines: Array[String] = []
	if pools.is_empty():
		lines.append("\"Vai brincar, mas não demora.\"")
		return lines
	for line in pools[_talks % pools.size()]:
		lines.append(str(line))
	_talks += 1
	return lines

func _enter_house() -> void:
	if GameState.morning.is_active():
		return        # a mãe da primeira manhã é do MorningController (o lixo só vem depois do café)
	var lines: Array[String] = []
	# 0) A noite: depois do primeiro chamado das 18h, voltar para casa começa a rotina da noite
	#    (jantar, banho, dentes e reza) e não dá mais para voltar à rua.
	if GameState.evening_called or GameState.night.active:
		if GameState.summons.answer():
			EventBus.summons_ended.emit(true)           # encerra o aviso sem perda de paciência
		GameState.summons_reason = {}
		if not GameState.night.active:
			GameState.night.start()
			GameState.save_progress()
		_mood = &"alegre"
		lines.append("\"Que bom que você veio! O jantar já tá na mesa.\"")
		lines.append("\"Janta, toma banho, escova os dentes e reza antes de dormir, meu bem.\"")
		_say(lines)
		return
	# 1) A mãe estava chamando (sempre por um motivo) e o jogador veio.
	if GameState.summons.answer():
		GameState.patience.change(BALANCE.summons_obeyed_reward, &"obedeceu")
		EventBus.summons_ended.emit(true)
		lines.append("\"Demorou, hein? Mas veio quando eu chamei.\"")
		lines.append_array(_reason_lines(GameState.summons_reason.get("id", &"")))
		GameState.summons_reason = {}
	# 2) A roupa molhada de chuva.
	if GameState.condition.wet and not _noticed_wet:
		_noticed_wet = true
		_mood = &"serio"
		lines.append("\"Olha essa roupa molhada, meu bem! Vai pegar um resfriado.\"")
	# 3) A tarefa do lixo (não repete o que já foi resolvido).
	lines.append_array(_chore_lines())
	_say(lines)

## O que a mãe quer, conforme o motivo do chamado (uma vez; o lixo é do _chore_lines).
func _reason_lines(reason: StringName) -> Array[String]:
	match reason:
		CallReasons.LUNCH:
			GameState.energy.recover(BALANCE.energy_food)
			return ["\"Toma o lanche, meu bem: um pão com mortadela. Lavou as mãos?\"", "Você comeu o pão com mortadela. (a energia voltou)"]
		CallReasons.CHAT:
			return ["\"Só queria saber se você tava inteiro. Vai brincar!\""]
		CallReasons.ERRAND:
			return ["\"A vó quer falar contigo. Vai lá, ela te explica.\""]
		CallReasons.GARDEN:
			GameState.garden.offer_pending = true
			return ["\"A vó pediu ajuda com a plantinha da sala!\""]
	return []

func _chore_lines() -> Array[String]:
	var chore := GameState.chore
	match chore.state:
		ChoreQuest.NOT_ASKED:
			if chore.ask(GameState.inventory):
				return ["\"Oi, meu bem! Leva esse saco de lixo pra lixeira da rua, por favor.\"",
					"Você ganhou um saco de lixo."]
			return ["\"Esvazia o bolso e volta aqui que eu te peço uma coisa.\""]
		ChoreQuest.ASKED:
			return ["\"Já levou o lixo? A lixeira fica do outro lado da rua.\""]
		ChoreQuest.DONE:
			chore.report()
			_mood = &"alegre"
			EventBus.reward_requested.emit(_trash_reward())
			GameState.patience.change(BALANCE.chore_patience_reward, &"ajudou")
			return ["\"Já jogou? Obrigada, meu bem.\"", "A mãe sorriu. (a paciência dela subiu)",
				"\"Agora vai brincar. Mas volta antes de escurecer, hein!\""]
	return ["\"Vai brincar, mas não demora.\""]

## O dia só acaba (por "mãe segurou em casa") depois que o jogador lê a fala.
func _on_dialog_finished() -> void:
	if _pending_end != &"":
		var reason := _pending_end
		_pending_end = &""
		GameClock.end_day(reason)

## A mãe fala: o que está entre aspas vira fala dela (com retrato); o resto é narração.
func _say(lines: Array[String]) -> void:
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"mae", _mood))
	_mood = &"normal"

## Mensagem sem personagem (sem retrato).
func _narrate(lines: Array[String]) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))

## Cartão de missão concluída do lixo: só o ganho real (a paciência da mãe), uma vez.
func _trash_reward() -> RewardData:
	var reward := RewardData.new()
	reward.id = &"lixo_levado"
	reward.card = true
	reward.title = "Missão concluída!"
	reward.message = "Lixo levado.\n+%d de paciência da mãe." % int(BALANCE.chore_patience_reward)
	reward.icons.append(ItemDB.find(ChoreQuest.BAG).icon)
	return reward
