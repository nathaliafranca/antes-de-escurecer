extends GutTest
## Fase 1 (parte 3): motivos dos chamados, fim do dia às 18h e a plantinha da vó.

const STREET := preload("res://src/world/street.tscn")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
var street: Street
var manager: AreaManager
var menu: ChoiceMenu
var player: Player

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameSettings.persist_progress = false
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _make() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	menu = street.get_node("ChoiceMenu")
	street.get_node("DayEndScreen").input_delay_ms = 0
	street.get_node("RewardScreen").input_delay_ms = 0
	GameState.summons_schedule.clear()
	await wait_physics_frames(4)
	player = street.player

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

func _enter_house() -> void:
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(4)

# --- motivos dos chamados ---

func test_todo_chamado_tem_motivo_e_o_texto_vai_para_o_banner():
	await _make()
	GameState.start_summons()
	assert_false(GameState.summons_reason.is_empty())
	assert_true(GameState.summons.active)
	var card: CallCard = street.get_node("HUD/CallCard")
	assert_true(card.visible)
	assert_eq(card.message, GameState.summons_reason["text"])

func test_motivos_nao_repetem_no_dia_e_sem_motivo_nao_chama():
	await _make()
	var seen: Array = []
	for i in 12:
		GameState.summons.reset()
		GameState.start_summons()
		if GameState.summons.active:
			seen.append(GameState.summons_reason["id"])
	var unique := {}
	for s in seen:
		unique[s] = true
	assert_eq(seen.size(), unique.size(), "nenhum motivo repetido hoje")
	GameState.summons.reset()
	var before := GameState.used_call_reasons.size()
	GameState.start_summons()
	if not GameState.summons.active:
		assert_eq(GameState.used_call_reasons.size(), before, "sem motivo, sem chamado")

func test_nao_pede_o_que_ja_foi_resolvido():
	var rng := RandomNumberGenerator.new()
	var chore := ChoreQuest.new()
	var shopping := ShoppingMission.new()
	var garden := GardenMission.new()
	var morning := MorningState.new()
	morning.reset(false)
	var v := CallReasons.valid(chore, shopping, garden, morning, [], 960)
	assert_true(CallReasons.TRASH in v and CallReasons.ERRAND in v and CallReasons.GARDEN in v)
	chore.state = ChoreQuest.ASKED
	shopping.state = ShoppingMission.DELIVERED
	garden.stage = GardenMission.DONE
	v = CallReasons.valid(chore, shopping, garden, morning, [], 960)
	assert_false(CallReasons.TRASH in v)
	assert_false(CallReasons.ERRAND in v)
	assert_false(CallReasons.GARDEN in v)
	assert_false(CallReasons.GARDEN in CallReasons.valid(chore, shopping, GardenMission.new(), morning, [], 800), "só depois das 15h")
	morning.reset(true)
	assert_true(CallReasons.valid(chore, shopping, garden, morning, [], 960).is_empty(), "na primeira manhã não chama")
	assert_eq(CallReasons.pick(rng, chore, shopping, garden, morning, [], 960), {})

func test_chamado_do_lanche_devolve_energia_ao_chegar_em_casa():
	await _make()
	GameState.energy.value = 40.0
	GameState.summons_reason = {"id": CallReasons.LUNCH, "text": "x"}
	GameState.summons.start(40.0)
	await _enter_house()
	assert_eq(GameState.energy.value, 40.0 + BALANCE.energy_food)
	assert_string_contains(_box().text_flat, "Demorou")
	assert_true(GameState.summons_reason.is_empty(), "motivo resolvido: não repete")

# --- fim do dia ---

func test_as_18h_o_chamado_marca_o_dia_e_voltar_para_casa_encerra():
	await _make()
	EventBus.time_changed.emit(1080)
	assert_true(GameState.evening_called)
	GameState.inventory.add(&"moeda_50")
	await _enter_house()
	assert_string_contains(_box().text_flat, "jantar")
	await _close_dialog()
	await wait_physics_frames(2)
	assert_true(GameState.night.active)
	assert_false(GameClock.day_over, "a noite tem passos antes de dormir")
	GameClock.end_day(&"sleep")                 # (depois de jantar, banho, dentes e reza)
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_eq(Money.wallet_value(GameState.inventory), 50, "moedas preservadas entre os dias")
	assert_false(GameState.evening_called)

func test_sem_a_mensagem_de_agua_em_lugar_nenhum():
	for path in ["res://src/quests/mother_controller.gd", "res://src/core/day_summary.gd"]:
		var text := FileAccess.get_file_as_string(path)
		assert_false(text.contains("beber água"), path)
		assert_false(text.contains("bebeu água"), path)

# --- plantinha da vó: regras ---

func test_plantinha_etapas_uma_vez_cada_e_regador_vazio_nao_rega():
	var g := GardenMission.new()
	var inv := Inventory.new(12)
	assert_false(g.accept(inv), "sem oferta não aceita")
	assert_true(g.offer())
	assert_false(g.offer())
	assert_true(g.postpone())
	assert_true(g.accept(inv))
	assert_eq(inv.count(&"regador_vo"), 1)
	assert_false(g.water(inv), "vazio não rega")
	assert_true(g.fill(inv))
	assert_true(g.water(inv))
	assert_eq(inv.count(&"regador_vo"), 0, "o empréstimo termina")
	assert_false(g.water(inv), "sem duplicar")
	assert_eq(g.stage, GardenMission.DONE)

# --- plantinha da vó: no jogo ---

func _start_offer(first: int, second: int) -> void:
	GameState.garden.offer_pending = true
	EventBus.dialog_requested.emit(PackedStringArray(["x"]))
	await _close_dialog()                       # ao fechar a fala da mãe, vem a oferta
	await _wait_until(func(): return menu.is_open())
	menu.choose(first)                          # o lanche
	await _wait_until(func(): return _box().visible)
	await _close_dialog()
	await _wait_until(func(): return menu.is_open())
	menu.choose(second)                         # ajudar agora / depois
	await wait_physics_frames(3)

func test_plantinha_caminho_completo_lanche_comido_regador_pia_vaso_flor_uma_vez():
	await _make()
	await _enter_house()
	var coins_before := Money.wallet_value(GameState.inventory)
	GameState.energy.value = 30.0
	await _start_offer(0, 0)
	assert_eq(GameState.garden.stage, GardenMission.HAS_CAN)
	assert_eq(GameState.energy.value, 30.0 + BALANCE.energy_food, "comeu o lanche")
	await _close_dialog()
	assert_true(player.carry.is_shown(), "regador na mão")
	assert_eq(GameState.inventory.count(&"regador_vo"), 1)
	EventBus.interaction_performed.emit(&"casa:vaso")          # vazio: bloqueado
	assert_string_contains(_box().text_flat, "vazio")
	assert_eq(GameState.garden.stage, GardenMission.HAS_CAN)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:pia")
	assert_eq(GameState.garden.stage, GardenMission.FILLED)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:vaso")
	assert_true(player.in_cutscene)
	await _wait_until(func(): return GameState.garden.stage == GardenMission.DONE)
	assert_eq(GameState.garden.stage, GardenMission.DONE)
	assert_eq(GameState.inventory.count(&"regador_vo"), 0)
	assert_true(&"plantinha_da_vo" in GameState.notebook_events)
	assert_eq(Money.wallet_value(GameState.inventory), coins_before, "nenhuma moeda extra")
	await _wait_until(func(): return street.get_node("RewardScreen").is_open())
	assert_true(street.get_node("RewardScreen").current.card)
	street.get_node("RewardScreen")._close(true)
	await _close_dialog()
	assert_false(player.in_cutscene)
	EventBus.interaction_performed.emit(&"casa:vaso")
	await _close_dialog()
	assert_eq(GameState.notebook_events.count(&"plantinha_da_vo"), 1, "recompensa uma vez só")

func test_guardar_o_lanche_e_adiar_depois_retomar_falando_com_a_vo():
	await _make()
	await _enter_house()
	await _start_offer(1, 1)
	assert_eq(GameState.inventory.count(&"lanche"), 1, "lanche guardado na mochila")
	assert_eq(GameState.garden.stage, GardenMission.POSTPONED)
	assert_eq(GameState.inventory.count(&"regador_vo"), 0)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:avo")
	await _close_dialog()
	await _wait_until(func(): return menu.is_open())
	menu.choose(0)
	await wait_physics_frames(3)
	assert_eq(GameState.garden.stage, GardenMission.HAS_CAN)
	await _close_dialog()

func test_recarga_com_regador_cheio_e_novo_dia_nao_prende():
	SaveStore.path = "user://teste_rega.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	await _make()
	GameState.garden.offer()
	GameState.garden.accept(GameState.inventory)
	GameState.garden.fill(GameState.inventory)
	GameState.save_progress()
	GameSettings.persist_progress = false
	GameState.start_new_game()
	assert_eq(GameState.garden.stage, GardenMission.NOT_OFFERED)
	GameSettings.persist_progress = true
	GameState.load_progress()
	assert_eq(GameState.garden.stage, GardenMission.FILLED)
	assert_eq(GameState.inventory.count(&"regador_vo"), 1)
	GameSettings.persist_progress = false
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(player.in_cutscene)
	assert_false(GameClock.is_stopped())
	SaveStore.delete()

func test_objetivo_da_plantinha_acompanha_as_etapas():
	var inv := Inventory.new(12)
	var g := GardenMission.new()
	g.offer()
	g.postpone()
	var text := ObjectiveList.as_text(ObjectiveList.active(ChineloQuest.new(), ChoreQuest.new(), inv, null, null, g))
	assert_string_contains(text, "Falar com a vó")
	g.accept(inv)
	assert_string_contains(ObjectiveList.as_text(ObjectiveList.active(ChineloQuest.new(), ChoreQuest.new(), inv, null, null, g)), "Encher o regador")
	g.fill(inv)
	assert_string_contains(ObjectiveList.as_text(ObjectiveList.active(ChineloQuest.new(), ChoreQuest.new(), inv, null, null, g)), "Regar o vaso")
	g.water(inv)
	assert_eq(ObjectiveList.active(ChineloQuest.new(), ChoreQuest.new(), inv, null, null, g).size(), 0)
