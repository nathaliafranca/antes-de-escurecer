extends GutTest
## O TileSet gerado (data/tilesets/rua.tres) tem de refletir o JSON do Codex.

const TILESET := preload("res://data/tilesets/rua.tres")
var json: Dictionary

func before_each():
	var f := FileAccess.open("res://assets/tilesets/tileset_rua.json", FileAccess.READ)
	json = JSON.parse_string(f.get_as_text())

func _source() -> TileSetAtlasSource:
	return TILESET.get_source(0) as TileSetAtlasSource

func test_atlas_16x8_de_tiles_16x16_sem_margem():
	var src := _source()
	assert_eq(TILESET.tile_size, Vector2i(16, 16))
	assert_eq(src.texture_region_size, Vector2i(16, 16))
	assert_eq(src.margins, Vector2i.ZERO)
	assert_eq(src.separation, Vector2i.ZERO)
	assert_eq(src.texture.get_size(), Vector2(256, 128))

func test_todas_as_pecas_do_json_estao_no_tileset_com_nome_e_mascara():
	var src := _source()
	assert_eq(src.get_tiles_count(), json.tiles.size(), "128 peças")
	for tile_name in json.tiles:
		var t: Dictionary = json.tiles[tile_name]
		var coords := Vector2i(int(t.atlas[0]), int(t.atlas[1]))
		assert_true(src.has_tile(coords), tile_name)
		var data := src.get_tile_data(coords, 0)
		assert_eq(data.get_custom_data("name"), tile_name)
		assert_eq(data.get_custom_data("mask"), int(t.get("mask", -1)), "máscara de %s" % tile_name)

func test_so_a_mata_e_solida():
	var src := _source()
	for tile_name in json.tiles:
		var t: Dictionary = json.tiles[tile_name]
		var data := src.get_tile_data(Vector2i(int(t.atlas[0]), int(t.atlas[1])), 0)
		var polygons := data.get_collision_polygons_count(0)
		assert_eq(polygons, 1 if t.solid else 0, "colisão de %s" % tile_name)
		if tile_name.begins_with("mata_"):
			assert_true(t.solid)

func test_terrenos_grama_e_asfalto_em_match_corners_and_sides():
	assert_eq(TILESET.get_terrain_sets_count(), 2)
	assert_eq(TILESET.get_terrain_set_mode(0), TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
	assert_eq(TILESET.get_terrain_set_mode(1), TileSet.TERRAIN_MODE_MATCH_CORNERS_AND_SIDES)
	assert_eq(TILESET.get_terrain_name(0, 0), "grama")
	assert_eq(TILESET.get_terrain_name(1, 0), "asfalto")
	var src := _source()
	for tile_name in json.tiles:
		var t: Dictionary = json.tiles[tile_name]
		var data := src.get_tile_data(Vector2i(int(t.atlas[0]), int(t.atlas[1])), 0)
		var expected := -1
		if tile_name.begins_with("grama_"):
			expected = 0
		elif tile_name.begins_with("asfalto_"):
			expected = 1
		assert_eq(data.terrain_set, expected, tile_name)

func test_cada_bit_da_mascara_vira_o_peering_bit_certo():
	var src := _source()
	var order := [TileSet.CELL_NEIGHBOR_TOP_SIDE, TileSet.CELL_NEIGHBOR_TOP_RIGHT_CORNER,
			TileSet.CELL_NEIGHBOR_RIGHT_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_RIGHT_CORNER,
			TileSet.CELL_NEIGHBOR_BOTTOM_SIDE, TileSet.CELL_NEIGHBOR_BOTTOM_LEFT_CORNER,
			TileSet.CELL_NEIGHBOR_LEFT_SIDE, TileSet.CELL_NEIGHBOR_TOP_LEFT_CORNER]   # N, NE, E, SE, S, SW, W, NW
	for tile_name in json.tiles:
		var t: Dictionary = json.tiles[tile_name]
		if not t.has("mask"):
			continue
		var data := src.get_tile_data(Vector2i(int(t.atlas[0]), int(t.atlas[1])), 0)
		for bit in 8:
			var expected := 0 if (int(t.mask) & (1 << bit)) != 0 else -1
			assert_eq(data.get_terrain_peering_bit(order[bit]), expected, "%s bit %d" % [tile_name, bit])

func test_fonte_provisoria_tem_predio_solido_e_arvore():
	var names := TileNames.index(TILESET, 1)
	assert_true(names.has("placeholder_predio"))
	assert_true(names.has("placeholder_arvore"))
	var src := TILESET.get_source(1) as TileSetAtlasSource
	assert_eq(src.get_tile_data(names["placeholder_predio"], 0).get_collision_polygons_count(0), 1)
	assert_eq(src.get_tile_data(names["placeholder_arvore"], 0).get_collision_polygons_count(0), 1)
