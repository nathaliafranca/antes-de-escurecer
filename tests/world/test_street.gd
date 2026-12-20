extends GutTest

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	await wait_physics_frames(2)

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func test_jogador_nasce_no_spawn():
	var layout := MapLayout.load_file(street.layout_path)
	assert_eq(player.position, layout.spawn_position())

func test_tiles_foram_pintados():
	assert_gt(street.ground.get_used_cells().size(), 500)

func test_camera_limitada_ao_tamanho_do_mapa():
	var cam: Camera2D = player.get_node("Camera2D")
	var layout := MapLayout.load_file(street.layout_path)
	assert_eq(cam.limit_right, layout.pixel_size().x)
	assert_eq(cam.limit_bottom, layout.pixel_size().y)

func test_construcao_bloqueia_o_jogador():
	# o spawn fica na calçada logo abaixo de uma construção (linhas 2-5)
	player.position = Vector2(8 * 16 + 8, 6 * 16 + 8)
	Input.action_press("move_up")
	await wait_physics_frames(60)
	assert_gt(player.position.y, 5 * 16.0 + 16.0 - 1.0, "não entrou na construção")

func test_borda_de_arvores_prende_o_jogador_no_mapa():
	player.speed = 300.0
	Input.action_press("move_left")
	await wait_physics_frames(120)
	assert_gt(player.position.x, 16.0, "parou na árvore da borda")
