class_name ChristmasShopping
extends RefCounted
## As compras da ceia da mãe (lógica pura), independentes das compras do dia da vó. O dinheiro da mãe (R$ 10,00)
## NÃO vai para a carteira da criança nem para as moedas da vó: é só o orçamento da lista, e o troco fica aqui
## até a entrega. Entregar dá a lista e a sacola de volta à mãe. Sabor da gelatina (morango ou uva) fica registrado
## para a sobremesa da futura ceia. Preços provisórios (do protótipo do Codex), em centavos.

signal changed

const NOT_STARTED := &"not_started"
const ASKED := &"asked"
const PURCHASED := &"purchased"
const DELIVERED := &"delivered"
const LIST_ITEM := &"lista_mae"
const BAG_ITEM := &"sacola_natal"
const BUDGET := 1000
const GELATIN := 2                       # posição da gelatina na lista
const PRODUCTS: Array[Dictionary] = [
	{"name": "Leite condensado", "price": 135, "qty": 2},
	{"name": "Creme de leite", "price": 110, "qty": 1},
	{"name": "Gelatina de morango", "price": 45, "qty": 2},
	{"name": "Batata palha", "price": 130, "qty": 1},
	{"name": "Coco ralado", "price": 85, "qty": 1},
	{"name": "Refrigerante", "price": 90, "qty": 2},
	{"name": "Uva-passa", "price": 75, "qty": 1},
]
const GRAPE_NAME := "Gelatina de uva"
const GRAPE_FRAME := 7                    # quadro da vitrine (fx_produtos_ceia)

var state: StringName = NOT_STARTED
var bag: Array[int] = [0, 0, 0, 0, 0, 0, 0]
var grape := false
var change_cents := 0
var dessert: StringName = &""           # &"morango" ou &"uva", depois da entrega

func reset() -> void:
	state = NOT_STARTED
	bag = [0, 0, 0, 0, 0, 0, 0]
	grape = false
	change_cents = 0
	dessert = &""
	changed.emit()

static func qty(i: int) -> int:
	return int(PRODUCTS[i]["qty"])

func product_name(i: int) -> String:
	return GRAPE_NAME if i == GELATIN and grape else String(PRODUCTS[i]["name"])

func frame_for(i: int) -> int:
	return GRAPE_FRAME if i == GELATIN and grape else i

func cost() -> int:
	var total := 0
	for i in PRODUCTS.size():
		total += bag[i] * int(PRODUCTS[i]["price"])
	return total

static func full_cost() -> int:
	var total := 0
	for p in PRODUCTS:
		total += int(p["price"]) * int(p["qty"])
	return total

func change() -> int:
	return BUDGET - cost()

func complete() -> bool:
	for i in PRODUCTS.size():
		if bag[i] != qty(i):
			return false
	return true

func is_struck(i: int) -> bool:
	return bag[i] >= qty(i)

func missing() -> Array[String]:
	var out: Array[String] = []
	for i in PRODUCTS.size():
		if bag[i] < qty(i):
			out.append("%d × %s" % [qty(i) - bag[i], product_name(i)])
	return out

func ask(inventory: Inventory) -> bool:
	if state != NOT_STARTED or not inventory.can_fit({LIST_ITEM: 1}, {}):
		return false
	inventory.add(LIST_ITEM)
	state = ASKED
	changed.emit()
	return true

## Põe uma unidade do produto na sacola: "ok", "cheio" (já tem a quantidade pedida) ou "fora" (não está comprando).
func take(i: int) -> String:
	if state != ASKED or i < 0 or i >= PRODUCTS.size():
		return "fora"
	if bag[i] >= qty(i):
		return "cheio"
	bag[i] += 1
	changed.emit()
	return "ok"

## Troca morango por uva (e de volta): a gelatina já separada volta para a prateleira, sem custo duplicado.
func swap_gelatin() -> bool:
	if state != ASKED:
		return false
	grape = not grape
	bag[GELATIN] = 0
	changed.emit()
	return true

func can_pay() -> bool:
	return state == ASKED and complete()

## Paga: recebe a sacola (e guarda o troco). Só uma vez, só com tudo na sacola e com lugar na mochila.
func pay(inventory: Inventory) -> bool:
	if not can_pay() or not inventory.can_fit({BAG_ITEM: 1}, {}):
		return false
	inventory.add(BAG_ITEM)
	change_cents = change()
	state = PURCHASED
	changed.emit()
	return true

## Entrega à mãe: leva a sacola e a lista, devolve o troco e registra o sabor. Só uma vez.
func deliver(inventory: Inventory) -> bool:
	if state != PURCHASED or not inventory.has(BAG_ITEM):
		return false
	inventory.remove(BAG_ITEM)
	inventory.remove(LIST_ITEM)
	dessert = &"uva" if grape else &"morango"
	state = DELIVERED
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"state": String(state), "bag": bag.duplicate(), "grape": grape, "change": change_cents, "dessert": String(dessert)}

func from_dict(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	state = StringName(str(d.get("state", "not_started")))
	if not state in [NOT_STARTED, ASKED, PURCHASED, DELIVERED]:
		state = NOT_STARTED
	var arr: Array = d.get("bag", [])
	for i in PRODUCTS.size():
		bag[i] = clampi(int(arr[i]) if i < arr.size() else 0, 0, qty(i))
	grape = bool(d.get("grape", false))
	change_cents = int(d.get("change", 0))
	dessert = StringName(str(d.get("dessert", "")))
	changed.emit()
