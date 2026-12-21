extends GutTest
## A mercearia por dentro: entrar, andar, o balcão sólido e o vendedor.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var manager: AreaManager

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	street.get_node("DayEndScreen").input_delay_ms = 0
	GameState.summons_schedule.clear()
	await wait_physics_frames(2)

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_until(cond: Callable, max_frames: int = 150) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _box() -> DialogBox:
	return street.get_node("DialogBox")

func _close_dialog() -> void:
	var n := 0
	while _box().visible and n < 8:
		await _press_interact()
		n += 1

func _enter() -> void:
	player.position = street.get_node("Objects/mercearia").position
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return manager.current == &"mercearia" and not manager.busy)
	await wait_physics_frames(3)

func _object(key: String) -> Interactable:
	return manager.interior.objects.get_node("mercearia_%s" % key)

func _stand_below(key: String) -> void:
	player.position = _object(key).position + Vector2(0, 4)
	await wait_physics_frames(4)

func _target() -> Interactable:
	return player.get_node("InteractionDetector").target

# --- dados ---

func test_dados_da_mercearia_nove_objetos_e_um_vendedor():
	var room := InteriorData.for_area(&"mercearia")
	assert_eq(room.props.filter(func(p): return p.kind == "prop").size(), 9)
	assert_eq(room.props.filter(func(p): return p.kind == "npc").size(), 1)
	assert_eq(room.spawn, Vector2(176, 167))
	assert_eq(room.size, Vector2i(352, 192))

func test_todo_ponto_de_interacao_da_mercearia_tem_texto():
	for p in InteriorData.for_area(&"mercearia").props:
		if p.interaction_id != &"":
			assert_ne(InteriorTexts.prompt(&"mercearia", p.interaction_id), "", "sem texto: %s" % p.interaction_id)

# --- entrada e saída ---

func test_a_porta_da_mercearia_leva_para_dentro_e_o_prompt_e_entrar():
	player.position = street.get_node("Objects/mercearia").position
	await wait_physics_frames(3)
	assert_eq(street.get_node("HUD/Prompt").text, "E: Entrar na mercearia")
	await _enter()
	assert_eq(manager.current, &"mercearia")
	assert_eq(player.position, Vector2(176, 167))
	assert_eq(player.get_parent(), manager.interior.entities)

func test_entrar_nao_dispara_a_mae_nem_abre_dialogo():
	GameState.start_summons()
	await _enter()
	assert_false(_box().visible, "a mercearia não começa com conversa")
	assert_eq(GameState.chore.state, ChoreQuest.NOT_ASKED, "a tarefa da mãe é só em casa")
	assert_true(GameState.summons.active, "o chamado da mãe continua valendo na rua")

func test_estado_preservado_e_volta_pelo_tapete():
	GameState.inventory.add(&"prego", 3)
	var patience := GameState.patience.value
	await _enter()
	assert_eq(GameState.inventory.count(&"prego"), 3)
	Input.action_press("move_down")
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy, 200)
	Input.action_release("move_down")
	assert_eq(manager.current, &"rua")
	assert_eq(GameState.inventory.count(&"prego"), 3)
	assert_almost_eq(GameState.patience.value, patience, 0.5)

func test_casa_e_mercearia_em_sequencia_sem_deixar_lixo():
	player.position = street.get_node("Objects/casa").position
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await _close_dialog()
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	await wait_physics_frames(2)
	await _enter()
	assert_eq(manager.current, &"mercearia")
	assert_eq(manager.interior.data.id, &"mercearia")
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	await wait_physics_frames(2)
	var layers := 0
	for c in street.get_children():
		if c is Interior:
			layers += 1
	assert_eq(layers, 0, "nenhuma sala sobrando")
	assert_not_null(street.get_node_or_null("Objects/casa"))

# --- balcão e vendedor ---

func test_balcao_e_solido_e_o_vendedor_fica_atras_dele():
	await _enter()
	var vendor := manager.interior.npc(&"vendeiro")
	var counter := manager.interior.entities.get_node("balcao_doces")
	assert_lt(vendor.position.y, counter.position.y, "o vendedor está atrás do balcão")
	player.speed = 200.0
	player.position = Vector2(177, 140)
	Input.action_press("move_up")
	await wait_physics_frames(40)
	Input.action_release("move_up")
	assert_gt(player.position.y, counter.position.y, "o balcão segura; o jogador não chega ao vendedor")

## Seu Zé agora pergunta o que a criança quer: comprar guloseimas ou só bater papo.
func _talk_to_vendor() -> void:
	await _press_interact()
	var menu: ChoiceMenu = street.get_node("ChoiceMenu")
	var n := 0
	while not menu.is_open() and n < 60:
		await wait_physics_frames(1)
		n += 1
	menu.choose(1)
	await wait_physics_frames(3)

func test_conversa_no_balcao_nao_reabre_o_interior():
	await _enter()
	await _stand_below("mercearia")
	assert_eq(_target().data.id, &"mercearia:mercearia")
	assert_eq(street.get_node("HUD/Prompt").text, "E: Falar com o Seu Zé")
	await _talk_to_vendor()
	assert_true(_box().visible)
	assert_false(manager.busy, "não começou outra transição")
	assert_eq(manager.current, &"mercearia")
	assert_eq(manager.interior.data.id, &"mercearia")

func test_vendedor_conserva_o_dialogo_antigo_e_gira_as_falas():
	await _enter()
	await _stand_below("mercearia")
	await _talk_to_vendor()
	var first: String = _box().text_flat
	assert_string_contains(first, "troco", "o diálogo que já existia na venda")
	await _talk_to_vendor()
	assert_string_contains(_box().text_flat, "Compras: em breve")
	await _close_dialog()
	await _talk_to_vendor()
	assert_ne(_box().text_flat, first, "a segunda conversa usa outra fala")
	assert_string_contains(_box().text_flat, "caderneta")

func test_vendedor_vira_para_quem_fala_e_volta_a_olhar_para_baixo():
	await _enter()
	var vendor := manager.interior.npc(&"vendeiro")
	assert_eq(vendor.current_row(), SpriteDirection.DOWN)
	await _stand_below("mercearia")
	await _press_interact()
	assert_eq(vendor.current_row(), SpriteDirection.DOWN, "o jogador está à frente (abaixo)")
	await _close_dialog()
	assert_eq(vendor.current_row(), SpriteDirection.DOWN)

# --- objetos ---

func test_objetos_mostram_prompt_e_falas():
	await _enter()
	var expected := {"pao": ["Olhar o cesto", "Pão francês"], "tubaina": ["Olhar a geladeira", "Tubaína"],
			"picole": ["Olhar o freezer", "Picolé"], "frutas": ["Olhar as frutas", "manga"],
			"balanca": ["Olhar a balança", "dedão"], "prateleira_0": ["Olhar a prateleira", "bolacha"],
			"prateleira_1": ["Olhar a prateleira", "Arroz"]}
	for key in expected:
		await _stand_below(key)
		assert_eq(_target(), _object(key), key)
		assert_eq(street.get_node("HUD/Prompt").text, "E: %s" % expected[key][0])
		await _press_interact()
		assert_string_contains(_box().text_flat, expected[key][1])
		await _close_dialog()

func test_so_tem_interacao_o_que_tem_texto_engradado_e_cenario():
	await _enter()
	var ids: Array = []
	for c in manager.interior.objects.get_children():
		ids.append(String(c.data.id))
	ids.sort()
	assert_eq(ids, ["mercearia:balanca", "mercearia:frutas", "mercearia:mercearia", "mercearia:pao",
			"mercearia:picole", "mercearia:prateleira_0", "mercearia:prateleira_1", "mercearia:tubaina",
			"mercearia:vendeiro"])

func test_colisao_nos_objetos_o_jogador_nao_atravessa_o_freezer():
	await _enter()
	player.speed = 200.0
	var freezer := manager.interior.entities.get_node("freezer_picole")
	player.position = freezer.position + Vector2(0, 14)
	Input.action_press("move_up")
	await wait_physics_frames(30)
	Input.action_release("move_up")
	assert_gt(player.position.y, freezer.position.y - 1.0, "o freezer segura pela base")

# --- dia e pausa ---

func test_dialogo_pausa_o_relogio_e_o_novo_dia_volta_para_a_rua():
	await _enter()
	await _stand_below("mercearia")
	await _talk_to_vendor()
	assert_true(GameClock.paused)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Interacting")
	await _close_dialog()
	GameClock.end_day(&"sunset")
	await wait_physics_frames(2)
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_eq(manager.current, &"rua")
	assert_eq(player.position, MapLayout.load_file(street.layout_path).spawn_position())
