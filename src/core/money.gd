class_name Money
extends RefCounted
## Dinheiro em CENTAVOS (inteiros: nada de ponto flutuante). Há dois bolsos que NUNCA se misturam:
##  - a CARTEIRA da criança (moedas dela: R$ 0,10, R$ 0,50 e R$ 1,00), que acumula e paga picolé;
##  - o dinheiro da VÓ (a nota de R$ 5 e o troco das compras), que só existe dentro da missão.

const NOTE_ITEM := &"nota_cinco"
const NOTE_VALUE := 500
## Troco que o Seu Zé devolve (maior primeiro): item → valor. Itens próprios, não são moedas da criança.
const CHANGE_COINS := [[&"troco_50", 50], [&"troco_10", 10]]
## Moedas da criança (maior primeiro). A de R$ 1,00 é a mais rara e a mais valiosa.
const WALLET_COINS := [[&"moeda_100", 100], [&"moeda_50", 50], [&"moeda_10", 10]]

static func format(cents: int) -> String:
	return "R$ %d,%02d" % [cents / 100, cents % 100]

## Troco em moedas do troco (guloso): id → quantidade. Ex.: 60 → {troco_50: 1, troco_10: 1}.
static func coins_for(cents: int) -> Dictionary:
	var out := {}
	var left := cents
	for coin in CHANGE_COINS:
		var n: int = left / int(coin[1])
		if n > 0:
			out[coin[0]] = n
			left -= n * int(coin[1])
	return out

## Valor do troco da vó que a criança carrega (centavos).
static func change_value(inventory: Inventory) -> int:
	return _sum(inventory, CHANGE_COINS)

## Valor da carteira da criança (centavos): só as moedas dela.
static func wallet_value(inventory: Inventory) -> int:
	return _sum(inventory, WALLET_COINS)

## Gasta `cents` da carteira, das menores para as maiores, sem devolver troco: só gasta se der exato
## com as moedas que ela tem (sem saldo negativo). Devolve true se pagou.
static func spend_wallet(inventory: Inventory, cents: int) -> bool:
	if cents <= 0 or wallet_value(inventory) < cents:
		return false
	# tenta pagar com as menores primeiro; se passar, devolve o excesso em moedas menores
	var coins: Array = WALLET_COINS.duplicate()
	coins.reverse()
	var removed := {}
	var paid := 0
	for coin in coins:
		var have := inventory.count(coin[0])
		while have > 0 and paid < cents:
			removed[coin[0]] = removed.get(coin[0], 0) + 1
			paid += int(coin[1])
			have -= 1
	if paid < cents:
		return false
	for id in removed:
		inventory.remove(id, removed[id])
	# o que passou do preço volta em moedas (nunca perde dinheiro)
	var excess := paid - cents
	for coin in WALLET_COINS:
		var n: int = excess / int(coin[1])
		if n > 0:
			inventory.add(coin[0], n)
			excess -= n * int(coin[1])
	return true

static func _sum(inventory: Inventory, table: Array) -> int:
	var total := 0
	for coin in table:
		total += inventory.count(coin[0]) * int(coin[1])
	return total
