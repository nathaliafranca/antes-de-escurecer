class_name CarryRegistry
extends RefCounted
## Quais itens aparecem na mão do personagem. Para carregar um item novo (ex.: sacola de compras):
## um CarryItem em data/character/ e uma linha aqui.

const ALL: Array[CarryItem] = [
	preload("res://data/character/carry_saco_lixo.tres"),
	preload("res://data/character/carry_sacola.tres"),
	preload("res://data/character/carry_regador.tres"),
]

static func find(item_id: StringName) -> CarryItem:
	for c in ALL:
		if c.item_id == item_id:
			return c
	return null

## O item da mão: o primeiro do inventário que tem aparência de carregar (null = mãos vazias).
static func held(inventory: Inventory) -> CarryItem:
	for id in inventory.items().keys():
		var c := find(id)
		if c != null:
			return c
	return null
