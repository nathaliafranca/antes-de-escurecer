extends GutTest
## Fase 1 (parte 4): galinhas, vizinha na chuva, poças e a manga por árvore por dia.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var nb: NeighborhoodController

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameSettings.persist_progress = false
	GameState.start_new_game()

func _make() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	nb = street.get_node("NeighborhoodController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	await wait_physics_frames(4)

func _rain(on: bool) -> void:
	if on:
		GameState.weather.start(500.0)
		GameState.weather.tick(8.0)
	else:
		GameState.weather.reset()

# --- galinhas ---

func test_galinha_reage_ao_toque_com_pulo_som_e_falas_que_variam():
	await _make()
	var heard: Array = []
	var sfx: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.sfx_requested.connect(func(s): sfx.append(s))
	EventBus.interaction_performed.emit(&"galinha_0")
	assert_true(&"sfx_galinha" in sfx)
	assert_gt(float(nb._chickens[0]["scare_until"]), 0.0)
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"galinha_0")
	assert_ne(heard[0][0], heard[1][0], "não repete a fala em seguida")

func test_galinhas_procuram_abrigo_na_chuva_e_voltam_depois():
	await _make()
	_rain(true)
	for i in 12:
		nb._update_chickens(2.0, 0)          # ~24 s de caminhada até o abrigo
	assert_true(nb.chickens_sheltering)
	for i in nb._chickens.size():
		var c: Dictionary = nb._chickens[i]
		var feet := Vector2(c["x"], c["y"] + 16.0)
		assert_lt(feet.distance_to(NeighborhoodController.SHELTER[i]), 3.0, "galinha %d no abrigo" % i)
	_rain(false)
	await wait_physics_frames(3)
	assert_false(nb.chickens_sheltering)

# --- vizinha ---

func test_vizinha_para_de_varrer_recolhe_a_roupa_entra_e_volta_depois_da_chuva():
	await _make()
	assert_eq(nb.neighbor_state, &"varrendo")
	_rain(true)
	for i in 30:
		await get_tree().process_frame
	assert_eq(nb.neighbor_state, &"recolhendo")
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_TALKING, "parou de varrer")
	nb._neighbor_timer = 1.0
	await get_tree().process_frame
	assert_false(nb._varal.visible, "roupa recolhida")
	nb._neighbor_timer = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(nb.neighbor_state, &"dentro")
	assert_false(nb._sweeper.visible, "entrou em casa")
	_rain(false)
	GameState.weather.wetness = 0.0
	nb._neighbor_timer = 20.0
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(nb.neighbor_state, &"varrendo")
	assert_true(nb._sweeper.visible)
	assert_true(nb._varal.visible, "roupas de volta ao varal")
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_SWEEPER)

func test_vizinha_diz_o_que_esta_fazendo_enquanto_recolhe():
	await _make()
	_rain(true)
	for i in 30:
		await get_tree().process_frame
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	nb._neighbor_talk()
	assert_string_contains(heard[0][0].text, "recolher a roupa")

# --- poças ---

func test_poca_so_na_chuva_molha_a_crianca_e_nao_repete_a_fala():
	await _make()
	var view: WeatherView = street.get_node("WeatherView")
	for spot in view._puddle_spots:
		assert_false(spot.monitorable, "poça seca não oferece nada")
	_rain(true)
	await wait_physics_frames(6)
	for spot in view._puddle_spots:
		assert_true(spot.monitorable)
	assert_false(GameState.condition.wet)
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(&"poca_1")
	assert_true(GameState.condition.wet, "pular na poça molha")
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"poca_1")
	assert_ne(heard[0][0], heard[1][0])

# --- manga ---

func test_mangueiras_tem_situacoes_diferentes_verde_madura_e_sem_fruta():
	var m := MangoHarvest.new()
	var seen := {}
	for tree in MangoHarvest.TREES:
		seen[m.state(tree, 1, 9 * 60)] = true
	assert_true(seen.has(MangoHarvest.STATE_RIPE) and seen.has(MangoHarvest.STATE_GREEN) and seen.has(MangoHarvest.STATE_EMPTY),
			"no dia 1, de manhã, tem madura, verde e sem fruta")

func test_a_verde_amadurece_ao_longo_do_dia_e_o_estado_nao_volta_a_ficar_verde():
	var m := MangoHarvest.new()
	assert_eq(m.state(&"mangueira_0", 1, 9 * 60), MangoHarvest.STATE_GREEN)
	assert_eq(m.state(&"mangueira_0", 1, 11 * 60), MangoHarvest.STATE_RIPE)
	assert_eq(m.state(&"mangueira_0", 1, 18 * 60), MangoHarvest.STATE_RIPE)

func test_com_os_dias_algumas_arvores_ficam_sem_fruta_e_depois_voltam():
	var m := MangoHarvest.new()
	var empty_days := 0
	for day in range(1, 17):
		if m.is_empty_day(&"mangueira_0", day):
			empty_days += 1
	assert_gt(empty_days, 0, "a árvore descansa alguns dias")
	assert_lt(empty_days, 16, "e volta a dar fruta")
	assert_eq(m.state(&"mangueira_0", 6, 20 * 60), MangoHarvest.STATE_EMPTY)

func test_colher_so_madura_uma_por_arvore_por_dia():
	var m := MangoHarvest.new()
	assert_false(m.can_harvest(&"mangueira_0", 1, 9 * 60), "verde")
	assert_false(m.can_harvest(&"mangueira_2", 1, 12 * 60), "sem fruta")
	assert_true(m.harvest(&"mangueira_1", 1, 9 * 60), "já madura de manhã")
	assert_false(m.harvest(&"mangueira_1", 1, 12 * 60), "uma por árvore por dia")
	assert_false(m.harvest(&"mangueira_x", 1))

func test_no_jogo_verde_avisa_sem_fruta_avisa_e_madura_entra_na_mochila_e_da_energia():
	await _make()
	GameClock.model.minutes = 9.0 * 60.0
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(&"mangueira_0")
	assert_eq(GameState.inventory.count(&"manga"), 0)
	assert_string_contains(heard[0][0], "verde")
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"mangueira_2")
	assert_string_contains(heard[1][0], "sem fruta")
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"mangueira_1")
	assert_eq(GameState.inventory.count(&"manga"), 1)
	GameState.energy.value = 20.0
	assert_true(Consumables.use(&"manga", GameState.inventory, GameState.energy, GameState.BALANCE)["ok"])
	assert_eq(GameState.energy.value, 20.0 + GameState.BALANCE.energy_mango)

func test_frutinhas_e_prompts_mostram_o_estado():
	await _make()
	GameClock.model.minutes = 9.0 * 60.0
	var ctl: MangoController = street.get_node("MangoController")
	ctl._process(0.1)
	assert_string_contains(ctl._nodes[&"mangueira_0"].data.prompt, "verde")
	assert_eq(ctl.fruits[&"mangueira_0"][0].texture, MangoController.TEX_GREEN)
	assert_eq(ctl.fruits[&"mangueira_1"][0].texture, MangoController.TEX_RIPE)
	assert_false(ctl.fruits[&"mangueira_2"][0].visible, "sem fruta: nada na copa")
	GameClock.model.minutes = 12.0 * 60.0
	ctl._process(0.1)
	assert_eq(ctl.fruits[&"mangueira_0"][0].texture, MangoController.TEX_RIPE, "a verde amadureceu")

func test_colheita_vai_para_o_save():
	GameState.mango.harvest(&"mangueira_1", 4, 12 * 60)
	var data := GameState.export_progress()
	GameState.mango.reset()
	GameState.import_progress(data)
	assert_false(GameState.mango.can_harvest(&"mangueira_1", 4, 12 * 60))
