class_name ItemDB
extends RefCounted
## Consulta de itens por id. Lista explícita (e não DirAccess) para funcionar em build web.

const ALL: Array[ItemData] = [
	preload("res://data/items/prego.tres"),
	preload("res://data/items/cartao_telefonico.tres"),
	preload("res://data/items/saco_lixo.tres"),
	preload("res://data/items/lista_vo.tres"),
	preload("res://data/items/nota_cinco.tres"),
	preload("res://data/items/moeda_50.tres"),
	preload("res://data/items/moeda_10.tres"),
	preload("res://data/items/moeda_100.tres"),
	preload("res://data/items/chiclete.tres"),
	preload("res://data/items/pirulito.tres"),
	preload("res://data/items/pacoca.tres"),
	preload("res://data/items/geladinho.tres"),
	preload("res://data/items/salgadinho.tres"),
	preload("res://data/items/picole.tres"),
	preload("res://data/items/figurinha.tres"),
	preload("res://data/items/disco.tres"),
	preload("res://data/items/gude.tres"),
	preload("res://data/items/pedra.tres"),
	preload("res://data/items/manga.tres"),
	preload("res://data/items/regador_vo.tres"),
	preload("res://data/items/lanche.tres"),
	preload("res://data/items/troco_50.tres"),
	preload("res://data/items/troco_10.tres"),
	preload("res://data/items/sacola_compras.tres"),
	preload("res://data/items/bala.tres"),
	preload("res://data/items/caixa_natal.tres"),
	preload("res://data/items/lista_mae.tres"),
	preload("res://data/items/sacola_natal.tres"),
]

static func find(item_id: StringName) -> ItemData:
	for item in ALL:
		if item.id == item_id:
			return item
	return null
