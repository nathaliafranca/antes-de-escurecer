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

func _state() -> StringName:
	return player.get_node("StateMachine").current_state.name

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _go_to_casa() -> void:
	player.position = MapLayout.cell_center(Vector2i(16, 9))
	await wait_physics_frames(3)

func _go_to_vizinho() -> void:
	player.position = street.get_node("Objects/vizinho").position
	await wait_physics_frames(3)

func test_objetos_foram_criados_no_mapa():
	assert_eq(street.get_node("Objects").get_child_count(), 7)

func test_perto_da_casa_o_alvo_e_a_casa_e_aparece_o_prompt():
	await _go_to_casa()
	var detector: InteractionDetector = player.get_node("InteractionDetector")
	assert_not_null(detector.target)
	assert_eq(detector.target.data.id, &"orelhao")
	var prompt: Label = street.get_node("HUD/Prompt")
	assert_true(prompt.visible)
	assert_eq(prompt.text, "E: Usar o orelhão")

func test_longe_de_tudo_nao_ha_alvo_e_interagir_nao_faz_nada():
	var detector: InteractionDetector = player.get_node("InteractionDetector")
	assert_null(detector.target)
	assert_false(street.get_node("HUD/Prompt").visible)
	await _press_interact()
	assert_eq(_state(), &"Idle")
	assert_false(street.get_node("DialogBox").visible)

func test_interagir_abre_dialogo_e_prende_o_jogador():
	await _go_to_vizinho()
	await _press_interact()
	assert_eq(_state(), &"Interacting")
	var box: DialogBox = street.get_node("DialogBox")
	assert_true(box.visible)
	var prompt: Label = street.get_node("HUD/Prompt")
	assert_false(prompt.visible, "prompt some durante o diálogo")
	var pos := player.position
	Input.action_press("move_right")
	await wait_physics_frames(10)
	assert_eq(player.position, pos, "não anda durante o diálogo")

func test_dialogo_avanca_e_fecha_devolvendo_o_controle():
	await _go_to_vizinho()
	await _press_interact()                       # abre (fala 1)
	var box: DialogBox = street.get_node("DialogBox")
	var first: String = box.text_flat
	await _press_interact()                       # fala 2
	assert_ne(box.text_flat, first)
	assert_true(box.visible)
	await _press_interact()                       # fecha
	assert_false(box.visible)
	assert_eq(_state(), &"Idle")
	Input.action_press("move_right")
	await wait_physics_frames(5)
	assert_gt(player.position.x, street.get_node("Objects/vizinho").position.x)

func test_afastar_limpa_o_alvo():
	await _go_to_casa()
	player.position = street.get_node("Objects").get_child(0).position + Vector2(80, 0)
	await wait_physics_frames(3)
	var detector: InteractionDetector = player.get_node("InteractionDetector")
	assert_null(detector.target)

func test_hud_mostra_relogio_paciencia_e_espacos_do_inventario():
	assert_string_contains(street.get_node("HUD/Clock").text, "08:00")
	assert_eq(street.get_node("HUD/PatienceBox/Bar").value, GameState.patience.max_value)
	assert_eq(street.get_node("HUD/InventoryBar").get_child_count(), GameState.inventory.capacity)

func test_hud_acompanha_o_tempo_e_a_paciencia():
	GameClock.tick(100.0)
	await wait_physics_frames(1)
	assert_false("08:00" in street.get_node("HUD/Clock").text)
	assert_lt(street.get_node("HUD/PatienceBox/Bar").value, GameState.patience.max_value)
