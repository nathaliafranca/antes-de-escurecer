class_name ShoppingOrder
extends RefCounted
## O pedido de compras da vó num dia (lógica pura): quais produtos e quantas unidades, dentro dos
## R$ 5. O dia 1 é a lista de sempre (açúcar, café e margarina); nos outros dias o pedido muda,
## rodando por `POOL`. Todos custam no máximo R$ 4,90 (a bala de R$ 0,10 sempre cabe). Provisório.

const BUDGET := 500
## Pedidos prontos: {title, items: [{id, qty}]}. O primeiro é o do dia 1.
const POOL: Array[Dictionary] = [
	{"items": [{"id": &"acucar", "qty": 1}, {"id": &"cafe", "qty": 1}, {"id": &"margarina", "qty": 1}]},          # 440
	{"items": [{"id": &"pao_frances", "qty": 6}, {"id": &"cafe", "qty": 1}, {"id": &"margarina", "qty": 1}]},     # 470
	{"items": [{"id": &"tubaina", "qty": 2}, {"id": &"margarina", "qty": 2}, {"id": &"pao_frances", "qty": 3}]},  # 475
	{"items": [{"id": &"acucar", "qty": 2}, {"id": &"cafe", "qty": 1}]},                                         # 450
	{"items": [{"id": &"pao_frances", "qty": 8}, {"id": &"tubaina", "qty": 2}, {"id": &"margarina", "qty": 1}]},  # 490
]

var items: Array[Dictionary] = []
var budget := BUDGET

static func default_order() -> ShoppingOrder:
	return from_pool(0)

static func from_pool(index: int) -> ShoppingOrder:
	var o := ShoppingOrder.new()
	for it in POOL[index]["items"]:
		o.items.append({"id": it["id"], "qty": int(it["qty"])})
	return o

## O pedido do dia `day` (1 = o de sempre; depois roda pelos outros, sempre o mesmo para o mesmo dia).
static func for_day(day: int) -> ShoppingOrder:
	if day <= 1:
		return default_order()
	return from_pool(1 + (day - 2) % (POOL.size() - 1))

func quantity(id: StringName) -> int:
	for it in items:
		if it["id"] == id:
			return int(it["qty"])
	return 0

func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for it in items:
		out.append(it["id"])
	return out

func is_default() -> bool:
	return to_dict() == default_order().to_dict()

## Quanto custa o pedido, em centavos.
func cost() -> int:
	var total := 0
	for it in items:
		total += ShoppingCart.price(it["id"]) * int(it["qty"])
	return total

## "6 × Pão francês", uma linha por produto.
func lines() -> Array[String]:
	var out: Array[String] = []
	for it in items:
		out.append("%d × %s" % [int(it["qty"]), ShoppingCart.product_name(it["id"])])
	return out

func to_dict() -> Dictionary:
	var arr: Array = []
	for it in items:
		arr.append({"id": String(it["id"]), "qty": int(it["qty"])})
	return {"items": arr, "budget": budget}

func from_dict(d: Dictionary) -> void:
	items.clear()
	for it in d.get("items", []):
		var id := StringName(str(it.get("id", "")))
		if ShoppingCart.PRODUCTS.has(id) and int(it.get("qty", 0)) > 0:
			items.append({"id": id, "qty": int(it["qty"])})
	budget = int(d.get("budget", BUDGET))
	if items.is_empty():
		items = default_order().items
