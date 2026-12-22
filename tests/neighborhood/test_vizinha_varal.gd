extends GutTest
## A vizinha, o varal ao lado da casa e o tênis no fio (arte do PR #84): rotina com a chuva, passo a passo.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var nb: NeighborhoodController

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	nb = street.get_node("NeighborhoodController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)
	nb.set_process(false)                 # os testes andam o tempo à mão

func after_each():
	GameState.start_new_game()

func _rain(on: bool) -> void:
	if on:
		GameState.weather.start(5000.0)
		GameState.weather.intensity = 1.0
	else:
		GameState.weather.reset()

## Anda `seconds` de jogo em passos de 1/30 s e confere que ela nunca "teleporta".
func _advance(seconds: float) -> float:
	var biggest := 0.0
	var t := 0.0
	while t < seconds:
		var before := nb.routine.pos
		nb._update_neighbor(1.0 / 30.0)
		biggest = maxf(biggest, before.distance_to(nb.routine.pos))
		t += 1.0 / 30.0
	return biggest

func test_o_varal_da_vizinha_fica_ao_lado_da_casa_dela_e_o_de_baixo_deu_lugar_a_pracinha():
	assert_eq(NeighborhoodController.VARAL_AT, Vector2(503, 110))
	assert_eq(nb._varal.position.x, 503.0)
	assert_true(nb._varal.visible)
	assert_false(nb._varal_rain.visible, "tempo seco: o varal ao vento")
	assert_null(street.find_child("prop_varal_0", true, false), "o varal de baixo saiu para a pracinha (PR #89)")

func test_com_tempo_seco_ela_varre_e_fica_no_lugar():
	assert_eq(nb.neighbor_state, NeighborRoutine.SWEEPING)
	_advance(3.0)
	assert_eq(nb.routine.pos, NeighborRoutine.SWEEP_FEET)
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_SWEEPER)

func test_chuva_larga_a_vassoura_anda_ate_o_varal_sem_pulos():
	_rain(true)
	var jump := _advance(0.2)
	await wait_physics_frames(2)
	assert_eq(nb.neighbor_state, NeighborRoutine.TO_LINE)
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_WALK, "sem vassoura no caminho")
	assert_eq(nb._sweeper.hframes, 4)
	assert_eq(nb._sweeper.vframes, 4)
	assert_true(nb._varal_rain.visible, "o varal troca para o da chuva")
	assert_false(nb._varal.visible)
	assert_eq(nb._varal_rain.frame, 0, "ainda com as quatro peças")
	assert_eq(nb._sweeper_talk.monitorable, false, "não dá para falar enquanto ela anda")
	var body := (nb._sweeper_body.get_child(0) as CollisionShape2D)
	assert_true(body.disabled, "sem colisão invisível pelo caminho")
	for i in 60:
		jump = maxf(jump, _advance(0.1))
	assert_lt(jump, NeighborRoutine.SPEED / 30.0 + 0.01, "nunca anda mais que um passo por quadro")

func test_recolhe_as_quatro_pecas_uma_de_cada_vez_com_o_varal_acompanhando():
	_rain(true)
	var seen_pieces: Array = []
	nb.routine.piece_taken.connect(func(i): seen_pieces.append([i, nb._varal_rain.frame]))
	var frames_seen := {}
	var t := 0.0
	while nb.neighbor_state != NeighborRoutine.TO_HOME and t < 30.0:
		_advance(1.0 / 30.0)
		t += 1.0 / 30.0
		if nb.neighbor_state == NeighborRoutine.GATHERING:
			frames_seen[nb._sweeper.frame] = true
			assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_GATHER)
			assert_eq(nb._sweeper.hframes, 32)
			var corner := Vector2(546.0 - 17.0 * nb.routine.piece, 106.0)
			assert_eq(nb._sweeper.position + Vector2(0, -40) + Vector2(0, 0), Vector2(corner.x, nb.routine.pos.y - 40.0), "o canto do quadro em (546 − 17i, 106)")
			assert_eq(nb._sweeper.position.y - 40.0, 106.0)
	assert_eq(nb.neighbor_state, NeighborRoutine.TO_HOME)
	assert_eq(seen_pieces.size(), 4)
	for i in 4:
		assert_eq(seen_pieces[i][0], i)
		assert_eq(seen_pieces[i][1], i + 1, "o estado do varal avança com a peça %d" % i)
	assert_eq(frames_seen.size(), 32, "os 32 quadros da faixa foram usados")
	assert_eq(nb._varal_rain.frame, 4, "varal vazio")
	assert_true(nb._varal_rain.visible, "e continua vazio durante a chuva")

func test_depois_caminha_ate_o_portao_entra_e_some():
	_rain(true)
	var t := 0.0
	while nb.neighbor_state != NeighborRoutine.INSIDE and t < 40.0:
		_advance(1.0 / 30.0)
		t += 1.0 / 30.0
	assert_eq(nb.neighbor_state, NeighborRoutine.INSIDE)
	assert_lt(t, 20.0, "o percurso inteiro é curto")
	assert_false(nb._sweeper.visible, "entrou em casa")
	assert_eq(nb.routine.pos, NeighborRoutine.GATE_FEET)
	await wait_physics_frames(2)
	assert_false(nb._sweeper_talk.monitorable)
	assert_true(nb._varal_rain.visible and nb._varal_rain.frame == 4)

func test_enquanto_chove_ou_o_chao_esta_molhado_ela_fica_dentro_e_depois_volta_andando():
	_rain(true)
	_advance(25.0)
	assert_eq(nb.neighbor_state, NeighborRoutine.INSIDE)
	_advance(20.0)
	assert_eq(nb.neighbor_state, NeighborRoutine.INSIDE, "chovendo: continua dentro")
	GameState.weather.reset()
	GameState.weather.wetness = 0.5
	_advance(15.0)
	assert_eq(nb.neighbor_state, NeighborRoutine.INSIDE, "chão ainda molhado")
	GameState.weather.wetness = 0.0
	var jump := 0.0
	var t := 0.0
	while nb.neighbor_state != NeighborRoutine.SWEEPING and t < 40.0:
		jump = maxf(jump, _advance(1.0 / 30.0))
		t += 1.0 / 30.0
		if nb.neighbor_state == NeighborRoutine.COMING_OUT:
			assert_true(nb._sweeper.visible)
			assert_false(nb._varal_rain.visible, "o varal volta ao vento")
			assert_true(nb._varal.visible)
	assert_eq(nb.neighbor_state, NeighborRoutine.SWEEPING)
	assert_eq(nb.routine.pos, NeighborRoutine.SWEEP_FEET)
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_SWEEPER)
	assert_false((nb._sweeper_body.get_child(0) as CollisionShape2D).disabled, "pés sólidos de novo")
	assert_lt(jump, NeighborRoutine.SPEED / 30.0 + 0.01)

func test_nao_sai_andando_se_a_crianca_esta_conversando_com_ela():
	nb.neighbor_talking = true
	_rain(true)
	_advance(2.0)
	assert_eq(nb.neighbor_state, NeighborRoutine.SWEEPING, "espera acabar a conversa")
	nb.neighbor_talking = false
	_advance(0.2)
	assert_eq(nb.neighbor_state, NeighborRoutine.TO_LINE)

func test_a_rotina_para_com_o_relogio_parado():
	_rain(true)
	GameClock.hold(&"teste")
	_advance(3.0)
	assert_eq(nb.neighbor_state, NeighborRoutine.SWEEPING)
	GameClock.release_hold(&"teste")

func test_vizinha_responde_enquanto_recolhe():
	_rain(true)
	_advance(3.0)
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	nb._neighbor_talk()
	assert_string_contains(heard[0][0].text, "recolher a roupa")

# --- tênis no fio ---

func test_tenis_no_fio_sem_colisao_e_balanca_mais_com_chuva():
	var s := nb._sneakers
	assert_eq(s.position, NeighborhoodController.SNEAKERS_AT)
	assert_eq(s.hframes, 8)
	assert_eq(NeighborhoodController.TEX_SNEAKERS.get_size(), Vector2(256, 32))
	assert_eq(s.get_children().filter(func(c): return c is CollisionObject2D or c is Interactable).size(), 0, "sem colisão nem interação")
	assert_almost_eq(nb._sneakers_fps(), NeighborhoodController.SNEAKERS_FPS_BREEZE, 0.01)
	_rain(true)
	assert_almost_eq(nb._sneakers_fps(), NeighborhoodController.SNEAKERS_FPS_WIND, 0.01)
	GameState.weather.intensity = 0.5
	assert_between(nb._sneakers_fps(), 4.1, 9.9)
	# cabe entre a casa (x 224) e a Venda Sol e fica sobre o fio do meio
	assert_gt(s.position.x, 224.0)
	assert_lt(s.position.x + 32.0, 640.0)

func test_rotina_pura_chega_no_varal_e_no_portao_no_tempo_do_prototipo():
	var r := NeighborRoutine.new()
	var t := 0.0
	var reached_line := 0.0
	while r.state != NeighborRoutine.INSIDE and t < 60.0:
		r.tick(1.0 / 30.0, true, false)
		t += 1.0 / 30.0
		if r.state == NeighborRoutine.GATHERING and reached_line == 0.0:
			reached_line = t
	assert_between(reached_line, 1.5, 3.0, "uns dois segundos até a primeira peça")
	assert_between(t, 8.0, 14.0, "o percurso todo")
