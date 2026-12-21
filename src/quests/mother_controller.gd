class_name MotherController
extends Node
## A mãe no jogo: entrar em casa (chamado, água no fim da tarde, tarefa do lixo) e a lixeira.
## As regras estão em ChoreQuest, MotherSummons e HomeEntry; aqui só há narração. Textos provisórios.

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

## Fonte da sorte (0 a 1). Os testes trocam por um valor fixo.
var roll_provider: Callable = func() -> float: return GameState.rng.randf()

var _pending_end: StringName = &""
var _talks := 0

func _ready() -> void:
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.dialog_finished.connect(_on_dialog_finished)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.day_started.connect(func(_d): _pending_end = &"")

func _on_interaction(id: StringName) -> void:
	match id:
		&"casa:mae":
			_talk_to_mother()
		&"lixeira":
			_trash_can()

## A lógica da mãe roda UMA vez por entrada em casa (a porta da rua leva para dentro).
func _on_area_entered(area_id: StringName) -> void:
	if area_id == &"casa":
		_enter_house()

## Conversa com a mãe lá dentro: tarefa do lixo (pede, lembra ou reconhece) e, depois, papo.
## Não sorteia a água de novo: isso só acontece na entrada.
func _talk_to_mother() -> void:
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
	var lines: Array[String] = []
	# 1) A mãe estava chamando e o jogador veio.
	if GameState.summons.answer():
		GameState.patience.change(BALANCE.summons_obeyed_reward, &"obedeceu")
		EventBus.summons_ended.emit(true)
		lines.append("\"Demorou, hein? Mas veio quando eu chamei.\"")
	# 2) No fim da tarde, entrar é beber água, e a mãe pode não deixar sair.
	var chance := HomeEntry.lockout_chance(GameClock.model.whole_minutes(), GameState.patience.ratio(), BALANCE)
	if chance > 0.0:
		if HomeEntry.locked_out(chance, roll_provider.call()):
			lines.append("Você entrou pra beber água. A mãe olhou pro relógio.")
			lines.append("\"Já tá tarde. Agora você fica em casa.\"")
			_pending_end = &"home"
			_say(lines)
			return
		lines.append("Você bebeu água e a mãe deixou sair: \"Vai, mas volta antes de escurecer!\"")
	# 3) A tarefa do lixo.
	lines.append_array(_chore_lines())
	_say(lines)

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
			GameState.patience.change(BALANCE.chore_patience_reward, &"ajudou")
			return ["\"Você levou o lixo! Que orgulho de você.\"", "A mãe sorriu. (a paciência dela subiu)"]
	return ["\"Vai brincar, mas não demora.\""]

func _trash_can() -> void:
	if GameState.chore.throw_bag(GameState.inventory):
		_narrate(["Pof! O saco de lixo foi pro lugar certo.", "Agora é só contar pra mãe."])
	else:
		_narrate(["A lixeira da rua. Cheiro de lixo de domingo."])

## O dia só acaba (por "mãe segurou em casa") depois que o jogador lê a fala.
func _on_dialog_finished() -> void:
	if _pending_end != &"":
		var reason := _pending_end
		_pending_end = &""
		GameClock.end_day(reason)

## A mãe fala: o que está entre aspas vira fala dela (com retrato); o resto é narração.
func _say(lines: Array[String]) -> void:
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"mae"))

## Mensagem sem personagem (sem retrato).
func _narrate(lines: Array[String]) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))
