extends GutTest
## Rodada 3: acordar em casa, cumprimentos, calendário, rádio do quarto, compras voluntárias, rotina da casa,
## chuva viva, vizinha no lugar certo e o poste piscando.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var menu: ChoiceMenu

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameSettings.start_day_at_home = false
	GameSettings.daily_greetings = false
	GameState.start_new_game()

func _make() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	menu = street.get_node("ChoiceMenu")
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1      # a rua recomeça o jogo e sorteia chuva de novo
	await wait_physics_frames(4)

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

# --- acordar em casa ---

func test_novo_dia_comeca_em_casa_no_quarto_e_nao_na_rua():
	GameSettings.start_day_at_home = true
	await _make()
	GameState.start_new_day()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	assert_eq(manager.current, &"quarto")
	GameState.start_new_day()                 # dormiu no quarto: continua no quarto
	await wait_physics_frames(3)
	assert_eq(manager.current, &"quarto")
	assert_false(street.player.in_cutscene)

func test_dia_que_acaba_dentro_da_casa_tambem_acorda_no_quarto():
	GameSettings.start_day_at_home = true
	await _make()
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	GameState.start_new_day()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	assert_eq(manager.current, &"quarto")

# --- cumprimentos ---

func test_primeira_conversa_do_dia_e_beijinho_da_mae_e_bencao_da_vo_depois_segue_normal():
	GameSettings.daily_greetings = true
	await _make()
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:mae")
	await wait_physics_frames(2)
	assert_string_contains(_box().text_flat, "beijinho na cabeça")
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:avo")
	await wait_physics_frames(2)
	assert_string_contains(_box().text_flat, "bênção")
	await _press_interact()
	assert_string_contains(_box().text_flat, "Deus lhe dê saúde!")
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:avo")          # a segunda vez já é conversa normal
	await wait_physics_frames(2)
	assert_false(_box().text_flat.contains("bênção"))
	await _close_dialog()
	GameState.start_new_day()
	assert_true(DailyGreetings.pending(DailyGreetings.GRANDMA), "no dia seguinte tem cumprimento de novo")

func test_cumprimento_so_uma_vez_por_pessoa_por_dia_e_nao_na_primeira_manha():
	GameSettings.daily_greetings = true
	assert_true(DailyGreetings.pending(&"mae"))
	assert_eq(DailyGreetings.take(&"mae").size(), 2)
	assert_eq(DailyGreetings.take(&"mae").size(), 0)
	GameState.morning.reset(true)
	assert_false(DailyGreetings.pending(&"avo"), "a primeira manhã guiada tem as próprias falas")

# --- calendário e quarto ---

func test_calendario_marca_o_dia_a_data_e_o_natal():
	assert_eq(GameCalendar.lines(1)[0], "Hoje é segunda-feira, 12 de dezembro de 2005.")
	assert_eq(GameCalendar.days_to_christmas(1), 13)
	assert_true(GameCalendar.is_christmas(14))
	assert_string_contains(GameCalendar.lines(14)[1], "NATAL")
	assert_false(GameCalendar.christmas_decor(11))
	assert_true(GameCalendar.christmas_decor(12), "a partir de 23/12 a decoração")
	assert_eq(GameCalendar.month_name(21), "janeiro")

func test_calendario_e_radio_do_quarto_funcionam_como_o_da_sala():
	await _make()
	manager.go_to(&"quarto")
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	EventBus.interaction_performed.emit(&"quarto:calendario")
	assert_string_contains(_box().text_flat, "12 de dezembro de 2005")
	await _close_dialog()
	EventBus.interaction_performed.emit(&"quarto:radio")
	assert_true(GameState.house.radio_on, "o mesmo estado do rádio da sala")
	var hora := ClockModel.format_minutes(GameClock.model.whole_minutes())
	assert_string_contains(_box().text_flat, hora)
	assert_true(street.get_node("BedroomController")._player.playing)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"quarto:radio")
	assert_false(GameState.house.radio_on)
	await _close_dialog()

# --- Venda Sol voluntária ---

func test_sem_missao_o_seu_ze_deixa_comprar_guloseimas_com_as_moedas_da_crianca():
	await _make()
	manager.go_to(&"mercearia")
	await _wait_until(func(): return manager.current == &"mercearia" and not manager.busy)
	await wait_physics_frames(3)
	GameState.inventory.add(&"moeda_50")
	GameState.inventory.add(&"troco_10")
	EventBus.interaction_performed.emit(&"mercearia:mercearia")
	await _wait_until(func(): return menu.is_open())
	assert_true(menu.is_open(), "comprar ou bater papo")
	menu.choose(0)
	await wait_physics_frames(3)
	var vendor: VendorScreen = street.get_node("VendorScreen")
	assert_true(vendor.is_open())
	assert_eq(vendor.entries.size(), 5)
	vendor.cursor = 1                       # pirulito, R$ 0,20
	vendor.confirm()
	assert_eq(GameState.inventory.count(&"pirulito"), 1)
	assert_eq(Money.wallet_value(GameState.inventory), 30, "gastou da carteira dele")
	assert_eq(Money.change_value(GameState.inventory), 10, "o troco da vó ficou intacto")
	vendor.cursor = 4                       # salgadinho R$ 0,80: não dá
	vendor.confirm()
	assert_string_contains(vendor.message, "Faltam")
	vendor.close()

func test_conversar_com_o_seu_ze_continua_funcionando():
	await _make()
	manager.go_to(&"mercearia")
	await _wait_until(func(): return manager.current == &"mercearia" and not manager.busy)
	await wait_physics_frames(3)
	EventBus.interaction_performed.emit(&"mercearia:mercearia")
	await _wait_until(func(): return menu.is_open())
	menu.choose(1)
	await wait_physics_frames(3)
	assert_true(_box().visible)

# --- rotina da casa ---

func test_rotina_cozinhar_novela_soneca_e_cafe_da_tarde():
	assert_eq(RoutineController.slot_for(&"mae", 11 * 60), RoutineController.COOKING)
	assert_eq(RoutineController.slot_for(&"mae", 9 * 60), &"")
	assert_eq(RoutineController.slot_for(&"avo", 13 * 60), RoutineController.SOAP)
	assert_eq(RoutineController.slot_for(&"avo", 14 * 60 + 30), RoutineController.NAP)
	assert_eq(RoutineController.slot_for(&"avo", 16 * 60), RoutineController.TEA)
	assert_eq(RoutineController.slot_for(&"avo", 20 * 60), &"")

func test_na_hora_da_soneca_a_vo_dorme_no_sofa_com_zzz_e_depois_volta_ao_lugar():
	await _make()
	GameClock.model.minutes = 14.5 * 60.0
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(4)
	var avo := manager.interior.npc(&"avo")
	assert_eq(avo.position, RoutineController.SOFA_LYING_ANCHOR)
	var rc: RoutineController = street.get_node("RoutineController")
	assert_true(rc._bubble.is_showing())
	var pools := InteriorTexts.pools(&"casa", &"avo")
	assert_string_contains(str(pools[0]), "cochilo")
	EventBus.time_changed.emit(1260)
	GameClock.model.minutes = 21.0 * 60.0
	rc._apply()
	assert_ne(avo.position, RoutineController.SOFA_LYING, "acordou e voltou ao lugar de sempre")
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	await wait_physics_frames(3)
	assert_false(str(InteriorTexts.pools(&"casa", &"avo")).contains("cochilo"), "as falas originais voltam")

# --- chuva viva, vizinha, poste ---

func test_chuva_continua_animando_com_o_relogio_parado_por_sentar_ou_falar():
	await _make()
	var view: WeatherView = street.get_node("WeatherView")
	GameState.weather.start(100.0)
	GameState.weather.tick(8.0)
	GameClock.hold(&"cutscene")
	var before := view._vclock
	view._process(0.5)
	assert_almost_eq(view._vclock, before + 0.5, 0.001, "a chuva não congela")
	GameClock.release_hold(&"cutscene")

func test_vizinha_varre_a_calcada_da_casa_do_vizinho():
	assert_gt(NeighborhoodController.SWEEPER_FEET.x, 576.0)
	assert_lt(NeighborhoodController.SWEEPER_FEET.x, 704.0)

func test_poste_pisca_as_vezes_e_insetos_aparecem_com_as_luzes():
	await _make()
	var nb: NeighborhoodController = street.get_node("NeighborhoodController")
	var seen_dim := false
	for i in 400:
		nb._t += 0.05
		if nb._flicker() < 1.0:
			seen_dim = true
	assert_true(seen_dim, "a luz do poste cai de vez em quando")
	GameClock.model.minutes = 18.5 * 60.0
	await wait_physics_frames(5)
	assert_true(nb._insects.visible, "insetos em volta da luz à noite")
	GameClock.model.minutes = 10.0 * 60.0
	await wait_physics_frames(5)
	assert_false(nb._insects.visible)

func test_pular_na_poca_faz_pulinho_e_respingos():
	await _make()
	GameState.weather.start(100.0)
	GameState.weather.tick(8.0)
	var view: WeatherView = street.get_node("WeatherView")
	var count := street.get_child_count()
	view._jump_in_puddle()
	assert_eq(street.get_child_count(), count + 1, "respingos nos pés")
	await wait_physics_frames(25)
	assert_lt(street.player.visual.position.y, 0.5)

func test_janelas_ganham_chuva_e_a_luz_esfria_dentro_de_casa():
	await _make()
	GameState.weather.start(100.0)
	GameState.weather.tick(8.0)
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(4)
	var view: WeatherView = street.get_node("WeatherView")
	assert_not_null(view._window_glass, "vidro da janela com chuva")
	assert_lt(view._tint.color.r, 1.0)

# --- correções da Nath (rodada 4) ---

func test_radio_cumprimenta_pela_hora_bom_dia_boa_tarde_boa_noite():
	assert_string_contains(ClockModel.radio_greeting(8 * 60), "Bom dia")
	assert_string_contains(ClockModel.radio_greeting(11 * 60 + 59), "Bom dia")
	assert_string_contains(ClockModel.radio_greeting(12 * 60), "Boa tarde")
	assert_string_contains(ClockModel.radio_greeting(17 * 60 + 59), "Boa tarde")
	assert_string_contains(ClockModel.radio_greeting(18 * 60), "Boa noite")

func test_radio_do_quarto_de_manha_diz_bom_dia():
	await _make()
	manager.go_to(&"quarto")
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	GameClock.model.minutes = 8.0 * 60.0
	EventBus.interaction_performed.emit(&"quarto:radio")
	await _press_interact()
	assert_string_contains(_box().text_flat, "Bom dia")
	assert_false(_box().text_flat.contains("Boa tarde"))
	await _close_dialog()

func test_lanche_da_tarde_e_pao_com_mortadela_nao_sorvete():
	var item := ItemDB.find(&"lanche")
	assert_eq(item.display_name, "Pão com mortadela")
	assert_eq(item.icon.resource_path, "res://assets/items/item_cafe_mortadela.png")
	assert_string_contains(CallReasons.TEXTS[CallReasons.LUNCH], "mortadela")

func test_vo_dorme_deitada_no_sofa_e_ve_novela_virada_para_a_tv():
	await _make()
	GameClock.model.minutes = 13.0 * 60.0
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(4)
	var avo := manager.interior.npc(&"avo")
	assert_eq(avo.position, RoutineController.TV_SIDE)
	assert_eq(avo._sprite.texture, RoutineController.TEX_SOAP, "a vó da novela (de pé, virada para a TV)")
	var rc: RoutineController = street.get_node("RoutineController")
	GameClock.model.minutes = 14.5 * 60.0
	rc._apply()
	assert_eq(avo._sprite.texture, RoutineController.TEX_LYING, "deitada, não sentada")
	assert_eq(avo.position, RoutineController.SOFA_LYING_ANCHOR)

func test_amigos_no_portao_dao_para_interagir_longe_da_porta_de_casa():
	await _make()
	var nb: NeighborhoodController = street.get_node("NeighborhoodController")
	nb._kids_at = 15 * 60
	GameClock.model.minutes = 15.0 * 60.0
	await wait_physics_frames(8)
	assert_true(nb.kids_present)
	street.player.position = Vector2(48, 156)
	await wait_physics_frames(5)
	var detector: InteractionDetector = street.player.get_node("InteractionDetector")
	assert_not_null(detector.target)
	assert_eq(detector.target.data.id, &"amigos", "o alvo é os amigos, não a porta de casa")
	assert_eq(street.get_node("HUD/Prompt").text, "E: Falar com os amigos")
	EventBus.interaction_performed.emit(&"amigos")
	await _wait_until(func(): return _box().visible)
	var tries := 0
	while not street.get_node("MinigameScreen").is_open() and tries < 40:
		if _box().visible:
			await _press_interact()       # Bia e Dudu falam um depois do outro
		elif menu.is_open():
			menu.choose(0)                # Brincar
		await wait_physics_frames(2)
		tries += 1
	assert_true(street.get_node("MinigameScreen").is_open(), "abre a lista de brincadeiras")
	street.get_node("MinigameScreen").close()
