extends GutTest
## Chuva (PR #28): modelo, agenda, estado da criança, barquinhos e a convivência com os interiores.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var view: WeatherView

func _make_street() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	view = street.get_node("WeatherView")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	street.get_node("MotherController").roll_provider = func() -> float: return 0.99
	await wait_physics_frames(3)

func before_each():
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

# --- modelo ---

func test_chuva_sobe_em_rampa_e_acaba_sozinha():
	var m := WeatherModel.new()
	m.ramp_seconds = 5.0
	m.start(10.0)
	assert_true(m.raining)
	m.tick(2.5)
	assert_almost_eq(m.intensity, 0.5, 0.01)
	m.tick(2.5)
	assert_eq(m.intensity, 1.0)
	m.tick(6.0)                       # a duração (10 s) acabou
	assert_false(m.raining)
	m.tick(5.0)
	assert_eq(m.intensity, 0.0)

func test_chao_seca_devagar_depois_da_chuva():
	var m := WeatherModel.new()
	m.ramp_seconds = 1.0
	m.dry_seconds = 10.0
	m.start(3.0)
	m.tick(1.0)
	m.tick(1.0)
	m.tick(1.0)
	m.tick(1.0)
	assert_true(m.ground_wet())
	m.tick(5.0)
	assert_true(m.ground_wet(), "ainda molhado")
	m.tick(10.0)
	assert_false(m.ground_wet())

func test_enxurrada_so_corre_com_chuva_forte_o_bastante():
	var m := WeatherModel.new()
	m.ramp_seconds = 10.0
	m.start(100.0)
	m.tick(1.0)
	assert_false(m.runoff_active())
	m.tick(3.0)
	assert_true(m.runoff_active())

func test_agenda_do_dia_e_deterministica():
	assert_eq(WeatherModel.plan_day(0.9, 0.5, 0.3, 780, 1020), -1)
	assert_eq(WeatherModel.plan_day(0.1, 0.0, 0.3, 780, 1020), 780)
	assert_eq(WeatherModel.plan_day(0.1, 0.5, 0.3, 780, 1020), 900)

# --- ativação no jogo ---

func test_chuva_comeca_na_hora_marcada_e_para_com_o_relogio():
	await _make_street()
	GameState.rain_start_minute = 800
	EventBus.time_changed.emit(799)
	assert_false(GameState.weather.raining)
	EventBus.time_changed.emit(800)
	assert_true(GameState.weather.raining)
	var before := GameState.weather.remaining
	GameClock.hold(&"teste")
	GameState.tick_weather(5.0)
	assert_eq(GameState.weather.remaining, before, "diálogo/tela parados: a chuva não anda")
	GameClock.release_hold(&"teste")
	GameState.tick_weather(5.0)
	assert_lt(GameState.weather.remaining, before)

func test_novo_dia_limpa_a_chuva_e_a_roupa_molhada():
	GameState.weather.start(50.0)
	GameState.condition.rain_exposure(100.0, 6.0)
	GameState.start_new_day()
	assert_false(GameState.weather.raining)
	assert_false(GameState.condition.wet)

func test_visual_aparece_com_chuva_e_some_sem_ela():
	await _make_street()
	assert_false(view.is_rain_visible())
	GameState.weather.start(100.0)
	GameState.weather.tick(6.0)
	await wait_physics_frames(10)
	assert_true(view.is_rain_visible())
	assert_true(view._runoff[0].visible)
	assert_true(view._runoff[1].flip_v, "a sarjeta de baixo é espelhada")
	GameState.weather.reset()
	await wait_physics_frames(10)
	assert_false(view.is_rain_visible())

func test_chuva_fica_abaixo_do_hud():
	await _make_street()
	var hud := street.get_node("HUD")
	assert_lt(view._rain_layer.get_index(), hud.get_index())
	assert_lte(view._rain_layer.layer, hud.layer)

func test_nos_interiores_a_chuva_some_mas_o_estado_continua():
	await _make_street()
	GameState.weather.start(100.0)
	GameState.weather.tick(6.0)
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	var n := 0
	while not (manager.current == &"casa" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	await wait_physics_frames(3)
	assert_false(view.is_rain_visible())
	assert_lt(view._tint.color.r, 1.0, "dentro de casa a luz esfria um pouco com a chuva")
	assert_gt(view._tint.color.r, WeatherView.COOL_TINT.r, "mas menos que na rua")
	assert_false(view._ground.visible)
	assert_true(GameState.weather.raining, "a chuva continua contando lá fora")
	manager.return_to_street()
	n = 0
	while not (manager.current == &"rua" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	await wait_physics_frames(3)
	assert_true(view.is_rain_visible())
	assert_true(GameState.weather.raining)

# --- roupa molhada ---

func test_fica_molhado_depois_de_um_tempo_na_chuva_e_continua_molhado():
	await _make_street()
	var sheet_dry := player.visual.get_layer(&"outfit").texture
	GameState.weather.start(100.0)
	GameState.weather.tick(6.0)
	for i in 40:
		view._expose(0.5)
	assert_true(GameState.condition.wet)
	assert_true(player.visual.is_wet())
	assert_ne(player.visual.get_layer(&"outfit").texture, sheet_dry, "a roupa trocou de arte")
	GameState.weather.reset()
	assert_true(GameState.condition.wet, "a chuva parou, a roupa continua molhada")
	GameState.condition.dry()
	assert_false(player.visual.is_wet())

func test_outras_camadas_nao_mudam_ao_molhar():
	await _make_street()
	var hair := player.visual.get_layer(&"hair_front").texture
	GameState.condition.rain_exposure(100.0, 6.0)
	assert_eq(player.visual.get_layer(&"hair_front").texture, hair)

func test_mae_reconhece_a_roupa_molhada_uma_vez():
	await _make_street()
	GameState.condition.rain_exposure(100.0, 6.0)
	var mother: MotherController = street.get_node("MotherController")
	var heard: Array = []
	EventBus.dialog_requested.connect(func(lines): heard.append(lines))
	mother._enter_house()
	assert_string_contains(str(heard[0][0].text), "roupa molhada")
	mother._enter_house()
	var second := " ".join(heard[1].map(func(l): return l.text if l is DialogLine else str(l)))
	assert_false(second.contains("roupa molhada"), "não repete o comentário")

# --- barquinhos ---

func test_barquinho_so_com_a_enxurrada_correndo_e_no_maximo_tres():
	var b := PaperBoats.new()
	assert_false(b.place(100.0, 0, false), "sarjeta seca")
	for i in 3:
		assert_true(b.place(100.0 + i, 0, true))
	assert_false(b.place(200.0, 1, true), "o limite é 3")
	assert_eq(b.count(), 3)

func test_barquinhos_acompanham_o_fluxo_e_saem_no_fim_da_rua():
	var b := PaperBoats.new()
	b.place(740.0, 1, true)
	var x0: float = b.boats[0]["x"]
	b.update(0.1, true)
	assert_gt(b.boats[0]["x"], x0, "vai para a direita")
	b.update(2.0, true)
	assert_eq(b.count(), 0, "saiu da área válida")

func test_barquinhos_somem_quando_a_enxurrada_para():
	var b := PaperBoats.new()
	b.place(100.0, 0, true)
	b.update(0.1, false)
	assert_eq(b.count(), 0)

func test_sarjeta_seca_nao_oferece_interacao_e_molhada_oferece():
	await _make_street()
	var spot: Interactable = view._spots[0]
	assert_false(spot.monitorable)
	GameState.weather.start(100.0)
	GameState.weather.tick(6.0)
	await wait_physics_frames(4)
	assert_true(spot.monitorable)

func test_colocar_barquinho_pela_interacao():
	await _make_street()
	GameState.weather.start(100.0)
	GameState.weather.tick(6.0)
	player.position = Vector2(300, 150)
	EventBus.interaction_performed.emit(&"sarjeta_cima")
	assert_eq(view.boat_count(), 1)
	assert_eq(view._boat_nodes.size(), 1)
	for i in 5:
		EventBus.interaction_performed.emit(&"sarjeta_cima")
	assert_eq(view.boat_count(), 3)

func test_portas_continuam_interagiveis_com_chuva():
	await _make_street()
	GameState.weather.start(100.0)
	GameState.weather.tick(6.0)
	player.position = street.get_node("Objects/casa").position
	await wait_physics_frames(4)
	assert_eq(street.get_node("HUD/Prompt").text, "E: Entrar em casa")
