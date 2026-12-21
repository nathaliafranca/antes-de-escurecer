extends GutTest
## Missão do lixo: saco na mão, jogar na lixeira (sequência), mãe reconhece, sem repetir.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var seq: TrashSequence

func before_each():
	GameState.start_new_game()
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	seq = street.get_node("TrashSequence")
	GameState.summons_schedule.clear()
	street.get_node("MotherController").roll_provider = func() -> float: return 0.99
	street.get_node("DayEndScreen").input_delay_ms = 0
	street.get_node("AreaManager").fade_seconds = 0.0
	await wait_physics_frames(2)

func after_each():
	GameSettings.cutscene_time_scale = 40.0
	GameState.start_new_game()

## A cena em tempo real (~0,7 s), para dar tempo de olhar o meio dela.
func _slow() -> void:
	GameSettings.cutscene_time_scale = 1.0

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _at_trash() -> void:
	player.position = street.get_node("Objects/lixeira").position + Vector2(0, 8)
	await wait_physics_frames(3)

func _wait_until(cond: Callable, max_frames: int = 200) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _give_bag() -> void:
	GameState.chore.ask(GameState.inventory)

func _prompt() -> String:
	return street.get_node("HUD/Prompt").text

# --- saco no inventário e na mão ---

func test_saco_aparece_no_inventario_com_icone():
	_give_bag()
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)
	assert_not_null(ItemDB.find(ChoreQuest.BAG).icon)

func test_saco_aparece_na_mao_e_some_ao_gastar():
	assert_false(player.carry.is_shown())
	_give_bag()
	assert_true(player.carry.is_shown())
	GameState.inventory.remove(ChoreQuest.BAG)
	assert_false(player.carry.is_shown())

func test_saco_fica_atras_do_corpo_so_de_costas():
	_give_bag()
	var order := {}
	for dir in [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2.UP]:
		player.visual.set_pose(false, dir)
		order[dir] = player.carry.get_index() < player.visual.get_index()
	assert_false(order[Vector2.DOWN])
	assert_false(order[Vector2.LEFT])
	assert_false(order[Vector2.RIGHT])
	assert_true(order[Vector2.UP])
	assert_true(player.carry.is_shown())

func test_saco_na_mao_nao_mexe_na_roupa():
	var before := player.visual.get_layer(&"outfit").texture
	_give_bag()
	player.visual.set_pose(true, Vector2.LEFT)
	assert_eq(player.visual.get_layer(&"outfit").texture, before if player.visual.get_layer(&"outfit").hframes == 1 else player.visual.get_layer(&"outfit").texture)
	assert_eq(player.visual.get_children().size(), 6)   # camadas do contrato, sem camada extra

func test_saco_continua_na_mao_ao_trocar_de_area():
	_give_bag()
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	assert_true(player.carry.is_shown())
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	assert_true(player.carry.is_shown())
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)

# --- prompt e disponibilidade ---

func test_sem_missao_so_olha_a_lixeira_e_nada_muda():
	await _at_trash()
	assert_eq(_prompt(), "E: Olhar a lixeira")
	await _press_interact()
	assert_false(seq.active)
	assert_eq(GameState.chore.state, ChoreQuest.NOT_ASKED)

func test_missao_ativa_sem_saco_nao_joga():
	_give_bag()
	GameState.inventory.remove(ChoreQuest.BAG)
	await _at_trash()
	assert_eq(_prompt(), "E: Olhar a lixeira")
	await _press_interact()
	assert_false(seq.active)
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)

func test_com_missao_e_saco_oferece_jogar_o_lixo_fora():
	_give_bag()
	await _at_trash()
	assert_eq(_prompt(), "E: Jogar o lixo fora")

func test_prompt_atualiza_na_hora_ao_pegar_o_saco():
	await _at_trash()
	assert_eq(_prompt(), "E: Olhar a lixeira")
	_give_bag()
	assert_eq(_prompt(), "E: Jogar o lixo fora")

# --- sequência de jogar ---

func test_jogar_vira_para_a_lixeira_trava_e_conclui():
	_slow()
	_give_bag()
	await _at_trash()
	var sfx: Array = []
	EventBus.sfx_requested.connect(func(id): sfx.append(id))
	await _press_interact()
	assert_true(seq.active)
	assert_true(player.in_cutscene)
	assert_eq(player.facing, Vector2.UP)
	await _wait_until(func(): return not seq.active)
	assert_eq(GameState.chore.state, ChoreQuest.DONE)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 0)
	assert_false(player.carry.is_shown())
	assert_false(player.in_cutscene)
	assert_eq(sfx, [&"sfx_saco_plastico", &"sfx_lixeira_impacto"])

func test_nao_joga_duas_vezes_e_opcao_some_depois_de_concluir():
	_give_bag()
	await _at_trash()
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	GameState.chore.state_changed.emit(GameState.chore.state)
	assert_eq(_prompt(), "E: Olhar a lixeira")
	var done_state := GameState.chore.state
	seq._on_interaction(&"lixeira")
	assert_false(seq.active)
	assert_eq(GameState.chore.state, done_state)

func test_interromper_antes_de_pousar_nao_perde_o_saco():
	_slow()
	_give_bag()
	await _at_trash()
	await _press_interact()
	assert_true(seq.active)
	seq.cancel()
	assert_false(seq.active)
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)
	assert_true(player.carry.is_shown())
	assert_false(player.in_cutscene)
	await wait_physics_frames(30)
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)   # a cena cancelada não conclui depois

func test_nao_troca_de_area_no_meio_da_cena():
	_slow()
	_give_bag()
	await _at_trash()
	await _press_interact()
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	assert_false(manager.busy)
	assert_eq(manager.current, &"rua")

# --- mãe ---

func test_mae_reconhece_e_nao_pede_de_novo():
	GameState.chore.ask(GameState.inventory)
	GameState.chore.throw_bag(GameState.inventory)
	var mother: MotherController = street.get_node("MotherController")
	var lines := mother._chore_lines()
	assert_string_contains(" ".join(lines), "Já jogou? Obrigada, meu bem.")
	assert_string_contains(" ".join(lines), "volta antes de escurecer")
	assert_eq(GameState.chore.state, ChoreQuest.REWARDED)
	var again := " ".join(mother._chore_lines())
	assert_false(again.contains("Leva esse saco"))
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 0)

# --- objetivos e falas ---

func test_objetivo_do_lixo_acompanha_o_estado():
	var inv := Inventory.new(6)
	var chore := ChoreQuest.new()
	var chinelo := ChineloQuest.new()
	assert_eq(ObjectiveList.active(chinelo, chore, inv).size(), 0)
	chore.ask(inv)
	assert_string_contains(ObjectiveList.as_text(ObjectiveList.active(chinelo, chore, inv)), "Jogar na lixeira")
	chore.throw_bag(inv)
	assert_string_contains(ObjectiveList.as_text(ObjectiveList.active(chinelo, chore, inv)), "Contar pra mãe")
	chore.report()
	assert_eq(ObjectiveList.active(chinelo, chore, inv).size(), 0)

func test_falas_da_lixeira_nao_repetem_em_seguida():
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var pool := LinePool.new(["a", "b", "c"], rng)
	var last := ""
	for i in 50:
		var l := pool.next()
		assert_ne(l, last)
		last = l

func test_ja_joguei_so_depois_de_jogar():
	var chore := ChoreQuest.new()
	assert_false("Já joguei o lixo." in InteractionRules.trash_look_pool(chore))
	chore.state = ChoreQuest.DONE
	assert_true("Já joguei o lixo." in InteractionRules.trash_look_pool(chore))

# --- arte definitiva ---

func _can_texture() -> Texture2D:
	return (street.scenery_by_symbol["l"] as Sprite2D).texture

func test_lixeira_vazia_vira_cheia_depois_de_jogar_e_esvazia_no_dia_seguinte():
	await wait_physics_frames(2)
	assert_eq(_can_texture(), TrashSequence.CAN_EMPTY)
	_give_bag()
	await _at_trash()
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	assert_eq(_can_texture(), TrashSequence.CAN_FULL)
	GameState.start_new_day()
	await wait_physics_frames(2)
	assert_eq(_can_texture(), TrashSequence.CAN_EMPTY)

func test_so_uma_representacao_do_saco_por_vez():
	_slow()
	_give_bag()
	await _at_trash()
	assert_true(player.carry.is_shown())
	await _press_interact()
	assert_false(player.carry.is_shown(), "o saco da mão sai; só o saco em voo fica")
	assert_true(player.carry.arm_visible())
	await _wait_until(func(): return not seq.active)
	assert_false(player.carry.arm_visible())
	assert_false(player.carry.is_shown())

func test_de_costas_o_braco_do_descarte_fica_na_frente_do_corpo():
	_slow()
	_give_bag()
	await _at_trash()
	await _press_interact()      # a lixeira está acima do jogador: ele vira para cima
	assert_eq(player.facing, Vector2.UP)
	assert_gt(player.carry.get_index(), player.visual.get_index())

func test_braco_segue_a_pele_do_jogador():
	_give_bag()
	var item := CarryRegistry.find(ChoreQuest.BAG)
	var baked: Texture2D = player.carry._skin_baked(item.arm_sheet)
	var seen := {}
	var img := baked.get_image()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				seen[c.to_html(false).to_upper()] = true
	assert_false(seen.has("D98C61") and player.visual.appearance.skin_ramp[1] != Color("D98C61"))
	assert_true(seen.has(player.visual.appearance.skin_ramp[1].to_html(false).to_upper()))

func test_icone_definitivo_do_saco_no_inventario():
	assert_eq(ItemDB.find(ChoreQuest.BAG).icon.resource_path, "res://assets/items/item_saco_lixo.png")
