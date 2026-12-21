extends GutTest
## O chamado da mãe às 18h e 18h30, as falas contextuais e as diretrizes da autora.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var ctl: EveningCallController
var player: Player

func before_each():
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	ctl = street.get_node("EveningCallController")
	player = street.get_node("Player")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	street.get_node("MotherController").roll_provider = func() -> float: return 0.99
	await wait_physics_frames(4)

func after_each():
	GameState.start_new_game()

# --- regras puras ---

func test_chamados_as_18h_e_a_cada_10_minutos_ate_antes_das_18h30():
	var c := EveningCall.new()
	assert_eq(c.call_minutes(), [1080, 1090, 1100])

func test_primeira_fala_e_vem_pra_casa_e_as_outras_nao_repetem():
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var c := EveningCall.new(rng)
	assert_eq(c.due_messages(1079), [])
	assert_eq(c.due_messages(1080), ["Vem pra casa!"])
	var more := c.due_messages(1100)
	assert_eq(more.size(), 2)
	assert_ne(more[0], more[1])
	assert_eq(c.due_messages(1109), [], "não repete chamado já dado")

func test_portao_so_as_18h30_uma_vez_e_so_com_a_crianca_fora():
	var c := EveningCall.new()
	assert_false(c.should_go_to_gate(1109, true))
	assert_false(c.should_go_to_gate(1110, false))
	assert_true(c.should_go_to_gate(1110, true))
	c.gate_done = true
	assert_false(c.should_go_to_gate(1120, true))

# --- no jogo ---

func test_as_18h_aparece_o_balao_vem_pra_casa():
	EventBus.time_changed.emit(1080)
	assert_true(ctl.bubble.is_showing())
	assert_eq(ctl.bubble.text, "Vem pra casa!")

func test_longe_da_casa_mostra_a_direcao():
	player.position = Vector2(700, 152)
	EventBus.time_changed.emit(1080)
	assert_true(ctl.indicator.visible)
	assert_true(ctl.indicator.text.begins_with("<"))

func test_perto_da_casa_nao_precisa_de_indicacao():
	player.position = Vector2(150, 152)
	EventBus.time_changed.emit(1080)
	assert_false(ctl.indicator.visible)

func test_dentro_de_casa_nao_chama_nem_sai_ao_portao():
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	var n := 0
	while not (manager.current == &"casa" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	EventBus.time_changed.emit(1080)
	assert_false(ctl.bubble.is_showing())
	EventBus.time_changed.emit(1110)
	assert_null(ctl.mother)
	assert_false(ctl.mother_at_gate)

func test_as_18h30_a_mae_sai_ao_portao_olha_a_rua_e_da_para_falar():
	EventBus.time_changed.emit(1110)
	assert_not_null(ctl.mother)
	assert_true(ctl.mother.is_walking())
	await wait_physics_frames(30)
	assert_false(ctl.mother.is_walking())
	assert_eq(ctl.mother.current_row(), SpriteDirection.DOWN, "olha para a rua")
	assert_eq(ctl.bubble.text, "Vem pra casa agora!")
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(&"mae_portao")
	assert_eq(heard[0][0].speaker, &"mae")
	assert_eq(heard[0][0].mood, &"serio")

func test_a_mae_do_portao_nao_duplica_e_some_quando_a_crianca_entra_em_casa():
	EventBus.time_changed.emit(1110)
	EventBus.time_changed.emit(1111)
	var count := 0
	for c in street.get_children():
		if c is NpcActor and c.visible:
			count += 1
	assert_eq(count, 1, "só uma mãe no portão (e nenhum NPC duplicado)")
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	var n := 0
	while not (manager.current == &"casa" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	await wait_physics_frames(3)
	assert_false(ctl.mother_at_gate)
	assert_null(ctl.mother)
	assert_not_null(manager.interior.npc(&"mae"), "a mãe de casa continua lá dentro")

func test_novo_dia_limpa_tudo():
	EventBus.time_changed.emit(1110)
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_null(ctl.mother)
	assert_false(ctl.bubble.is_showing())
	assert_false(ctl.schedule.gate_done)

# --- falas contextuais ---

func test_vo_comenta_o_chinelo_quebrado_so_uma_vez():
	GameState.chinelo.state = ChineloQuest.BROKEN
	assert_eq(ContextLines.take_avo_shoe(GameState.chinelo), ContextLines.AVO_SHOE)
	assert_eq(ContextLines.take_avo_shoe(GameState.chinelo), "")
	GameState.chinelo.state = ChineloQuest.FIXED
	assert_eq(ContextLines.take_avo_shoe(GameState.chinelo), "")
	GameState.chinelo.state = ChineloQuest.BROKEN
	assert_eq(ContextLines.take_avo_shoe(GameState.chinelo), ContextLines.AVO_SHOE, "quebrou de novo")

func test_vo_nao_comenta_chinelo_inteiro():
	assert_eq(ContextLines.take_avo_shoe(GameState.chinelo), "")

func test_pe_sujo_so_depois_de_andar_na_rua():
	assert_false(GameState.condition.feet_dirty)
	EventBus.player_walked.emit(5.0)
	assert_false(GameState.condition.feet_dirty)
	EventBus.player_walked.emit(11.0)
	assert_true(GameState.condition.feet_dirty)
	GameState.condition.clean_feet()
	assert_false(GameState.condition.feet_dirty)

func test_mae_reclama_do_pe_sujo_no_sofa_so_quando_sujou():
	GameState.condition.walk_outdoors(100.0, 15.0)
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	var n := 0
	while not (manager.current == &"casa" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	await wait_physics_frames(3)
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	var house: HouseController = street.get_node("HouseController")
	player.position = manager.interior.objects.get_node("casa_sofa").position
	await wait_physics_frames(3)
	house._sit()
	await wait_physics_frames(30)
	var said := false
	for h in heard:
		if h[0] is DialogLine and h[0].text == ContextLines.MAE_SOFA:
			said = true
	assert_true(said)
	assert_false(GameState.condition.feet_dirty, "tirou o pé sujo")
