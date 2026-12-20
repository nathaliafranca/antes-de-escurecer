extends GutTest

func test_le_tamanho_do_mapa():
	var m := MapLayout.parse("T..\n.P.\n")
	assert_eq(m.size, Vector2i(3, 2))
	assert_eq(m.pixel_size(), Vector2i(48, 32))

func test_mapeia_caracteres_para_tiles():
	var m := MapLayout.parse(".=-#T")
	assert_eq(m.cells[Vector2i(0, 0)], 0)
	assert_eq(m.cells[Vector2i(1, 0)], 1)
	assert_eq(m.cells[Vector2i(2, 0)], 2)
	assert_eq(m.cells[Vector2i(3, 0)], 3)
	assert_eq(m.cells[Vector2i(4, 0)], 4)

func test_encontra_o_spawn_e_centraliza_no_tile():
	var m := MapLayout.parse("...\n.P.\n")
	assert_eq(m.spawn, Vector2i(1, 1))
	assert_eq(m.spawn_position(), Vector2(24, 24))

func test_caractere_desconhecido_gera_erro():
	var m := MapLayout.parse(".?.")
	assert_eq(m.errors.size(), 1)

func test_mapa_da_rua_e_valido():
	var m := MapLayout.load_file("res://data/maps/rua_01.txt")
	assert_eq(m.errors.size(), 0)
	assert_gt(m.size.x * TILE, 320, "mapa maior que a tela, para a câmera ter o que mostrar")
	assert_ne(m.spawn, Vector2i.ZERO)

const TILE := MapLayout.TILE_SIZE
