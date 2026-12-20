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
	var view := Vector2i(
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	assert_eq(view, Vector2i(480, 270), "resolução base do jogo")
	assert_gt(m.size.x * TILE, view.x, "mapa mais largo que a tela")
	assert_gt(m.size.y * TILE, view.y, "mapa mais alto que a tela (senão a câmera desalinha)")
	assert_ne(m.spawn, Vector2i.ZERO)

func test_letras_minusculas_viram_objetos_sobre_calcada():
	var m := MapLayout.parse("-c-\n-o-")
	assert_eq(m.objects.size(), 2)
	assert_eq(m.objects[0].symbol, "c")
	assert_eq(m.objects[0].cell, Vector2i(1, 0))
	assert_eq(m.cells[Vector2i(1, 0)], 2, "o tile sob o objeto é calçada")
	assert_eq(m.errors.size(), 0)

func test_digitos_viram_objetos_sobre_grama():
	var m := MapLayout.parse("..1..")
	assert_eq(m.objects.size(), 1)
	assert_eq(m.objects[0].symbol, "1")
	assert_eq(m.cells[Vector2i(2, 0)], 0, "o tile sob o objeto é grama")

func test_rua_tem_os_objetos_do_mvp():
	var m := MapLayout.load_file("res://data/maps/rua_01.txt")
	var symbols := []
	for o in m.objects:
		symbols.append(o.symbol)
	symbols.sort()
	assert_eq(symbols, ["1", "c", "e", "l", "m", "o", "v"])

const TILE := MapLayout.TILE_SIZE
