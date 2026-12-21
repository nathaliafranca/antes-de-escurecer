extends GutTest
## A rua pintada dentro do jogo: chão, transições, estruturas, colisão e ordem das camadas.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var layout: MapLayout

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	layout = MapLayout.load_file(street.layout_path)
	await wait_physics_frames(2)

func _ground_name(cell: Vector2i) -> String:
	return street.ground.get_cell_tile_data(cell).get_custom_data("name")

func _ground_mask(cell: Vector2i) -> int:
	return street.ground.get_cell_tile_data(cell).get_custom_data("mask")

func test_toda_celula_do_mapa_tem_chao():
	assert_eq(street.ground.get_used_cells().size(), layout.cells.size())

func test_calcada_asfalto_e_faixa_no_lugar_certo():
	assert_true(_ground_name(Vector2i(12, 9)).begins_with("meio_fio_norte_"))
	assert_true(_ground_name(Vector2i(12, 14)).begins_with("meio_fio_sul_"))
	assert_eq(_ground_name(Vector2i(9, 11)), "faixa_superior")
	assert_eq(_ground_name(Vector2i(9, 12)), "faixa_inferior")
	assert_eq(_ground_name(Vector2i(24, 9)), "caquinho_0")
	assert_eq(_ground_name(Vector2i(25, 9)), "caquinho_1")

func test_grama_junto_da_calcada_ganha_peca_de_transicao_e_o_miolo_e_liso():
	var borda := Vector2i(12, 15)   # grama logo abaixo da calçada sul
	assert_true(_ground_name(borda).begins_with("grama_calcada_"))
	assert_false(_ground_mask(borda) in [-1, 255], "peça de transição, com borda")
	var miolo := Vector2i(20, 19)
	assert_true(_ground_mask(miolo) in [-1, 255], "miolo da grama, sem borda: %s" % _ground_name(miolo))
	assert_true(_ground_name(miolo).begins_with("grama_"))

func test_grama_sob_os_predios_para_nao_aparecer_calcada_perto_deles():
	assert_true(_ground_name(Vector2i(8, 5)).begins_with("grama_"))

func test_estruturas_do_terreno_sao_so_a_mata_da_borda():
	assert_eq(street.structures.get_used_cells().size(), 2 * 48 + 2 * 22)
	for cell in street.structures.get_used_cells():
		assert_true(street.structures.get_cell_tile_data(cell).get_custom_data("name").begins_with("mata_"))

func test_colisao_fica_nas_estruturas_e_nao_no_chao():
	var mata := street.structures.get_cell_tile_data(Vector2i(0, 5))
	assert_eq(mata.get_collision_polygons_count(0), 1)
	assert_true(mata.get_custom_data("name").begins_with("mata_"))
	assert_null(street.structures.get_cell_tile_data(Vector2i(8, 5)), "o prédio não é mais tile: a colisão vem do cenário")
	for cell in [Vector2i(12, 9), Vector2i(12, 12), Vector2i(12, 16)]:
		assert_eq(street.ground.get_cell_tile_data(cell).get_collision_polygons_count(0), 0, "chão %s" % cell)

func test_ordem_das_camadas_chao_estruturas_objetos_jogador():
	var order := ["Ground", "Structures", "Objects", "Player"]
	var last := -1
	for n in order:
		var idx := street.get_node(n).get_index()
		assert_gt(idx, last, n)
		last = idx

func test_jogador_nao_atravessa_a_mata_nem_o_predio_e_anda_na_calcada():
	var player: Player = street.get_node("Player")
	player.position = MapLayout.cell_center(Vector2i(8, 9))
	Input.action_press("move_up")
	await wait_physics_frames(40)
	Input.action_release("move_up")
	assert_gt(player.position.y, 9 * 16.0 - 1.0, "o prédio segura")
	player.position = MapLayout.cell_center(Vector2i(3, 9))
	player.speed = 300.0
	Input.action_press("move_left")
	await wait_physics_frames(40)
	Input.action_release("move_left")
	assert_gt(player.position.x, 16.0, "a mata segura")
	var before := player.position
	Input.action_press("move_right")
	await wait_physics_frames(10)
	Input.action_release("move_right")
	assert_gt(player.position.x, before.x, "anda livre pela calçada")
