extends GutTest
## Corrida até o poste: melhor de 3 contra o amigo, largada, tropeço, dificuldade crescente e recorde.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_corrida.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _go(g: RaceGame) -> void:
	g.tick(RaceGame.COUNT_STEP * 3.0 + 0.01)

## Corre os 16 passos alternando, sem deixar o tempo passar muito.
func _sprint(g: RaceGame) -> void:
	for i in RaceGame.STEPS_TO_FINISH:
		g.press(i % 2)

func _skip_between(g: RaceGame) -> void:
	g.tick(RaceGame.BETWEEN_SECONDS + 0.01)

func test_largar_antes_nao_vale():
	var g := RaceGame.new()
	g.start()
	g.press(0)
	assert_eq(g.steps, 0)
	assert_string_contains(g.message, "ainda não")
	assert_eq(g.countdown(), 3)

func test_alternar_os_pes_e_o_botao_unico():
	var g := RaceGame.new()
	g.start()
	_go(g)
	g.press(-1)
	g.press(-1)
	g.press(-1)
	assert_eq(g.steps, 3, "[E] alterna sozinho")

func test_repetir_o_pe_tropeca_e_trava_um_instante():
	var g := RaceGame.new()
	g.start()
	_go(g)
	g.press(0)
	g.press(0)
	assert_eq(g.steps, 1)
	assert_gt(g.stun, 0.0)
	g.press(1)
	assert_eq(g.steps, 1, "tonto: não conta")
	g.tick(RaceGame.STUMBLE_SECONDS + 0.01)
	g.press(1)
	assert_eq(g.steps, 2)

func test_ganhar_duas_seguidas_da_tres_estrelas_e_o_amigo_acelera():
	var g := RaceGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start()
	_go(g)
	var first_rival := g.rival_time
	_sprint(g)
	assert_eq(g.wins, 1)
	assert_eq(g.phase, &"between")
	_skip_between(g)
	assert_eq(g.race_index, 1)
	assert_lt(g.rival_time, first_rival, "amigo mais rápido")
	_go(g)
	_sprint(g)
	_skip_between(g)
	assert_eq(done, [true])
	assert_eq(g.stars, 3)
	assert_gt(g.points, 2 * RaceGame.POINTS_PER_WIN - 1)

func test_perder_a_corrida_quando_o_amigo_chega_primeiro():
	var g := RaceGame.new()
	g.start()
	_go(g)
	g.tick(g.rival_time + 0.1)
	assert_eq(g.losses, 1)
	assert_false(g.last_won)

func test_perde_a_disputa_com_duas_derrotas_e_uma_vitoria_da_uma_estrela():
	assert_eq(RaceGame.stars_for(2, 1), 2)
	assert_eq(RaceGame.stars_for(1, 2), 1)
	assert_eq(RaceGame.stars_for(0, 2), 0)
	var g := RaceGame.new()
	var done: Array = []
	g.finished.connect(func(ok): done.append(ok))
	g.start()
	for i in 2:
		_go(g)
		g.tick(g.rival_time + 0.1)
		_skip_between(g)
	assert_eq(done, [false])
	assert_false(g.running())

func test_tela_registra_recorde():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 60.0
	screen.open()
	screen.play(2)
	assert_eq(screen.current, 2)
	for i in 2:
		_go(screen.race)
		_sprint(screen.race)
		_skip_between(screen.race)
	assert_eq(screen.mode, &"result")
	assert_true(screen.last_ok)
	assert_true(screen.new_record)
	assert_eq(GameState.records.best_stars(2), 3)
	assert_true(&"brincadeira_corrida" in GameState.notebook_events)
	screen.close()
