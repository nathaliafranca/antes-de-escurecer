extends GutTest
## Energia viva, moedas escondidas, mangas só maduras e as dez brincadeiras.

const STREET := preload("res://src/world/street.tscn")
var street: Street

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _make() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	await wait_physics_frames(4)

# --- energia viva ---

func test_barra_de_energia_desce_e_sobe_suavemente_e_brilha_ao_recuperar():
	await _make()
	var bar: EnergyBar = street.get_node("HUD/EnergyBar")
	GameState.energy.value = 50.0
	GameState.energy.changed.emit()
	assert_gt(bar.shown, 50.0, "ainda não chegou: a barra desce animada")
	bar._process(2.0)
	assert_eq(bar.shown, 50.0)
	GameState.energy.recover(30.0)
	assert_gt(bar.flash, 0.0, "brilho de recuperação")
	bar._process(1.0)
	assert_eq(bar.flash, 0.0)

func test_energia_baixa_avisa_uma_vez_por_dia_e_o_gasto_se_ve():
	await _make()
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	GameState.energy.value = 20.0
	GameState.energy.changed.emit()
	assert_eq(heard.size(), 1)
	assert_string_contains(heard[0][0], "cansado")
	GameState.energy.value = 15.0
	GameState.energy.changed.emit()
	assert_eq(heard.size(), 1, "só uma vez por dia")
	assert_true(GameState.energy.is_low())

func test_andar_gasta_uma_celula_em_menos_de_um_minuto():
	var e := EnergyModel.new()
	e.walk_drain = GameState.BALANCE.energy_walk_drain
	e.drain_walk(40.0)
	assert_lte(e.cells(), 9)

# --- moedas escondidas ---

func test_moedas_so_aparecem_perto_e_o_brilho_denuncia_a_poucos_passos():
	await _make()
	var ctl: CoinsController = street.get_node("CoinsController")
	var p: Dictionary = ctl.pickups[&"moeda_lixeira"]
	var at: Vector2 = ctl._spot(&"moeda_lixeira")["at"]
	street.player.position = at + Vector2(0, 80)
	ctl._process(0.1)
	assert_false(p["sprite"].visible)
	assert_false(p["glint"].visible)
	street.player.position = at + Vector2(0, 34)
	ctl._process(0.1)
	assert_true(p["glint"].visible, "brilho tímido a poucos passos")
	assert_false(p["sprite"].visible)
	street.player.position = at + Vector2(0, 8)
	ctl._process(0.1)
	assert_true(p["sprite"].visible, "a moeda só aparece quando chega perto")

func test_nenhuma_moeda_na_cara_do_jogador_no_inicio():
	var start := Vector2(168, 152)
	for s in CoinsController.SPOTS:
		assert_gt(s["at"].distance_to(start), CoinsController.GLINT_RANGE * 2.0, "longe de onde a criança começa")

# --- mangas maduras ---

func test_manga_verde_nao_colhe_so_madura_e_cada_arvore_tem_seu_horario():
	var m := MangoHarvest.new()
	assert_false(m.is_ripe(&"mangueira_0", 10 * 60), "10h: verde")
	assert_true(m.is_ripe(&"mangueira_0", 11 * 60))
	assert_false(m.can_harvest(&"mangueira_0", 1, 10 * 60))
	assert_true(m.can_harvest(&"mangueira_0", 1, 11 * 60))
	assert_false(m.is_ripe(&"mangueira_4", 16 * 60))
	assert_eq(m.available_today(1, 8 * 60), 0)
	assert_eq(m.available_today(1, 18 * 60), MangoHarvest.TREES.size())

func test_no_jogo_manga_verde_avisa_e_nao_entra_na_mochila():
	await _make()
	GameClock.model.minutes = 9.0 * 60.0
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(&"mangueira_2")
	assert_eq(GameState.inventory.count(&"manga"), 0)
	assert_string_contains(heard[0][0], "verde")
	var ctl: MangoController = street.get_node("MangoController")
	ctl._process(0.1)
	assert_string_contains(ctl._nodes[&"mangueira_2"].data.prompt, "verde")
	GameClock.model.minutes = 15.0 * 60.0
	ctl._process(0.1)
	assert_string_contains(ctl._nodes[&"mangueira_2"].data.prompt, "madura")

# --- minigames ---

func _aim_win(m: MinigameModel, game: int) -> void:
	m.start(game)
	m.elapsed = 0.0
	m.marker = 0.0
	m.act(0)

func test_gol_de_chinelo_acerta_no_meio_e_erra_na_ponta():
	var m := MinigameModel.new()
	m.start(0)
	m.marker = 120.0
	m.act(0)
	assert_true(m.running, "errou: continua tentando")
	assert_string_contains(m.message, "Quase")
	m.marker = 10.0
	m.act(0)
	assert_false(m.running)

func test_pedrinha_e_pocas_pedem_tres_acertos_e_o_aviao_duas_dobras_antes():
	var m := MinigameModel.new()
	m.start(4)
	for i in 3:
		m.marker = 0.0
		m.act(0)
	assert_false(m.running)
	m.start(5)
	m.marker = 0.0
	m.act(0)
	m.act(0)
	assert_true(m.running, "duas dobras ainda não lançam")
	m.act(0)
	assert_false(m.running)

func test_amarelinha_em_ordem_ganha_e_fora_de_ordem_recomeca():
	var m := MinigameModel.new()
	m.start(1)
	m.cursor = 3
	m.confirm()
	assert_eq(m.next_cell, 0)
	assert_string_contains(m.message, "Fora de ordem")
	for i in 8:
		m.cursor = i
		m.confirm()
	assert_false(m.running)

func test_corrida_e_perna_no_sofa_exigem_alternar_os_pes():
	var m := MinigameModel.new()
	m.start(8)
	for i in 6:
		m.act(0)
	assert_eq(m.score, 1, "o mesmo pé duas vezes não conta")
	m.start(8)
	for i in 6:
		m.act(i % 2)
	assert_false(m.running)
	m.start(2)
	for i in MinigameModel.RACE_GOAL:
		m.act(i % 2)
	assert_false(m.running)
	m.start(2)
	m.tick(MinigameModel.RACE_SECONDS + 0.1)
	assert_false(m.running, "o amigo chegou primeiro")

func test_equilibrio_cai_se_nao_corrige_e_ganha_se_aguenta_cinco_segundos():
	var m := MinigameModel.new()
	m.start(3)
	m.tick(1.0)
	assert_false(m.running, "deriva forte sem correção")
	m.start(3)
	var t := 0.0
	while m.running and t < 6.0:
		m.tick(0.1)
		t += 0.1
		if m.side > 20.0:
			m.act(0)
		elif m.side < -20.0:
			m.act(1)
	assert_gte(t, MinigameModel.BALANCE_SECONDS - 0.2)
	assert_false(m.running)

func test_plastico_bolha_estoura_as_doze_e_bolhas_de_sabao_primeiro_sopra():
	var m := MinigameModel.new()
	m.start(7)
	for i in 12:
		m.cursor = i
		m.confirm()
		m.confirm()                      # estourar de novo a mesma não conta
	assert_false(m.running)
	m.start(9)
	m.cursor = 0
	m.confirm()
	assert_eq(m.popped, 0, "ainda não soprou")
	for i in MinigameModel.BUBBLES:
		m.act(0)
	for i in MinigameModel.BUBBLES:
		m.cursor = i
		m.confirm()
	assert_false(m.running)

func test_hub_tem_dez_brincadeiras_com_cenario_e_nomes():
	assert_eq(MinigameModel.NAMES.size(), 10)
	assert_eq(MinigameModel.MEMORY_IDS.size(), 10)
	assert_eq(MinigameScreen.BACKDROPS.size(), 10)
	for path in MinigameScreen.BACKDROPS:
		assert_true(ResourceLoader.exists(path), path)

func test_tela_gasta_energia_passa_o_tempo_suja_o_pe_e_registra_a_lembranca_uma_vez():
	await _make()
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	var minutes_before := GameClock.model.minutes
	GameState.energy.value = 60.0
	screen.open()
	assert_true(screen.is_open())
	screen.play(0)
	assert_eq(GameState.energy.value, 60.0 - MinigameScreen.ENERGY_COST)
	screen.model.marker = 0.0
	screen.model.act(0)
	assert_eq(screen.mode, &"result")
	assert_true(screen.last_ok)
	assert_gt(GameClock.model.minutes, minutes_before, "o relógio do jogo andou")
	assert_true(GameState.condition.feet_dirty, "gol de chinelo suja o pé")
	assert_true(&"brincadeira_gol" in GameState.notebook_events)
	screen.play(0)
	screen.model.marker = 0.0
	screen.model.act(0)
	assert_eq(GameState.notebook_events.count(&"brincadeira_gol"), 1, "uma vez só")
	screen.close()
	assert_false(screen.is_open())

func test_cansado_demais_nao_brinca_e_sair_em_qualquer_etapa_nao_prende():
	await _make()
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	screen.open()
	GameState.energy.value = 5.0
	screen.play(1)
	assert_eq(screen.mode, &"hub")
	assert_string_contains(screen.model.message, "cansado")
	GameState.energy.value = 80.0
	screen.play(1)
	assert_eq(screen.mode, &"play")
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(screen.is_open(), "novo dia fecha")
	assert_false(GameClock.is_stopped())
	assert_eq(street.player.position, MapLayout.load_file(street.layout_path).spawn_position())

func test_memorias_das_brincadeiras_aparecem_no_caderno_so_depois_de_ganhar():
	assert_false("Gol de chinelo no campinho" in Memories.unlocked(GameState.notebook_events))
	GameState.note_event(&"brincadeira_gol")
	assert_true("Gol de chinelo no campinho" in Memories.unlocked(GameState.notebook_events))
