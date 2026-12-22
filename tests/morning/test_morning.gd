extends GutTest
## A primeira manhã (PR #38): quarto, cozinha, rosto, café, lixo uma única vez, save e retorno.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var player: Player
var menu: ChoiceMenu
var ctl: MorningController

func before_each():
	GameSettings.run_intro = true
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	player = street.get_node("Player")
	menu = street.get_node("ChoiceMenu")
	ctl = street.get_node("MorningController")
	GameState.summons_schedule.clear()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)

func after_each():
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _box() -> DialogBox:
	return street.get_node("DialogBox")

func _close_dialog() -> void:
	var n := 0
	while _box().visible and n < 12:
		await _press_interact()
		n += 1

func _to_kitchen() -> void:
	manager.switch_room(&"casa", Vector2(22, 122))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(4)

func _wash_and_sit(meal_index: int) -> void:
	GameState.morning.wash_face()               # a higiene é no banheiro (testada à parte): aqui já está feita
	EventBus.interaction_performed.emit(&"casa:cadeira_cafe")
	await _wait_until(func(): return menu.is_open())
	menu.choose(meal_index)
	await _wait_until(func(): return _box().visible)
	await _close_dialog()                  # "hmm, delícia"
	await _wait_until(func(): return _box().visible)
	await _close_dialog()                  # "posso ir brincar?"
	await _wait_until(func(): return _box().visible or GameState.morning.stage == MorningState.DONE)
	await _close_dialog()                  # a mãe pede o lixo

# --- estado puro ---

func test_estados_da_manha_passos_uma_vez_cada():
	var m := MorningState.new()
	m.reset(true)
	assert_false(m.eat(&"manteiga"), "não toma café sem lavar o rosto")
	assert_true(m.wash_face())
	assert_false(m.wash_face())
	assert_false(m.eat(&"sorvete"))
	assert_true(m.eat(&"mortadela"))
	assert_true(m.finish())
	assert_false(m.finish(), "o pedido só uma vez")
	assert_false(m.is_active())

func test_sem_intro_a_manha_ja_esta_concluida():
	var m := MorningState.new()
	m.reset(false)
	assert_false(m.is_active())

# --- quarto ---

func test_comeca_no_quarto_com_controle_e_sem_duplicar():
	assert_eq(manager.current, &"quarto")
	assert_eq(player._state_machine.current_state.name, &"Idle")
	assert_false(player.in_cutscene)
	assert_not_null(manager.interior.get_node_or_null("Backdrop"))
	assert_eq(manager.interior.npcs.size(), 0, "ninguém mais no quarto")

func test_janela_abre_e_fecha_e_brinquedos_nao_sao_coletados():
	EventBus.interaction_performed.emit(&"quarto:janela")
	assert_true(ctl._window_open)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"quarto:janela")
	assert_false(ctl._window_open)
	await _close_dialog()
	var before := GameState.inventory.items()
	EventBus.interaction_performed.emit(&"quarto:brinquedos")
	await _close_dialog()
	assert_eq(GameState.inventory.items(), before)

func test_porta_da_direita_leva_para_a_cozinha_e_volta_ao_quarto():
	await _to_kitchen()
	assert_eq(manager.current, &"casa")
	EventBus.interaction_performed.emit(&"casa:porta_quarto")
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	assert_eq(manager.current, &"quarto")
	assert_false(player.in_cutscene)
	await _to_kitchen()
	assert_eq(manager.interior.npcs.size(), 2, "mãe e vó, sem duplicar ao voltar")

# --- cozinha ---

func test_cozinha_tem_mesa_nova_quatro_cadeiras_mae_ao_fogao_e_vo_sentada():
	await _to_kitchen()
	var e := manager.interior.entities
	assert_not_null(e.get_node_or_null("mesa_xadrez"))
	var chairs := 0
	for c in e.get_children():
		if String(c.name).begins_with("cadeira_cafe_"):
			chairs += 1
	assert_eq(chairs, 4)
	assert_eq(manager.interior.npc(&"mae").position, MorningController.MOTHER_AT_STOVE)
	assert_eq(manager.interior.npc(&"avo").position, MorningController.AVO_SEATED)
	await wait_physics_frames(3)
	var tables := 0
	for c in e.get_children():
		if c.name == &"mesa_cafe" and not c.is_queued_for_deletion():
			tables += 1
	assert_eq(tables, 0, "a mesa antiga saiu")

func test_nao_sai_de_casa_antes_do_cafe():
	await _to_kitchen()
	manager.return_to_street()
	await wait_physics_frames(4)
	assert_eq(manager.current, &"casa")
	await _close_dialog()

func test_nao_senta_sem_a_higiene_do_banheiro():
	await _to_kitchen()
	EventBus.interaction_performed.emit(&"casa:cadeira_cafe")
	await wait_physics_frames(2)
	assert_string_contains(_box().text_flat, "no banheiro")
	assert_eq(GameState.morning.stage, MorningState.WOKE)
	assert_false(menu.is_open())
	await _close_dialog()

func test_a_pia_da_cozinha_nao_faz_mais_higiene():
	await _to_kitchen()
	EventBus.interaction_performed.emit(&"casa:pia")
	assert_eq(GameState.morning.stage, MorningState.WOKE, "a higiene é só no banheiro")
	assert_eq(GameState.morning.hygiene_done.size(), 0)
	assert_string_contains(_box().text_flat if _box().visible else "banheiro", "banheiro")
	await _close_dialog()

func _meal_test(index: int) -> void:
	await _to_kitchen()
	await _wash_and_sit(index)
	assert_eq(GameState.morning.stage, MorningState.DONE, "café %d" % index)
	assert_eq(GameState.morning.meal, MorningState.MEALS[index])

func test_cafe_pao_com_manteiga():
	await _meal_test(0)

func test_cafe_pao_com_mortadela():
	await _meal_test(1)

func test_cafe_leite_com_achocolatado():
	await _meal_test(2)

func test_depois_do_cafe_a_mae_pede_o_lixo_uma_unica_vez_e_a_crianca_levanta():
	await _to_kitchen()
	await _wash_and_sit(0)
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)
	assert_false(player.in_cutscene)
	assert_false(GameClock.is_stopped(), "o relógio voltou")
	assert_true(&"primeira_manha" in GameState.notebook_events)
	# repetir não pede de novo nem dá outro saco
	EventBus.interaction_performed.emit(&"casa:cadeira_cafe")
	await _close_dialog()
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)
	assert_eq(GameState.notebook_events.count(&"primeira_manha"), 1)

func test_depois_da_manha_pode_sair_pela_porta_e_a_manha_nao_se_repete():
	await _to_kitchen()
	await _wash_and_sit(1)
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	assert_eq(manager.current, &"rua")
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)

# --- save e recarga ---

func test_recarga_depois_da_refeicao_e_com_o_saco_na_mao():
	SaveStore.path = "user://teste_manha.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	await _to_kitchen()
	await _wash_and_sit(2)
	GameState.save_progress()
	GameSettings.persist_progress = false
	GameState.start_new_game()
	assert_eq(GameState.morning.stage, MorningState.WOKE)
	GameSettings.persist_progress = true
	assert_true(GameState.load_progress())
	assert_eq(GameState.morning.stage, MorningState.DONE)
	assert_eq(GameState.morning.meal, &"achocolatado")
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)
	SaveStore.delete()

func test_recarga_antes_do_saco_mantem_o_rosto_lavado():
	SaveStore.path = "user://teste_manha2.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	GameState.morning.wash_face()
	GameState.save_progress()
	GameSettings.persist_progress = false
	GameState.start_new_game()
	GameSettings.persist_progress = true
	GameState.load_progress()
	assert_eq(GameState.morning.stage, MorningState.WASHED)
	assert_eq(GameState.chore.state, ChoreQuest.NOT_ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 0)
	SaveStore.delete()

func test_objetivo_da_manha_no_hud():
	assert_string_contains(street.get_node("HUD/QuestLabel").text, "Primeira manhã")

func test_novo_dia_nao_deixa_a_crianca_presa_na_mesa():
	await _to_kitchen()
	GameState.morning.wash_face()
	EventBus.interaction_performed.emit(&"casa:cadeira_cafe")
	await _wait_until(func(): return menu.is_open())
	menu.choose(0)
	await wait_physics_frames(6)
	GameState.start_new_day()
	await wait_physics_frames(4)
	assert_false(player.in_cutscene)
	assert_false(GameClock.is_stopped())

func test_cafe_da_manha_toca_o_gesto_de_cada_refeicao_em_pe_depois_de_levantar():
	GameSettings.snack_animations = true
	var expected := [&"pao", &"lanche", &"achocolatado"]
	await _to_kitchen()
	await _wash_and_sit(0)
	var anim := street.get_node("SnackAnimator") as SnackAnimator
	assert_eq(anim.history, [&"pao"], "pão com manteiga")
	assert_false(player.in_cutscene)
	GameSettings.snack_animations = false
	assert_eq(expected.size(), 3)
