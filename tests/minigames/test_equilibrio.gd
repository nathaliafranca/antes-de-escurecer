extends GutTest
## Equilíbrio no meio-fio: vento crescente, empurrões, 3 quedas, pontos, estrelas e recorde.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_equilibrio.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

## Um jogador "esperto": olha a cada 0,12 s e empurra contra a queda.
func _bot_seconds(g: BalanceGame, seconds: float) -> void:
	var t := 0.0
	var next_look := 0.0
	while t < seconds and g.phase == &"play":
		if t >= next_look:
			next_look = t + 0.12
			var lean := g.side + g.vel * 0.3
			if lean > 4.0:
				g.push(0)
			elif lean < -4.0:
				g.push(1)
		g.tick(1.0 / 60.0)
		t += 1.0 / 60.0

func test_sem_fazer_nada_cai_rapido():
	var g := BalanceGame.new()
	g.start(1)
	for i in 600:
		g.tick(1.0 / 60.0)
		if g.phase == &"fall":
			break
	assert_eq(g.phase, &"fall")
	assert_lt(g.elapsed, 6.0)
	assert_eq(g.lives, BalanceGame.LIVES - 1)

func test_jogando_direito_aguenta_bastante():
	for seed_value in [1, 2, 3, 4, 5]:
		var g := BalanceGame.new()
		g.start(seed_value)
		_bot_seconds(g, 20.0)
		assert_gte(g.elapsed, 12.0, "seed %d aguentou %.1f s" % [seed_value, g.elapsed])

func test_o_vento_cresce_com_o_tempo():
	var g := BalanceGame.new()
	g.start(1)
	var w0 := g.wind_strength()
	g.elapsed = 30.0
	assert_gt(g.wind_strength(), w0)

func test_queda_tira_vida_e_volta_ao_centro_depois_de_um_instante():
	var g := BalanceGame.new()
	var fell: Array = []
	g.fell.connect(func(n): fell.append(n))
	g.start(1)
	g.side = BalanceGame.LIMIT + 1.0
	g.vel = 0.0
	g.tick(0.01)
	assert_eq(g.phase, &"fall")
	assert_eq(fell, [BalanceGame.LIVES - 1])
	g.tick(BalanceGame.FALL_SECONDS + 0.01)
	assert_eq(g.phase, &"play")
	assert_eq(g.side, 0.0)

func test_tres_quedas_acabam_com_pontos_do_tempo_em_pe():
	var g := BalanceGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start(1)
	g.elapsed = 31.0
	for i in BalanceGame.LIVES:
		g.side = BalanceGame.LIMIT + 1.0
		g.tick(0.01)
		g.tick(BalanceGame.FALL_SECONDS + 0.01)
	assert_eq(g.phase, &"over")
	assert_eq(g.stars, 2)
	assert_gte(g.points, 310)
	assert_eq(done, [true])

func test_cair_cedo_nao_vence():
	var g := BalanceGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start(1)
	for i in BalanceGame.LIVES:
		g.side = BalanceGame.LIMIT + 1.0
		g.tick(0.01)
		g.tick(BalanceGame.FALL_SECONDS + 0.01)
	assert_eq(done, [false])
	assert_eq(g.stars, 0)

func test_chegar_aos_60_segundos_encerra():
	var g := BalanceGame.new()
	g.start(1)
	g.elapsed = BalanceGame.MAX_SECONDS - 0.01
	g.side = 0.0
	g.vel = 0.0
	g.tick(0.02)
	assert_eq(g.phase, &"over")
	assert_eq(g.stars, 3)

func test_empurrar_so_vale_em_pe():
	var g := BalanceGame.new()
	g.start(1)
	g.push(1)
	assert_gt(g.vel, 0.0)
	g.vel = 0.0
	g.phase = &"fall"
	g.push(0)
	assert_eq(g.vel, 0.0)

func test_tela_registra_recorde_e_pede_estrelas():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 60.0
	screen.open()
	screen.play(3)
	assert_eq(screen.current, 3)
	screen.balance.elapsed = 46.0
	for i in BalanceGame.LIVES:
		screen.balance.side = BalanceGame.LIMIT + 1.0
		screen.balance.tick(0.01)
		screen.balance.tick(BalanceGame.FALL_SECONDS + 0.01)
	assert_eq(screen.mode, &"result")
	assert_true(screen.last_ok)
	assert_true(screen.new_record)
	assert_eq(GameState.records.best_stars(3), 3)
	assert_true(&"brincadeira_equilibrio" in GameState.notebook_events)
	screen.close()
