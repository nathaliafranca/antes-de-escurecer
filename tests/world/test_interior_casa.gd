extends GutTest
## A casa por dentro: transição, andar, colisão, conversas, objetos e a lógica da mãe (M7).

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var manager: AreaManager
var mother: MotherController
var rolls := 0

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	manager = street.get_node("AreaManager")
	mother = street.get_node("MotherController")
	manager.fade_seconds = 0.0
	street.get_node("DayEndScreen").input_delay_ms = 0
	GameState.summons_schedule.clear()
	rolls = 0
	mother.roll_provider = func() -> float:
		rolls += 1
		return 0.99
	await wait_physics_frames(2)

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down", "interact"]:
		Input.action_release(a)

# --- ajudantes ---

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

func _enter_house() -> void:
	player.position = street.get_node("Objects/casa").position
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)

func _stand_at(interaction_center: Vector2) -> void:
	# em pé logo abaixo do ponto de interação (a base do objeto fica acima)
	player.position = interaction_center + Vector2(0, 4)
	await wait_physics_frames(4)

func _object(key: String) -> Interactable:
	return manager.interior.objects.get_node("casa_%s" % key)

func _target() -> Interactable:
	return player.get_node("InteractionDetector").target

# --- entrada e saída ---

func test_porta_da_rua_leva_para_dentro_e_a_rua_sai_da_arvore():
	await _enter_house()
	assert_eq(manager.current, &"casa")
	assert_not_null(manager.interior)
	assert_null(street.get_node_or_null("Objects"), "objetos da rua guardados")
	assert_null(street.get_node_or_null("Ground"))
	assert_null(street.get_node_or_null("Structures"))
	assert_eq(player.get_parent(), manager.interior.entities, "o jogador mora na sala (y-sort)")
	assert_true(manager.interior.entities.y_sort_enabled)

func test_jogador_nasce_na_entrada_virado_para_cima_e_camera_fixa_na_tela():
	await _enter_house()
	assert_eq(player.position, Vector2(176, 167))
	assert_eq(player.facing, Vector2.UP)
	var cam: Camera2D = player.get_node("Camera2D")
	assert_eq([cam.limit_left, cam.limit_top, cam.limit_right, cam.limit_bottom], [0, 0, 480, 270])
	assert_true(cam.is_current())
	assert_eq(manager.interior.position, Vector2(64, 40))

func test_estado_do_jogo_e_preservado_na_transicao():
	GameState.inventory.add(&"prego", 2)
	GameState.patience.change(-17.0, &"teste")
	GameState.chinelo.on_walked(1000.0)
	var minutes_before := GameClock.model.minutes
	var patience := GameState.patience.value
	await _enter_house()
	await _close_dialog()
	assert_eq(GameState.inventory.count(&"prego"), 2)
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	assert_almost_eq(GameState.patience.value, patience, 0.5)
	assert_almost_eq(GameClock.model.minutes, minutes_before, 0.5, "o tempo não passa no fade")
	for n in ["HUD", "DialogBox", "DayEndScreen"]:
		assert_not_null(street.get_node_or_null(n), n)
	assert_string_contains(street.get_node("HUD/Clock").text, "Dia 1")

func test_relogio_fica_congelado_durante_a_transicao_e_solta_depois():
	manager.fade_seconds = 0.3
	player.position = street.get_node("Objects/casa").position
	await wait_physics_frames(3)
	await _press_interact()
	await wait_physics_frames(4)
	assert_true(manager.busy)
	assert_true(GameClock.frozen)
	var before := GameClock.model.minutes
	GameClock.tick(50.0)
	assert_eq(GameClock.model.minutes, before)
	await _wait_until(func(): return not manager.busy, 200)
	assert_false(GameClock.frozen)
	assert_eq(player.process_mode, Node.PROCESS_MODE_INHERIT)

func test_voltar_restaura_a_rua_na_mesma_ordem_e_o_jogador_perto_da_porta():
	var door: Vector2 = street.get_node("Objects/casa").position
	var order := ["Ground", "Structures", "Objects", "Player"]
	player.position = door
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await _close_dialog()
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	await wait_physics_frames(3)
	assert_eq(player.get_parent(), street)
	assert_eq(player.position, door)
	assert_eq(player.facing, Vector2.DOWN)
	var last := -1
	for n in order:
		var idx := street.get_node(n).get_index()
		assert_gt(idx, last, n)
		last = idx
	assert_eq(player.get_node("Camera2D").limit_right, 48 * 16)
	assert_null(manager.interior)
	assert_true(player.get_node("Camera2D").is_current())

func test_estado_da_rua_continua_como_estava_ao_voltar():
	var nail: Node = street.get_node("Objects/prego_chao")
	GameState.inventory.add(&"prego")
	nail.queue_free()   # como se já tivesse sido pego
	await wait_physics_frames(2)
	await _enter_house()
	await _close_dialog()
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	assert_null(street.get_node_or_null("Objects/prego_chao"), "o prego pego não volta")
	assert_eq(GameState.inventory.count(&"prego"), 1)

func test_o_orelhao_abre_o_telefone_e_nao_leva_para_dentro():
	var orelhao: Node2D = street.get_node("Objects/orelhao")
	player.position = orelhao.position
	await wait_physics_frames(3)
	await _press_interact()
	await wait_physics_frames(4)
	assert_eq(manager.current, &"rua")
	var screen: PhoneScreen = street.get_node("PhoneScreen")
	assert_true(screen.is_open())
	screen.booth.exit_now()

func test_nao_entra_duas_vezes_nem_sai_estando_na_rua():
	manager.return_to_street()
	assert_eq(manager.current, &"rua")
	await _enter_house()
	manager.go_to(&"casa")
	await wait_physics_frames(3)
	assert_eq(manager.current, &"casa")

# --- montagem da sala ---

func test_sala_montada_chao_objetos_personagens_e_paredes():
	await _enter_house()
	var inter := manager.interior
	assert_eq(inter.floor_layer.get_used_cells().size(), 22 * 12)
	var names: Array = []
	for c in inter.entities.get_children():
		names.append(String(c.name))
	for n in ["sofa_florido", "tv_tubo", "mesa_xadrez", "geladeira_imas", "mae", "avo", "Player"]:
		assert_true(n in names, n)
	assert_eq(inter.walls.get_child_count(), 6)
	assert_eq(inter.npcs.size(), 2)
	assert_eq(inter.exit_area.get_child_count(), 1)

func test_os_objetos_com_texto_os_dois_personagens_e_os_dois_novos_tem_interacao():
	await _enter_house()
	var ids: Array = []
	for c in manager.interior.objects.get_children():
		ids.append(String(c.data.id))
	ids.sort()
	assert_eq(ids, ["casa:avo", "casa:cadeira_cafe", "casa:filtro_barro", "casa:fogao", "casa:geladeira", "casa:mae",
			"casa:mesa_cafe", "casa:pia", "casa:porta_quarto", "casa:radio_relogio", "casa:sofa", "casa:telefone",
			"casa:tv", "casa:ventilador"])
	for c in manager.interior.objects.get_children():
		assert_eq(c.data.visual_rect.size, Vector2.ZERO, "sem retângulo provisório")

# --- andar lá dentro ---

func test_anda_na_sala_e_a_tv_e_o_sofa_bloqueiam():
	await _enter_house()
	await _close_dialog()
	player.speed = 200.0
	player.position = Vector2(30, 95)           # abaixo da TV (base em y=74)
	Input.action_press("move_up")
	await wait_physics_frames(30)
	Input.action_release("move_up")
	assert_gt(player.position.y, 74.0, "a TV segura (a base do objeto é y=74)")
	player.position = Vector2(176, 167)
	Input.action_press("move_right")
	await wait_physics_frames(20)
	Input.action_release("move_right")
	assert_gt(player.position.x, 176.0, "anda livre pelo piso")

func test_paredes_seguram_dentro_do_piso():
	await _enter_house()
	await _close_dialog()
	player.speed = 300.0
	for dir in [["move_left", "x", 12.0, 1], ["move_right", "x", 346.0, -1], ["move_up", "y", 54.0, 1]]:
		player.position = Vector2(176, 150)
		Input.action_press(dir[0])
		await wait_physics_frames(60)
		Input.action_release(dir[0])
		var v: float = player.position.x if dir[1] == "x" else player.position.y
		if dir[3] == 1:
			assert_gte(v, dir[2] - 0.5, "%s: não passou da parede" % dir[0])
		else:
			assert_lte(v, dir[2] + 0.5, "%s: não passou da parede" % dir[0])

func test_nao_sai_sozinho_ao_nascer_na_sala():
	await _enter_house()
	await wait_physics_frames(40)
	assert_eq(manager.current, &"casa")

func test_andar_ate_o_tapete_leva_de_volta_para_a_rua():
	await _enter_house()
	await _close_dialog()
	Input.action_press("move_down")
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy, 200)
	Input.action_release("move_down")
	assert_eq(manager.current, &"rua", "o tapete é a saída")
	assert_eq(player.get_parent(), street)

# --- objetos e conversas ---

func test_objeto_mostra_o_prompt_e_conta_a_fala_provisoria():
	await _enter_house()
	await _close_dialog()
	var tv := _object("tv")
	await _stand_at(tv.global_position - manager.interior.global_position + Vector2(0, 0))
	assert_eq(_target(), tv)
	assert_eq(street.get_node("HUD/Prompt").text, "E: Ligar a TV")
	await _press_interact()
	assert_true(street.get_node("ChoiceMenu").is_open(), "a TV oferece ligar ou olhar a estante")
	street.get_node("ChoiceMenu").cancel()

func test_radio_relogio_diz_a_hora_do_jogo():
	await _enter_house()
	await _close_dialog()
	var radio := _object("radio_relogio")
	await _stand_at(radio.position)
	await _press_interact()
	assert_string_contains(_box().text_flat, ClockModel.format_minutes(GameClock.model.whole_minutes()))

func test_filtro_de_barro_da_agua_sem_sortear_a_trava_de_novo():
	GameClock.tick(370.0)                                    # ~17:41: depois do horário da água
	await _enter_house()
	var after_entry := rolls
	assert_eq(after_entry, 1, "a água é sorteada uma única vez, ao entrar")
	await _close_dialog()
	await _stand_at(_object("filtro_barro").position)
	await _press_interact()
	assert_string_contains(_box().text_flat, "filtro de barro")
	await _close_dialog()
	assert_eq(rolls, after_entry, "beber no filtro não sorteia de novo")
	assert_false(GameClock.day_over)

func test_avo_conversa_gira_as_falas_e_vira_para_o_jogador():
	await _enter_house()
	await _close_dialog()
	var avo := manager.interior.npc(&"avo")
	var obj := _object("avo")
	assert_eq(avo.current_row(), SpriteDirection.DOWN)
	await _stand_at(obj.position + Vector2(24, 8))           # à direita dela
	assert_eq(_target(), obj)
	assert_eq(street.get_node("HUD/Prompt").text, "E: Falar com a avó")
	await _press_interact()
	var first: String = _box().text_flat
	assert_ne(first, "")
	assert_eq(avo.current_row(), SpriteDirection.RIGHT, "virou para quem falou")
	await _close_dialog()
	assert_eq(avo.current_row(), SpriteDirection.DOWN, "volta a olhar para baixo")
	await _press_interact()
	assert_ne(_box().text_flat, first, "a segunda conversa usa a próxima fala")

func test_mae_pede_o_lixo_ao_entrar_e_lembra_na_conversa():
	await _enter_house()
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)
	assert_string_contains(_box().text_flat, "lixo")
	await _close_dialog()
	var mae := _object("mae")
	await _stand_at(mae.position + Vector2(-24, 8))
	assert_eq(street.get_node("HUD/Prompt").text, "E: Falar com a mãe")
	await _press_interact()
	assert_string_contains(_box().text_flat, "Já levou o lixo")
	assert_eq(GameState.chore.state, ChoreQuest.ASKED, "conversar não muda a tarefa")

func test_mae_reconhece_o_lixo_na_conversa_sem_precisar_sair_e_entrar():
	await _enter_house()
	await _close_dialog()
	GameState.chore.throw_bag(GameState.inventory)
	GameState.patience.change(-30.0, &"teste")
	var antes := GameState.patience.value
	await _stand_at(_object("mae").position + Vector2(-24, 8))
	await _press_interact()
	assert_eq(GameState.chore.state, ChoreQuest.REWARDED)
	assert_almost_eq(GameState.patience.value, antes + 20.0, 1.0)

func test_logica_da_mae_roda_uma_vez_por_entrada():
	GameState.start_summons()
	await _enter_house()
	assert_false(GameState.summons.active, "atendeu o chamado ao entrar")
	await _close_dialog()
	await _stand_at(_object("mae").position + Vector2(-24, 8))
	await _press_interact()
	await _close_dialog()
	assert_eq(rolls, 0, "antes das 17:30 nem sorteia")
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	await _enter_house()    # nova entrada = nova rodada
	assert_string_contains(_box().text_flat, "lixo")

func test_dialogo_dentro_de_casa_pausa_o_relogio_e_prende_o_jogador():
	await _enter_house()
	assert_true(GameClock.paused)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Interacting")
	var pos := player.position
	Input.action_press("move_left")
	await wait_physics_frames(10)
	Input.action_release("move_left")
	assert_eq(player.position, pos)
	await _close_dialog()
	assert_false(GameClock.paused)

# --- fim de dia dentro de casa ---

func test_mae_segura_em_casa_o_dia_acaba_dentro_e_o_novo_dia_comeca_na_rua():
	GameClock.tick(370.0)
	mother.roll_provider = func() -> float: return 0.0     # azar: a mãe segura
	await _enter_house()
	assert_string_contains(_box().text_flat, "beber água")
	assert_false(GameClock.day_over, "o dia só acaba depois da fala")
	await _close_dialog()
	await wait_physics_frames(2)
	assert_true(GameClock.day_over)
	assert_eq(manager.current, &"casa", "o dia acabou com o jogador em casa")
	GameState.inventory.add(&"prego")
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_eq(manager.current, &"rua", "um novo dia sempre começa na rua")
	assert_eq(player.get_parent(), street)
	assert_eq(player.position, MapLayout.load_file(street.layout_path).spawn_position())
	assert_eq(GameState.inventory.count(&"prego"), 1)
	assert_not_null(street.get_node_or_null("Objects/casa"))
