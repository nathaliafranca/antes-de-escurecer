extends GutTest
## Missão completa no jogo: andar → chinelo arrebenta → achar prego → consertar na cadeira.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	street.get_node("RewardScreen").input_delay_ms = 0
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

func _close_dialog() -> void:
	var box: DialogBox = street.get_node("DialogBox")
	var n := 0
	while box.visible and n < 6:
		await _press_interact()
		n += 1

func _go_to(node_pos: Vector2) -> void:
	player.position = node_pos
	await wait_physics_frames(3)

func _wait_until(cond: Callable, max_frames: int = 400) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _break_chinelo() -> void:
	EventBus.player_walked.emit(100.0)
	await wait_physics_frames(2)

func test_chinelo_arrebenta_avisa_e_deixa_mais_lento():
	await _break_chinelo()
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	var box: DialogBox = street.get_node("DialogBox")
	assert_true(box.visible)
	assert_string_contains(box.text_flat, "arrebentou")
	await _close_dialog()
	assert_eq(_state(), &"Idle")
	player.move(Vector2.RIGHT)
	assert_almost_eq(player.velocity.length(), player.speed * 0.6, 0.01)

func test_hud_mostra_o_objetivo_e_muda_quando_pega_o_prego():
	var label: Label = street.get_node("HUD/QuestLabel")
	assert_false(label.visible)
	await _break_chinelo()
	assert_false(label.visible, "o cartão de missão sai de cena enquanto o diálogo está aberto")
	await _close_dialog()
	assert_true(label.visible)
	assert_string_contains(label.text, "Achar um prego")
	GameState.inventory.add(&"prego")
	assert_string_contains(label.text, "Consertar na cadeira")

func test_missao_completa():
	await _break_chinelo()
	await _close_dialog()
	# 1) pegar o prego no mato
	var nail: Node2D = street.get_node("Objects/prego_chao")
	await _go_to(nail.position)
	await _press_interact()
	assert_eq(GameState.inventory.count(&"prego"), 1)
	await _close_dialog()
	await wait_physics_frames(2)
	assert_false(is_instance_valid(nail), "o prego saiu do mapa")
	# 2) sentar na cadeira, consertar, comemorar e receber a recompensa
	await _go_to(Vector2(88, 158))
	await _press_interact()
	var reward: RewardScreen = street.get_node("RewardScreen")
	await _wait_until(func(): return reward.visible)
	assert_eq(GameState.chinelo.state, ChineloQuest.FIXED)
	assert_eq(GameState.inventory.count(&"prego"), 0)
	await _press_interact()                         # confirma a recompensa
	await _wait_until(func(): return not street.get_node("ChairSequence").active)
	assert_eq(_state(), &"Idle")
	player.move(Vector2.RIGHT)
	assert_almost_eq(player.velocity.length(), player.speed, 0.01)

func test_cadeira_sem_prego_da_dica_e_nao_conserta():
	await _break_chinelo()
	await _close_dialog()
	await _go_to(Vector2(88, 158))
	await _press_interact()
	var box: DialogBox = street.get_node("DialogBox")
	await _wait_until(func(): return box.visible)
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	assert_string_contains(box.text_flat, "Falta um prego")
	await _close_dialog()
	await _wait_until(func(): return not street.get_node("ChairSequence").active)

func test_cadeira_com_chinelo_bom_so_conta_uma_historia():
	await _go_to(Vector2(88, 158))
	await _press_interact()
	var box: DialogBox = street.get_node("DialogBox")
	await _wait_until(func(): return box.visible)
	assert_eq(GameState.chinelo.state, ChineloQuest.IDLE)
	assert_string_contains(box.text_flat, "cadeira")
	await _close_dialog()
	await _wait_until(func(): return not street.get_node("ChairSequence").active)
