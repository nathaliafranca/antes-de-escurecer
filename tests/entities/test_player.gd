extends GutTest

const WORLD := preload("res://src/world/test_world.tscn")
var world: Node2D
var player: Player

func before_each():
	world = WORLD.instantiate()
	add_child_autofree(world)
	player = world.get_node("Player")
	await get_tree().physics_frame

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func test_comeca_parado_em_idle():
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")

func test_anda_para_a_direita_e_vira_walk():
	var start := player.position
	Input.action_press("move_right")
	await wait_physics_frames(10)
	assert_gt(player.position.x, start.x)
	assert_eq(player.position.y, start.y)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Walk")

func test_para_ao_soltar_a_tecla():
	Input.action_press("move_right")
	await wait_physics_frames(5)
	Input.action_release("move_right")
	await wait_physics_frames(3)
	var parado := player.position
	await wait_physics_frames(5)
	assert_eq(player.position, parado)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")

func test_diagonal_nao_anda_em_dois_eixos():
	var start := player.position
	Input.action_press("move_right")
	Input.action_press("move_down")
	await wait_physics_frames(10)
	var d := player.position - start
	assert_true(is_zero_approx(d.x) or is_zero_approx(d.y))

func test_velocidade_e_configuravel():
	player.speed = 120.0
	var start := player.position
	Input.action_press("move_right")
	await wait_physics_frames(10)
	var rapido := player.position.x - start.x
	assert_gt(rapido, 60.0 * 10 / 60.0 * 1.5)

func test_nao_atravessa_a_parede():
	player.position = Vector2(150, 90)
	Input.action_press("move_right")
	await wait_physics_frames(120)
	# parede em x=200 (largura 32 -> borda esquerda 184); corpo tem meia largura 6
	assert_lt(player.position.x, 184.0)
