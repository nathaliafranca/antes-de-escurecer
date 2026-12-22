extends GutTest
## A mãe no jogo: tarefa do lixo, chamado no portão e água no fim da tarde.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var mother: MotherController

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	mother = street.get_node("MotherController")
	GameState.summons_schedule.clear()          # sem chamados surpresa durante o teste
	mother.roll_provider = func() -> float: return 0.99   # sorte: a mãe deixa sair
	street.get_node("DayEndScreen").input_delay_ms = 0
	street.get_node("AreaManager").fade_seconds = 0.0   # transição instantânea nos testes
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

func _close_dialog() -> void:
	var box: DialogBox = street.get_node("DialogBox")
	var n := 0
	while box.visible and n < 8:
		await _press_interact()
		n += 1

func _go_to(obj_name: String) -> void:
	player.position = street.get_node("Objects/%s" % obj_name).position
	await wait_physics_frames(3)

func _dialog_text() -> String:
	return street.get_node("DialogBox").text_flat

func _manager() -> AreaManager:
	return street.get_node("AreaManager")

func _wait_until(cond: Callable, max_frames: int = 120) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

## A porta da rua leva para dentro; a mãe fala assim que a transição termina.
func _enter_house() -> void:
	await _go_to("casa")
	await _press_interact()
	await _wait_until(func(): return _manager().current == &"casa" and not _manager().busy)
	await wait_physics_frames(3)

func _leave_house() -> void:
	await _close_dialog()
	_manager().return_to_street()
	await _wait_until(func(): return _manager().current == &"rua" and not _manager().busy)
	await wait_physics_frames(2)

# --- Passo 1: entrar em casa e a tarefa do lixo ---

func test_prompt_da_casa_e_entrar():
	await _go_to("casa")
	assert_eq(street.get_node("HUD/Prompt").text, "E: Entrar em casa")

func test_primeira_vez_a_mae_pede_o_lixo():
	await _enter_house()
	assert_eq(GameState.chore.state, ChoreQuest.ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 1)
	assert_string_contains(_dialog_text(), "lixo")
	await _close_dialog()

func test_lixeira_sem_saco_so_comenta():
	await _go_to("lixeira")
	await _press_interact()
	assert_eq(GameState.chore.state, ChoreQuest.NOT_ASKED)
	assert_ne(_dialog_text(), "")

func test_jogar_o_lixo_e_contar_pra_mae_aumenta_a_paciencia():
	GameState.patience.change(-30.0, &"teste")
	var antes := GameState.patience.value
	await _enter_house()
	await _leave_house()
	await _go_to("lixeira")
	await _press_interact()
	await _wait_until(func(): return GameState.chore.state == ChoreQuest.DONE)
	assert_eq(GameState.chore.state, ChoreQuest.DONE)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 0)
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	await _close_dialog()
	await _enter_house()
	assert_eq(GameState.chore.state, ChoreQuest.REWARDED)
	assert_almost_eq(GameState.patience.value, antes + GameState.BALANCE.chore_patience_reward, 1.0)
	await _close_dialog()

func test_depois_de_recompensada_a_mae_so_manda_brincar():
	GameState.chore.state = ChoreQuest.REWARDED
	await _enter_house()
	assert_string_contains(_dialog_text(), "brincar")

# --- Passo 2: a mãe chama no portão ---

func test_chamado_aparece_no_hud_com_contagem():
	GameState.start_summons()
	await wait_physics_frames(2)
	var card: CallCard = street.get_node("HUD/CallCard")
	assert_true(card.visible)
	assert_gt(card.seconds, 0, "o selo mostra os segundos")
	assert_false(street.get_node("HUD/InventoryBar").visible, "a fileira de itens fica escondida")

func test_atender_o_chamado_sobe_a_paciencia():
	GameState.patience.change(-30.0, &"teste")
	var antes := GameState.patience.value
	GameState.start_summons()
	await _enter_house()
	assert_false(GameState.summons.active)
	assert_almost_eq(GameState.patience.value, antes + GameState.BALANCE.summons_obeyed_reward, 1.0)
	assert_string_contains(_dialog_text(), "Demorou")
	assert_false(street.get_node("HUD/CallCard").visible)
	assert_true(street.get_node("HUD/InventoryBar").visible, "os itens voltam")

func test_ignorar_o_chamado_desce_a_paciencia_e_mostra_aviso():
	var antes := GameState.patience.value
	GameState.start_summons()
	GameState.tick_summons(1000.0)
	await wait_physics_frames(2)
	assert_almost_eq(GameState.patience.value, antes - 15.0, 0.5)
	var card: CallCard = street.get_node("HUD/CallCard")
	assert_true(card.visible)
	assert_eq(card.seconds, -1, "aviso sem prazo, sem selo")
	assert_string_contains(card.message, "chamei")

func test_ignorar_demais_zera_a_paciencia_e_acaba_o_dia():
	GameState.patience.change(-90.0, &"teste")
	GameState.start_summons()
	GameState.tick_summons(1000.0)
	assert_true(GameClock.day_over)

# --- Passo 3: fim do dia ao voltar para casa depois do chamado das 18h ---

func test_antes_do_chamado_entrar_em_casa_nao_encerra_o_dia():
	await _enter_house()
	await _close_dialog()
	assert_false(GameClock.day_over)

func test_depois_do_chamado_das_18h_voltar_para_casa_comeca_a_rotina_da_noite_sem_falar_de_agua():
	GameState.evening_called = true
	await _enter_house()
	assert_string_contains(_dialog_text(), "jantar")
	assert_false(_dialog_text().contains("água"), "sem a mensagem de beber água")
	assert_true(GameState.night.active, "a rotina da noite começou")
	assert_eq(GameState.night.next_step(), &"jantar")
	assert_false(GameClock.day_over, "o dia não acaba na hora: falta jantar, banho, dentes e reza")
	await _close_dialog()
	await wait_physics_frames(2)
	assert_false(GameClock.day_over)

func test_o_dia_seguinte_preserva_moedas_colecionaveis_e_progresso():
	GameState.inventory.add(&"moeda_100")
	GameState.inventory.add(&"figurinha", 2)
	GameState.phone.collect(0)
	GameState.collectibles.take(&"moeda_hibisco")
	GameState.start_new_day()
	assert_eq(Money.wallet_value(GameState.inventory), 100)
	assert_eq(GameState.inventory.count(&"figurinha"), 2)
	assert_true(GameState.phone.discovered[0])
	assert_true(GameState.collectibles.is_taken(&"moeda_hibisco"))
	assert_false(GameState.evening_called, "o novo dia recomeça sem o chamado")
