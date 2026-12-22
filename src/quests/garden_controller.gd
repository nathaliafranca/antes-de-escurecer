class_name GardenController
extends Node
## A plantinha da vó no jogo (PR #46), ligada ao chamado da tarde (o mesmo contador de chamados da mãe):
## a mãe oferece o lanche e avisa que a vó pediu ajuda → a criança aceita ou adia → a vó empresta o
## regador (vazio) → encher na pia → regar o vaso da sala → a vó recolhe o regador e dá uma flor seca
## para o caderno (uma vez; sem moedas extras). Dá para guardar o lanche, adiar e retomar falando com a vó.
## Nada trava a criança (menus e animação cancelam no novo dia). Textos provisórios.

const TEX_WATER: Texture2D = preload("res://assets/fx/rega/fx_agua_regador.png")
const TEX_SOIL: Texture2D = preload("res://assets/fx/rega/fx_terra_molhada.png")
const TEX_FLOWER: Texture2D = preload("res://assets/ui/rega/ui_flor_da_vo.png")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const REWARD_ID := &"plantinha_da_vo"
const POT_BASE := Vector2(141, 158)               # o vaso da sala (espada-de-são-jorge)
const POUR_STAND := Vector2(160, 162)             # onde a criança fica para regar (à direita do vaso)
const POUR_FRAMES := 4
const POUR_FRAME_SECONDS := 0.28
const HOLD := &"rega"

## A vó entra na conversa (adiou ou retomou): ela decide o que dizer.
static func takes_over(id: StringName) -> bool:
	return id == &"casa:avo" and not DailyGreetings.pending(DailyGreetings.GRANDMA) \
			and GameState.garden.stage in [GardenMission.OFFERED, GardenMission.POSTPONED]

var _street: Street
var _manager: AreaManager
var _menu: ChoiceMenu
var _inside := false
var _busy := false
var _token := 0
var _pouring := false

func _ready() -> void:
	_street = get_parent() as Street
	_manager = _street.get_node("AreaManager") as AreaManager
	_menu = _street.get_node("ChoiceMenu") as ChoiceMenu
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.dialog_finished.connect(_on_dialog_finished)
	EventBus.day_started.connect(func(_d): _cancel())

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id == &"casa"
	if _inside:
		var interior := _manager.interior
		interior.add_interaction(&"vaso", Rect2(148, 150, 22, 18), "Regar a plantinha")

## A mãe falou do pedido da vó: depois da fala vem a oferta (lanche e aceitar ou adiar).
func _on_dialog_finished() -> void:
	if _inside and GameState.garden.offer_pending and not _busy:
		GameState.garden.offer_pending = false
		_offer()

func _on_interaction(id: StringName) -> void:
	if _busy or not _inside:
		return
	match id:
		&"casa:avo":
			_talk_to_avo()
		&"casa:pia":
			_fill()
		&"casa:vaso":
			_water()

func _say(who: StringName, lines: Array, mood: StringName = &"normal") -> void:
	var typed: Array[String] = []
	typed.assign(lines)
	EventBus.dialog_requested.emit(DialogLine.speech_lines(typed, who, mood))

func _narrate(lines: Array) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))

# --- oferta ---

func _offer() -> void:
	var g := GameState.garden
	if not g.offer():
		return
	_busy = true
	var token := _token
	var snack := await _menu.ask(["Comer o pão com mortadela agora", "Guardar o pão na mochila"] as Array[String])
	if token != _token:
		return
	if snack == 1 and GameState.inventory.add(GardenMission.SNACK_ITEM):
		_narrate(["Você guardou o pão com mortadela na mochila. (M)"])
	else:
		GameState.energy.recover(BALANCE.energy_food)
		_narrate(["Você comeu o pão com mortadela. (a energia voltou)"])
	await EventBus.dialog_finished
	if token != _token:
		return
	var help := await _menu.ask(["Ajudar a vó agora", "Ajudar depois"] as Array[String])
	if token != _token:
		return
	_busy = false
	if help == 0:
		_accept()
	else:
		g.postpone()
		_say(&"mae", ["\"Tudo bem. É só falar com a vó quando quiser ajudar.\""])

func _accept() -> void:
	if GameState.garden.accept(GameState.inventory):
		_say(&"avo", ["\"Obrigada, meu bem! Toma o regador.\"", "\"Enche na pia e rega a minha plantinha da sala.\"",
				"Você pegou o regador da vó (vazio)."], &"alegre")
	else:
		_say(&"avo", ["\"Esvazia um pouco a mochila e volta aqui, meu bem.\""])

func _talk_to_avo() -> void:
	var g := GameState.garden
	if g.stage in [GardenMission.OFFERED, GardenMission.POSTPONED]:
		_busy = true
		var token := _token
		_say(&"avo", ["\"Me ajuda com a minha plantinha, meu bem?\""])
		await EventBus.dialog_finished
		if token != _token:
			return
		var choice := await _menu.ask(["Ajudar agora", "Depois"] as Array[String])
		if token != _token:
			return
		_busy = false
		if choice == 0:
			_accept()
		else:
			g.postpone()
	elif g.stage in [GardenMission.HAS_CAN, GardenMission.FILLED]:
		_say(&"avo", ["\"Enche o regador na pia e rega a plantinha, meu bem.\""])

# --- encher e regar ---

func _fill() -> void:
	var g := GameState.garden
	if g.stage == GardenMission.HAS_CAN and g.fill(GameState.inventory):
		EventBus.sfx_requested.emit(&"sfx_agua_pia")
		_narrate(["Você encheu o regador na pia. Agora é só regar a plantinha da sala."])
	elif g.stage == GardenMission.FILLED:
		_narrate(["O regador já está cheio."])

func _water() -> void:
	var g := GameState.garden
	match g.stage:
		GardenMission.HAS_CAN:
			_narrate(["O regador está vazio. Enche na pia primeiro."])       # não deixa usar vazio
		GardenMission.FILLED:
			_pour()
		GardenMission.DONE:
			_narrate(["A plantinha da vó, viçosa e feliz."])
		_:
			_narrate(["Uma espada-de-são-jorge. A vó cuida dela com carinho."])

func _pour() -> void:
	_busy = true
	_token += 1
	var token := _token
	var player := _street.player
	_pouring = true
	GameClock.hold(HOLD)
	player.begin_cutscene()
	player.position = POUR_STAND
	player.facing = Vector2.LEFT                   # a criança vira para a planta antes do gesto
	player.visual.set_pose(false, Vector2.LEFT)
	player.carry.suppress(true)
	var water := Sprite2D.new()
	water.texture = TEX_WATER
	water.hframes = 6
	water.centered = false
	water.offset = Vector2(-24, -16)
	water.position = player.position + Vector2(-8, -14)
	water.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	water.z_index = 5
	_manager.interior.entities.add_child(water)
	for i in POUR_FRAMES:
		if token != _token:
			water.queue_free()
			return
		player.carry.show_arm(i)
		water.frame = i % 6
		EventBus.sfx_requested.emit(&"sfx_agua_regador")
		await get_tree().create_timer(POUR_FRAME_SECONDS / _speed()).timeout
	water.queue_free()
	if token != _token:
		return
	var soil := Sprite2D.new()
	soil.texture = TEX_SOIL
	soil.centered = false
	soil.offset = Vector2(-8, -8)
	soil.position = POT_BASE + Vector2(0, 2)
	soil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_manager.interior.entities.add_child(soil)
	_finish_pour(player)
	if GameState.garden.water(GameState.inventory):      # devolve o regador e conclui, uma vez
		GameState.note_event(&"plantinha_da_vo")
		EventBus.reward_requested.emit(_reward())
		_say(&"avo", ["\"Que lindo! Pra você, uma florzinha seca pro seu caderno.\"", "\"Obrigada, meu bem!\""], &"alegre")

func _finish_pour(player: Player) -> void:
	player.carry.show_arm(-1)
	player.carry.suppress(false)
	player.end_cutscene()
	GameClock.release_hold(HOLD)
	_pouring = false
	_busy = false

func _reward() -> RewardData:
	var reward := RewardData.new()
	reward.id = REWARD_ID
	reward.card = true
	reward.title = "Missão concluída!"
	reward.message = "A plantinha da vó.\nUma flor seca pro caderno."      # só ganhos reais: nada de moedas
	reward.icons.append(TEX_FLOWER)
	return reward

func _speed() -> float:
	return maxf(GameSettings.cutscene_time_scale, 0.001)

## Novo dia: solta menus e a animação, e devolve o controle.
func _cancel() -> void:
	_token += 1
	_busy = false
	if _pouring:
		_finish_pour(_street.player)
	_menu.cancel()

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
