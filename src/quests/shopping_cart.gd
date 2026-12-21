class_name ShoppingCart
extends RefCounted
## A sacola no balcão da Venda Sol (lógica pura, tudo em centavos). A vó deu R$ 5,00 e uma lista
## (açúcar, café e margarina). Pão e tubaína estão à venda, mas NÃO fazem parte do pedido.
## A bala é escondida: só aparece no caixa e custa 10 centavos. Preços provisórios (a autora avalia).

const BUDGET := 500
const BALA_PRICE := 10
## Produtos do balcão, na ordem da grade: id → {name, price, icon}.
const PRODUCTS := {
	&"acucar": {"name": "Açúcar", "price": 120, "icon": "res://assets/items/item_acucar.png"},
	&"pao_frances": {"name": "Pão francês", "price": 25, "icon": "res://assets/items/item_pao_frances.png"},
	&"cafe": {"name": "Café", "price": 210, "icon": "res://assets/items/item_cafe.png"},
	&"tubaina": {"name": "Tubaína", "price": 90, "icon": "res://assets/items/item_tubaina.png"},
	&"margarina": {"name": "Margarina", "price": 110, "icon": "res://assets/items/item_margarina.png"},
}
## O que a vó pediu no dia 1 (o pedido de cada dia vem de ShoppingOrder).
const LIST: Array[StringName] = [&"acucar", &"cafe", &"margarina"]

## O pedido de hoje e o que já está na sacola (produto → unidades).
var order: ShoppingOrder = ShoppingOrder.default_order()
var counts: Dictionary = {}
var bala := false

func _init(todays_order: ShoppingOrder = null) -> void:
	if todays_order != null:
		order = todays_order

## Preços fora do balcão que usam o mesmo cadastro (picolé do sorveteiro: R$ 0,50 é proposta).
const EXTRA_PRICES := {&"picole": 50, &"chiclete": 10, &"pirulito": 20, &"pacoca": 30, &"geladinho": 50, &"salgadinho": 80}

static func price_of(id: StringName) -> int:
	return EXTRA_PRICES[id] if EXTRA_PRICES.has(id) else price(id)

static func price(id: StringName) -> int:
	return int(PRODUCTS[id]["price"])

static func product_name(id: StringName) -> String:
	return PRODUCTS[id]["name"]

func has(id: StringName) -> bool:
	return count(id) > 0

func count(id: StringName) -> int:
	return int(counts.get(id, 0))

## Os produtos na sacola, um id por unidade, na ordem do balcão.
var selected: Array[StringName]:
	get:
		var out: Array[StringName] = []
		for id in PRODUCTS:
			for n in count(id):
				out.append(id)
		return out

## Soma dos produtos escolhidos (sem a bala).
func subtotal() -> int:
	var total := 0
	for id in counts:
		total += price(id) * int(counts[id])
	return total

## Total a pagar (produtos + bala, se levar).
func total() -> int:
	return subtotal() + (BALA_PRICE if bala else 0)

func change() -> int:
	return order.budget - total()

## Põe mais uma unidade. Devolve "" se deu certo, ou o aviso do Seu Zé (nada muda).
func add(id: StringName) -> String:
	if not PRODUCTS.has(id):
		return ""
	if total() + price(id) > order.budget:
		return "Não cabe nos cinco reais!"
	counts[id] = count(id) + 1
	return ""

## Tira uma unidade (devolve false se não havia).
func remove(id: StringName) -> bool:
	if count(id) <= 0:
		return false
	if count(id) == 1:
		counts.erase(id)
	else:
		counts[id] = count(id) - 1
	return true

## Põe ou tira o produto (um só): se já está na sacola, tira tudo; senão põe uma unidade.
func toggle(id: StringName) -> String:
	if not PRODUCTS.has(id):
		return ""
	if has(id):
		counts.erase(id)
		return ""
	return add(id)

## Liga/desliga a bala (se cabe nos cinco reais).
func toggle_bala() -> String:
	if not bala and total() + BALA_PRICE > order.budget:
		return "Não cabe nos cinco reais!"
	bala = not bala
	return ""

## Falta algo do pedido ou sobrou algo (ou unidade a mais)? "" = pode ir ao caixa.
func checkout_error() -> String:
	for it in order.items:
		var id: StringName = it["id"]
		var want := int(it["qty"])
		if count(id) < want:
			if want == 1:
				return "Falta pôr na sacola: %s." % product_name(id).to_lower()
			return "Falta na sacola: %s (%d de %d)." % [product_name(id).to_lower(), count(id), want]
	for id in counts:
		if order.quantity(id) == 0:
			return "Tire da sacola: %s." % product_name(id).to_lower()
		if count(id) > order.quantity(id):
			return "Tem demais na sacola: %s (%d, pediu %d)." % [product_name(id).to_lower(), count(id), order.quantity(id)]
	return ""
