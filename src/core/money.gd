class_name Money
extends RefCounted
## Dinheiro em CENTAVOS (inteiros: nada de ponto flutuante) e as moedas do troco.

const NOTE_ITEM := &"nota_cinco"
const NOTE_VALUE := 500
## Moedas que o Seu Zé tem (maior primeiro): item → valor em centavos.
const COINS := [[&"moeda_50", 50], [&"moeda_10", 10]]

static func format(cents: int) -> String:
	return "R$ %d,%02d" % [cents / 100, cents % 100]

## Troco em moedas (guloso): id da moeda → quantidade. Ex.: 60 → {moeda_50: 1, moeda_10: 1}.
static func coins_for(cents: int) -> Dictionary:
	var out := {}
	var left := cents
	for coin in COINS:
		var n: int = left / int(coin[1])
		if n > 0:
			out[coin[0]] = n
			left -= n * int(coin[1])
	return out

## Valor total de moedas que o inventário tem (centavos).
static func coins_value(inventory: Inventory) -> int:
	var total := 0
	for coin in COINS:
		total += inventory.count(coin[0]) * int(coin[1])
	return total
