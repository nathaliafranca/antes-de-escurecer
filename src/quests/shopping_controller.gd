class_name ShoppingController
extends Node
## Compras da Vó no jogo: a conversa com a vó (pede, lembra, recebe), o balcão do Seu Zé e a
## entrega. As regras estão em ShoppingMission/ShoppingCart; aqui só há conversa e fluxo.
## Textos provisórios, aguardando aprovação da autora.

const AVO := &"avo"
const SEU_ZE := &"vendeiro"
const DONE_REWARD_ID := &"compras_da_vo"

var _street: Street
var _shop: ShopScreen
var _menu: ChoiceMenu
var _busy := false
var _token := 0

## A vó e o Seu Zé "falam" por aqui (em vez de só girar as falas) enquanto a missão pede.
static func takes_over(id: StringName) -> bool:
	if GardenController.takes_over(id) or (id == &"casa:avo" and DailyGreetings.pending(DailyGreetings.GRANDMA)):
		return false        # a vó está tratando da plantinha: a conversa é do GardenController
	var state := GameState.shopping.state
	match id:
		&"casa:avo":
			return state != ShoppingMission.DELIVERED
		&"mercearia:vendeiro", &"mercearia:mercearia":
			return true        # sempre: missão da vó ou compras voluntárias
	return false

func _ready() -> void:
	_street = get_parent() as Street
	_shop = _street.get_node("ShopScreen") as ShopScreen
	_menu = _street.get_node("ChoiceMenu") as ChoiceMenu
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): _token += 1; _busy = false)

func _on_interaction(id: StringName) -> void:
	if _busy or not takes_over(id):
		return
	if id != &"casa:avo" and ChristmasController.shop_turn():
		return        # as compras da ceia da mãe são do ChristmasController
	if id == &"casa:avo":
		_talk_to_avo()
	else:
		_talk_to_seu_ze()

# --- vó ---

func _talk_to_avo() -> void:
	var m := GameState.shopping
	var shoe := ContextLines.take_avo_shoe(GameState.chinelo)
	if shoe != "" and m.state != ShoppingMission.PURCHASED:
		_say([AVO, ["\"%s\"" % shoe], &"serio"])
		return
	match m.state:
		ShoppingMission.NOT_STARTED:
			if m.ask(GameState.inventory):
				_say([AVO, ["\"Meu bem, vai ali na venda pra vó?\"", "\"Toma cinco reais. E traz o troco, viu!\"",
					"Você ganhou a lista da vó e uma nota de R$ 5.", "(Aperte L para ler a lista a qualquer hora.)"]])
			else:
				_say([AVO, ["\"Esvazia um pouco o bolso e volta aqui, meu bem.\""]])
		ShoppingMission.ASKED:
			_say([AVO, ["\"Já foi na venda, meu bem? A lista tá com você. Não esquece o troco!\""]])
		ShoppingMission.PURCHASED:
			_deliver()

func _deliver() -> void:
	var m := GameState.shopping
	_busy = true
	var token := _token
	var with_bala := m.ending == ShoppingMission.ENDING_BALA
	_say([AVO, ["\"Já voltou, meu bem?\"", "\"Uê, que papelzinho de bala é esse aí?\"" if with_bala
			else "\"Vamos ver se veio tudo certinho.\""]])
	await EventBus.dialog_finished
	if token != _token:
		return
	var change := m.change_cents
	if not m.deliver(GameState.inventory):
		_busy = false
		return
	EventBus.reward_requested.emit(_reward(change))
	while token == _token:
		var closed: StringName = await EventBus.reward_closed
		if closed == DONE_REWARD_ID:
			break
	if token != _token:
		return
	_busy = false
	if with_bala:
		_say([AVO, ["\"Ah, então a bala custou dez centavos…\"", "\"Da próxima vez, pede pra vó primeiro, tá?\""], &"serio"])
	else:
		_say([AVO, ["\"Olha só, até o troco veio certinho!\"", "\"Obrigada, meu bem. Agora vai brincar!\""], &"alegre"])

func _reward(change: int) -> RewardData:
	var reward := RewardData.new()
	reward.id = DONE_REWARD_ID
	reward.card = true
	reward.title = "Missão concluída!"
	reward.message = "Compras da Vó entregues.\nTroco devolvido: %s" % Money.format(change)
	for id in [ShoppingMission.BAG_ITEM, &"troco_50", ShoppingMission.LIST_ITEM]:
		reward.icons.append(ItemDB.find(id).icon)
	return reward

# --- Seu Zé ---

const CANDIES: Array[StringName] = [&"chiclete", &"pirulito", &"pacoca", &"geladinho", &"salgadinho"]

## Sem missão em andamento: a criança pode gastar as moedas dela na Venda Sol ou só bater papo.
func _free_shopping() -> void:
	_busy = true
	var token := _token
	var choice: int = await _menu.ask(["Comprar guloseimas", "Só bater papo"] as Array[String])
	if token != _token:
		return
	_busy = false
	if choice == 0:
		var list: Array[Dictionary] = []
		for id in CANDIES:
			list.append({"id": id, "name": ItemDB.find(id).display_name})
		(_street.get_node("VendorScreen") as VendorScreen).open_counter(list, "Venda Sol")
	elif choice == 1:
		(_street.get_node("InteriorTalk") as InteriorTalk).talk(&"mercearia:mercearia", true)

func _talk_to_seu_ze() -> void:
	var m := GameState.shopping
	if m.state != ShoppingMission.ASKED and m.state != ShoppingMission.PURCHASED:
		_free_shopping()
		return
	if m.state == ShoppingMission.PURCHASED:
		_say([SEU_ZE, ["\"Já tá tudo na sacola, freguesia! Leva pra sua vó.\"", "\"Manda lembrança pra ela!\""]])
		return
	_busy = true
	var token := _token
	_say([SEU_ZE, ["\"Ô, freguesia! O que vai levar hoje?\"", "\"Foi sua vó que mandou, né? Deixa eu ver essa listinha.\""]])
	await EventBus.dialog_finished
	if token != _token:
		return
	_shop.open()
	var paid: bool = await _shop.closed
	if token != _token:
		return
	_busy = false
	if not paid:
		_say([SEU_ZE, ["\"Pensa direitinho e volta, freguesia!\""]])
		return
	if not m.pay(_shop.cart, GameState.inventory):
		_say([SEU_ZE, ["\"Opa, seu bolso tá cheio demais! Guarda alguma coisa e volta.\""]])
		return
	if m.ending == ShoppingMission.ENDING_BALA:
		_say([SEU_ZE, ["\"Prontinho! Aqui está a sacola.\"", "\"Com a bala, sobraram %s.\"" % Money.format(m.change_cents),
			"Você recebeu a sacola, o troco e uma bala."]])
	else:
		_say([SEU_ZE, ["\"Prontinho! Aqui está a sacola.\"", "\"E %s de troco. Confere aí!\"" % Money.format(m.change_cents),
			"Você recebeu a sacola e o troco."], &"alegre"])

## args = [quem fala, [falas], (humor opcional)].
func _say(args: Array) -> void:
	var lines: Array[String] = []
	for line in args[1]:
		lines.append(line)
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, args[0], args[2] if args.size() > 2 else &"normal"))
