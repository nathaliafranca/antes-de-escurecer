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
## O que a vó pediu.
const LIST: Array[StringName] = [&"acucar", &"cafe", &"margarina"]

var selected: Array[StringName] = []
var bala := false

## Preços fora do balcão que usam o mesmo cadastro (picolé do sorveteiro: R$ 0,50 é proposta).
const EXTRA_PRICES := {&"picole": 50, &"chiclete": 10, &"pirulito": 20, &"pacoca": 30, &"geladinho": 50, &"salgadinho": 80}

static func price_of(id: StringName) -> int:
	return EXTRA_PRICES[id] if EXTRA_PRICES.has(id) else price(id)

static func price(id: StringName) -> int:
	return int(PRODUCTS[id]["price"])

static func product_name(id: StringName) -> String:
	return PRODUCTS[id]["name"]

func has(id: StringName) -> bool:
	return id in selected

## Soma dos produtos escolhidos (sem a bala).
func subtotal() -> int:
	var total := 0
	for id in selected:
		total += price(id)
	return total

## Total a pagar (produtos + bala, se levar).
func total() -> int:
	return subtotal() + (BALA_PRICE if bala else 0)

func change() -> int:
	return BUDGET - total()

## Põe ou tira um produto. Devolve "" se deu certo, ou o aviso do Seu Zé (nada muda).
func toggle(id: StringName) -> String:
	if not PRODUCTS.has(id):
		return ""
	if has(id):
		selected.erase(id)
		return ""
	if total() + price(id) > BUDGET:
		return "Não cabe nos cinco reais!"
	selected.append(id)
	return ""

## Liga/desliga a bala (cabe sempre: o pedido todo custa R$ 4,40).
func toggle_bala() -> String:
	if not bala and total() + BALA_PRICE > BUDGET:
		return "Não cabe nos cinco reais!"
	bala = not bala
	return ""

## Falta algo da lista ou sobrou algo fora dela? "" = pode ir ao caixa.
func checkout_error() -> String:
	for id in LIST:
		if not has(id):
			return "Falta pôr na sacola: %s." % product_name(id).to_lower()
	for id in selected:
		if id not in LIST:
			return "Tire da sacola: %s." % product_name(id).to_lower()
	return ""
