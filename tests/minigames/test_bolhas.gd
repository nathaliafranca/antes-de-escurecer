extends GutTest
## Bolhas de sabão: mira, estouro, combo, bolha dourada, fugas, estrelas e recorde.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_bolhas.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _put(g: BubbleGame, at: Vector2, golden: bool = false) -> void:
	g.bubbles.append({"pos": at, "base_x": at.x, "phase": 0.0, "rise": 0.0, "golden": golden})

## Jogador "esperto": a cada 0,25 s vai para a bolha mais alta e estoura quando chega.
func _bot(g: BubbleGame) -> void:
	var t := 0.0
	var dt := 1.0 / 60.0
	var next_pop := 0.0
	while g.running:
		var target := Vector2.ZERO
		var found := false
		for b in g.bubbles:
			if not found or b["pos"].y < target.y:
				target = b["pos"]
				found = true
		if found:
			g.move((target - g.cursor).limit_length(1.0), dt)
			if t >= next_pop and g.cursor.distance_to(target) < 8.0:
				g.pop()
				next_pop = t + 0.25
		g.tick(dt)
		t += dt

func test_estourar_perto_da_mira_pontua_e_faz_combo():
	var g := BubbleGame.new()
	g.start(1)
	g.cursor = Vector2(200, 150)
	_put(g, Vector2(205, 152))
	g.pop()
	assert_eq(g.points, 1)
	assert_eq(g.combo, 1)
	assert_eq(g.bubbles.size(), 0)

func test_multiplicador_sobe_a_cada_tres_ate_x4():
	var g := BubbleGame.new()
	g.start(1)
	g.combo = 0
	assert_eq(g.multiplier(), 1)
	g.combo = 3
	assert_eq(g.multiplier(), 2)
	g.combo = 30
	assert_eq(g.multiplier(), BubbleGame.MAX_MULT)

func test_dourada_vale_cinco_vezes_o_multiplicador():
	var g := BubbleGame.new()
	g.start(1)
	g.cursor = Vector2(200, 150)
	g.combo = 3
	_put(g, Vector2(200, 150), true)
	g.pop()
	assert_eq(g.points, BubbleGame.GOLDEN_POINTS * 2 + 0)

func test_errar_o_estouro_zera_o_combo():
	var g := BubbleGame.new()
	g.start(1)
	g.combo = 5
	g.cursor = Vector2(100, 120)
	_put(g, Vector2(400, 200))
	g.pop()
	assert_eq(g.combo, 0)
	assert_eq(g.points, 0)
	assert_eq(g.bubbles.size(), 1, "a bolha longe continua")

func test_bolha_que_foge_pelo_topo_zera_o_combo_e_conta_fuga():
	var g := BubbleGame.new()
	g.start(1)
	g.combo = 4
	g.bubbles.append({"pos": Vector2(200, BubbleGame.AREA.position.y - 5.0), "base_x": 200.0, "phase": 0.0, "rise": 30.0, "golden": false})
	g.tick(0.1)
	assert_eq(g.escaped, 1)
	assert_eq(g.combo, 0)

func test_a_mira_fica_dentro_da_area():
	var g := BubbleGame.new()
	g.start(1)
	g.move(Vector2(-1, -1), 100.0)
	assert_eq(g.cursor, BubbleGame.AREA.position)
	g.move(Vector2(1, 1), 100.0)
	assert_eq(g.cursor, BubbleGame.AREA.end)

func test_aparecem_bolhas_com_o_tempo_e_o_jogo_acaba_em_30_s():
	var g := BubbleGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start(2)
	for i in int(5.0 * 60):
		g.tick(1.0 / 60.0)
	assert_gt(g.bubbles.size() + g.escaped, 2)
	g.tick(BubbleGame.SECONDS)
	assert_false(g.running)
	assert_eq(done, [false], "sem estourar nada não vence")

func test_sem_jogar_zero_e_jogando_bem_da_estrelas():
	var idle := BubbleGame.new()
	idle.start(3)
	while idle.running:
		idle.tick(1.0 / 60.0)
	assert_eq(idle.points, 0)
	assert_eq(idle.stars, 0)
	var g := BubbleGame.new()
	g.start(3)
	_bot(g)
	assert_gte(g.stars, 1, "o bot fez %d pontos" % g.points)
	gut.p("bot: %d pontos, combo máx %d, %d estouradas, %d fugas" % [g.points, g.best_combo, g.pops, g.escaped])

func test_estrelas_pelos_pontos():
	assert_eq(BubbleGame.stars_for(39), 0)
	assert_eq(BubbleGame.stars_for(40), 1)
	assert_eq(BubbleGame.stars_for(90), 2)
	assert_eq(BubbleGame.stars_for(150), 3)

func test_tela_registra_recorde():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 60.0
	screen.open()
	screen.play(9)
	assert_eq(screen.current, 9)
	screen.bubbles.points = 100
	screen.bubbles.pops = 30
	screen.bubbles.tick(BubbleGame.SECONDS + 0.1)
	assert_eq(screen.mode, &"result")
	assert_true(screen.last_ok)
	assert_true(screen.new_record)
	assert_eq(GameState.records.best_stars(9), 2)
	assert_true(&"brincadeira_sabao" in GameState.notebook_events)
	screen.close()
