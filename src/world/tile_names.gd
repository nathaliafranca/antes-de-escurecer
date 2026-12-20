class_name TileNames
extends RefCounted
## Índice nome → coordenada no atlas, lido dos dados customizados do TileSet ("name").
## Assim o jogo não depende do JSON do atlas em tempo de execução (nem na build exportada).

## Devolve {nome: Vector2i} das peças da fonte `source_id`.
static func index(tile_set: TileSet, source_id: int) -> Dictionary:
	var result := {}
	var source := tile_set.get_source(source_id) as TileSetAtlasSource
	if source == null:
		return result
	for i in source.get_tiles_count():
		var coords := source.get_tile_id(i)
		var tile_name: String = source.get_tile_data(coords, 0).get_custom_data("name")
		if tile_name != "":
			result[tile_name] = coords
	return result
