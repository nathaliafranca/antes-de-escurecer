class_name ShoppingMission
extends RefCounted
## Compras da Vó (lógica pura). NOT_STARTED → ASKED (lista + R$ 5) → PURCHASED (pagou) → DELIVERED.
## Cada passo acontece UMA vez e muda inventário e estado juntos (tudo ou nada), então repetir a
## conversa não duplica dinheiro, produtos nem recompensa. Dois finais: sem bala e com bala.

signal state_changed(new_state: StringName)

const NOT_STARTED := &"not_started"
const ASKED := &"asked"
const PURCHASED := &"purchased"
const DELIVERED := &"delivered"
const LIST_ITEM := &"lista_vo"
const BAG_ITEM := &"sacola_compras"
const BALA_ITEM := &"bala"
const ENDING_PLAIN := &"sem_bala"
const ENDING_BALA := &"com_bala"

var state: StringName = NOT_STARTED
## Final da missão (só depois de entregar).
var ending: StringName = &""
## Troco que o jogador recebeu (centavos).
var change_cents := 0
## O pedido de hoje (muda a cada dia; ver ShoppingOrder).
var order: ShoppingOrder = ShoppingOrder.default_order()

func reset() -> void:
	state = NOT_STARTED
	ending = &""
	change_cents = 0
	order = ShoppingOrder.default_order()
	state_changed.emit(state)

## Um dia novo: se a missão de ontem foi entregue (ou nem começou), a vó pede o pedido de hoje.
## Uma missão em andamento mantém o pedido dela.
func start_day(day: int) -> void:
	if state == DELIVERED:
		state = NOT_STARTED
		ending = &""
		change_cents = 0
		order = ShoppingOrder.for_day(day)
		state_changed.emit(state)
	elif state == NOT_STARTED:
		order = ShoppingOrder.for_day(day)

## A vó entrega a lista e a nota de R$ 5. Falha (sem mudar nada) se não couber no bolso.
func ask(inventory: Inventory) -> bool:
	if state != NOT_STARTED:
		return false
	var gift := {LIST_ITEM: 1, Money.NOTE_ITEM: 1}
	if not inventory.can_fit(gift, {}):
		return false
	for id in gift:
		inventory.add(id)
	_set_state(ASKED)
	return true

## Paga no caixa: gasta a nota; recebe a sacola, o troco em moedas (e a bala, se levou).
## Só uma vez e só com a sacola certa.
func pay(cart: ShoppingCart, inventory: Inventory) -> bool:
	if state != ASKED or not inventory.has(Money.NOTE_ITEM) or cart.checkout_error() != "":
		return false
	var gains := {BAG_ITEM: 1}
	var coins := Money.coins_for(cart.change())
	for id in coins:
		gains[id] = coins[id]
	if cart.bala:
		gains[BALA_ITEM] = 1
	if not inventory.can_fit(gains, {Money.NOTE_ITEM: 1}):
		return false
	inventory.remove(Money.NOTE_ITEM)
	for id in gains:
		inventory.add(id, gains[id])
	change_cents = cart.change()
	ending = ENDING_BALA if cart.bala else ENDING_PLAIN
	_set_state(PURCHASED)
	return true

## Entrega à vó: leva a sacola, o troco e a lista (e a bala). Só uma vez.
func deliver(inventory: Inventory) -> bool:
	if state != PURCHASED or not inventory.has(BAG_ITEM):
		return false
	inventory.remove(BAG_ITEM)
	for coin in Money.CHANGE_COINS:           # só o troco da vó; as moedas da criança ficam
		var n := inventory.count(coin[0])
		if n > 0:
			inventory.remove(coin[0], n)
	if inventory.has(BALA_ITEM):
		inventory.remove(BALA_ITEM)
	if inventory.has(LIST_ITEM):
		inventory.remove(LIST_ITEM)
	_set_state(DELIVERED)
	return true

func _set_state(new_state: StringName) -> void:
	state = new_state
	state_changed.emit(state)
