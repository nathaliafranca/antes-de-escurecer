extends GutTest
## Gol de chinelo: 5 chutes, mira + força, pontos, estrelas, recorde e o dedão machucado.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _shot(g: ChineloGame, aim: float, force: float) -> void:
	g.marker = aim
	g.press()
	g.power = force
	g.press()
	g.tick(ChineloGame.FLIGHT_SECONDS + 0.1)

func test_julgamento_por_mira_e_forca():
	assert_eq(ChineloGame.judge(5.0, 0.7)["points"], 3)
	assert_eq(ChineloGame.judge(30.0, 0.7)["points"], 2)
	assert_eq(ChineloGame.judge(-50.0, 0.7)["outcome"], &"trave")
	assert_eq(ChineloGame.judge(100.0, 0.7)["outcome"], &"fora")
	assert_eq(ChineloGame.judge(0.0, 0.1)["outcome"], &"fraco")
	assert_eq(ChineloGame.judge(0.0, 0.9)["outcome"], &"forte")
	assert_eq(ChineloGame.judge(0.0, 0.97)["outcome"], &"dedao")
	assert_eq(ChineloGame.judge(0.0, 0.4)["points"], 1, "bola mole só raspa")

func test_cinco_chutes_somam_pontos_e_estrelas():
	var g := ChineloGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start()
	for i in ChineloGame.SHOTS:
		assert_true(g.running())
		_shot(g, 0.0, 0.7)
	assert_eq(g.points, 15)
	assert_eq(g.stars, 3)
	assert_false(g.hurt)
	assert_eq(done, [true])
	assert_false(g.running())

func test_errar_tudo_da_zero_estrelas_e_nao_vence():
	var g := ChineloGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start()
	for i in ChineloGame.SHOTS:
		_shot(g, 120.0, 0.7)
	assert_eq(g.points, 0)
	assert_eq(g.stars, 0)
	assert_eq(done, [false])

func test_dedao_acaba_o_jogo_na_hora():
	var g := ChineloGame.new()
	g.start()
	_shot(g, 0.0, 0.7)
	_shot(g, 0.0, 0.98)
	assert_eq(g.phase, &"hurt")
	g.tick(ChineloGame.HURT_SECONDS + 0.1)
	assert_eq(g.phase, &"over")
	assert_true(g.hurt)
	assert_eq(g.points, 3)
	assert_eq(g.shot, 1, "o segundo chute não conta como feito")

func test_a_mira_e_a_forca_andam_sozinhas():
	var g := ChineloGame.new()
	g.start()
	g.tick(0.3)
	assert_ne(g.marker, 0.0)
	g.press()
	assert_eq(g.phase, &"power")
	g.tick(0.3)
	assert_gt(g.power, 0.0)
	assert_lte(g.power, 1.0)

func test_recorde_guarda_o_melhor_e_vai_para_o_save():
	var r := MinigameRecords.new()
	assert_true(r.submit(0, 7, 2))
	assert_false(r.submit(0, 5, 1), "pior não é recorde")
	assert_true(r.submit(0, 9, 2))
	assert_eq(r.best_score(0), 9)
	var r2 := MinigameRecords.new()
	r2.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	assert_eq(r2.best_score(0), 9)
	assert_eq(r2.best_stars(0), 2)

func test_dedao_machucado_manca_e_a_vo_cura_com_mertiolate():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 60.0
	screen.open()
	screen.play(0)
	_shot(screen.chinelo, 0.0, 0.98)
	screen.chinelo.tick(ChineloGame.HURT_SECONDS + 0.1)
	assert_eq(screen.mode, &"result")
	assert_true(GameState.condition.toe_hurt)
	assert_lt(GameState.condition.speed_multiplier(), 1.0)
	assert_true(GameState.records.has(0), "o resultado entra no recorde")
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	(street.get_node("InteriorTalk") as InteriorTalk).talk(&"casa:avo", true)
	assert_false(GameState.condition.toe_hurt, "mertiolate curou")
	assert_gt(heard.size(), 0)
	screen.close()

func test_novo_dia_cura_o_dedao():
	GameState.condition.hurt_toe()
	GameState.start_new_day()
	assert_false(GameState.condition.toe_hurt)
