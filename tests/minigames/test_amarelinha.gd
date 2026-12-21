extends GutTest
## Amarelinha: casas embaralhadas, 3 tentativas, relógio, pontos, estrelas e recorde.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_amarelinha.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _cell_of(g: HopscotchGame, n: int) -> int:
	return g.layout.find(n)

func _hop(g: HopscotchGame, n: int) -> void:
	g.cursor = _cell_of(g, n)
	g.confirm()

func test_as_casas_vem_embaralhadas_mas_completas():
	var g := HopscotchGame.new()
	g.start(7)
	var sorted := g.layout.duplicate()
	sorted.sort()
	assert_eq(sorted, [1, 2, 3, 4, 5, 6, 7, 8])
	var differs := false
	for s in range(1, 6):
		var o := HopscotchGame.new()
		o.start(s)
		if o.layout != [1, 2, 3, 4, 5, 6, 7, 8]:
			differs = true
	assert_true(differs, "não vem sempre em ordem")

func test_acertar_a_ordem_toda_vence_com_pontos_e_estrelas():
	var g := HopscotchGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start(3)
	g.tick(10.0)
	for n in range(1, 9):
		_hop(g, n)
	assert_eq(done, [true])
	assert_true(g.won)
	assert_eq(g.points, int((HopscotchGame.TIME_LIMIT - 10.0) * HopscotchGame.POINTS_PER_SECOND))
	assert_eq(g.stars, 3)

func test_estrelas_pelo_tempo():
	assert_eq(HopscotchGame.stars_for(10.0), 3)
	assert_eq(HopscotchGame.stars_for(15.0), 2)
	assert_eq(HopscotchGame.stars_for(25.0), 1)
	assert_eq(HopscotchGame.stars_for(31.0), 0)

func test_errar_perde_tentativa_volta_ao_um_e_embaralha():
	var g := HopscotchGame.new()
	g.start(5)
	_hop(g, 1)
	_hop(g, 2)
	assert_eq(g.next_number, 3)
	g.cursor = _cell_of(g, 7)
	g.confirm()
	assert_eq(g.lives, HopscotchGame.LIVES - 1)
	assert_eq(g.next_number, 1)
	assert_true(g.running)
	assert_eq(g.mistakes, 1)

func test_tres_erros_acabam_o_jogo():
	var g := HopscotchGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start(9)
	for i in HopscotchGame.LIVES:
		g.cursor = _cell_of(g, 5)
		g.confirm()
	assert_eq(done, [false])
	assert_false(g.running)

func test_o_tempo_acaba_o_jogo():
	var g := HopscotchGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start(1)
	g.tick(HopscotchGame.TIME_LIMIT + 0.1)
	assert_eq(done, [false])

func test_casa_ja_feita_nao_conta_como_erro():
	var g := HopscotchGame.new()
	g.start(2)
	_hop(g, 1)
	g.cursor = _cell_of(g, 1)
	g.confirm()
	assert_eq(g.lives, HopscotchGame.LIVES)

func test_tela_registra_recorde_e_estrelas():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 60.0
	screen.open()
	screen.play(1)
	assert_eq(screen.current, 1)
	screen.hop.tick(5.0)
	for n in range(1, 9):
		_hop(screen.hop, n)
	assert_eq(screen.mode, &"result")
	assert_true(screen.last_ok)
	assert_true(screen.new_record)
	assert_eq(GameState.records.best_stars(1), 3)
	assert_true(&"brincadeira_amarelinha" in GameState.notebook_events)
	screen.play(1)
	for i in HopscotchGame.LIVES:
		screen.hop.cursor = _cell_of(screen.hop, 5)
		screen.hop.confirm()
		if not screen.hop.running:
			break
	assert_eq(screen.mode, &"result")
	assert_false(screen.last_ok)
	screen.close()
