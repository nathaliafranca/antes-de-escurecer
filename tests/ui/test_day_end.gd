extends GutTest
## Fim de dia no jogo: tela de resumo, jogador parado, dormir e começar o dia seguinte.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var screen: DayEndScreen

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	screen = street.get_node("DayEndScreen")
	screen.input_delay_ms = 0
	await wait_physics_frames(2)

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func _state() -> StringName:
	return player.get_node("StateMachine").current_state.name

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func test_escurecer_mostra_o_resumo_e_para_o_jogador():
	GameClock.tick(1000.0)
	await wait_physics_frames(2)
	assert_true(screen.visible)
	assert_eq(screen.title.text, "Fim do dia 1")
	assert_string_contains(screen.body.text, "Escureceu")
	assert_eq(_state(), &"Interacting")

func test_jogador_andando_para_quando_o_dia_acaba():
	Input.action_press("move_right")
	await wait_physics_frames(5)
	GameClock.tick(1000.0)
	await wait_physics_frames(2)
	var pos := player.position
	await wait_physics_frames(10)
	assert_eq(player.position, pos)

func test_resumo_traz_o_que_o_jogador_tem():
	GameState.inventory.add(&"prego")
	GameClock.tick(1000.0)
	assert_string_contains(screen.body.text, "Prego ×1")

func test_paciencia_zero_mostra_o_motivo():
	GameState.patience.change(-1000.0, &"teste")
	assert_string_contains(screen.body.text, "perdeu a paciência")

func test_dormir_comeca_o_dia_seguinte_e_devolve_o_controle():
	GameState.inventory.add(&"prego")
	player.position = Vector2(300, 200)
	GameClock.tick(1000.0)
	await wait_physics_frames(2)
	await _press_interact()
	assert_false(screen.visible)
	assert_eq(GameState.day, 2)
	assert_eq(GameClock.model.whole_minutes(), 8 * 60)
	assert_false(GameClock.day_over)
	assert_eq(GameState.inventory.count(&"prego"), 1, "inventário continua")
	assert_eq(player.position, MapLayout.load_file(street.layout_path).spawn_position())
	assert_eq(_state(), &"Idle")
	assert_string_contains(street.get_node("HUD/Clock").text, "Dia 2")
	Input.action_press("move_right")
	await wait_physics_frames(5)
	assert_gt(player.position.x, MapLayout.load_file(street.layout_path).spawn_position().x)

func test_tela_ignora_a_tecla_logo_apos_aparecer():
	screen.input_delay_ms = 5000
	GameClock.tick(1000.0)
	await wait_physics_frames(2)
	await _press_interact()
	assert_true(screen.visible, "ainda mostrando o resumo")
	assert_eq(GameState.day, 1)

func test_hud_mostra_o_aviso_da_mae():
	var banner: Label = street.get_node("HUD/CallBanner")
	assert_false(banner.visible)
	GameClock.tick(410.0)
	await wait_physics_frames(1)
	assert_true(banner.visible)
	assert_string_contains(banner.text, "escurecendo")
