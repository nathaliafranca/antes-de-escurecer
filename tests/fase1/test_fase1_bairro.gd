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

func test_uma_manga_por_arvore_por_dia_e_no_dia_seguinte_tem_outra():
	var m := MangoHarvest.new()
	assert_eq(m.available_today(1), MangoHarvest.TREES.size())
	assert_true(m.harvest(&"mangueira_0", 1))
	assert_false(m.harvest(&"mangueira_0", 1), "uma por árvore por dia")
	assert_true(m.harvest(&"mangueira_1", 1), "outra árvore pode")
	assert_true(m.harvest(&"mangueira_0", 2), "no dia seguinte tem outra")
	assert_false(m.harvest(&"mangueira_x", 2), "árvore que não existe")

func test_colher_manga_no_jogo_poe_na_mochila_uma_vez_e_recupera_energia_ao_comer():
	await _make()
	GameClock.model.minutes = 15.0 * 60.0          # as mangas já amadureceram
	EventBus.interaction_performed.emit(&"mangueira_2")
	assert_eq(GameState.inventory.count(&"manga"), 1)
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"mangueira_2")
	assert_eq(GameState.inventory.count(&"manga"), 1, "sem duplicar no mesmo dia")
	GameState.energy.value = 20.0
	var r := Consumables.use(&"manga", GameState.inventory, GameState.energy, GameState.BALANCE)
	assert_true(r["ok"])
	assert_eq(GameState.energy.value, 20.0 + GameState.BALANCE.energy_mango)
	GameState.start_new_day()
	GameClock.model.minutes = 15.0 * 60.0
	EventBus.interaction_performed.emit(&"mangueira_2")
	assert_eq(GameState.inventory.count(&"manga"), 1, "no dia seguinte colhe de novo (a de ontem já foi comida)")

func test_colheita_vai_para_o_save():
	GameState.mango.harvest(&"mangueira_3", 4)
	var data := GameState.export_progress()
	GameState.mango.reset()
	GameState.import_progress(data)
	assert_false(GameState.mango.can_harvest(&"mangueira_3", 4))
