extends GutTest
## Testa os autoloads GameClock + GameState juntos (relógio, paciência e fim de dia).

func before_each():
	GameState.start_new_game()

func test_novo_jogo_comeca_as_8h_com_paciencia_cheia():
	assert_eq(GameClock.model.whole_minutes(), 8 * 60)
	assert_eq(GameState.patience.value, GameState.patience.max_value)
	assert_false(GameClock.day_over)

func test_tick_avanca_o_relogio_e_emite_time_changed():
	watch_signals(EventBus)
	GameClock.tick(10.0)
	assert_signal_emitted(EventBus, "time_changed")
	assert_gt(GameClock.model.whole_minutes(), 8 * 60)

func test_paciencia_desgasta_com_o_tempo():
	GameClock.tick(100.0)
	assert_lt(GameState.patience.value, 100.0)

func test_relogio_pausa_durante_dialogo():
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	var antes := GameClock.model.minutes
	GameClock.tick(50.0)
	assert_eq(GameClock.model.minutes, antes)
	EventBus.dialog_finished.emit()
	GameClock.tick(50.0)
	assert_gt(GameClock.model.minutes, antes)

func test_escurecer_encerra_o_dia():
	watch_signals(EventBus)
	GameClock.tick(1000.0)
	assert_true(GameClock.day_over)
	assert_signal_emitted_with_parameters(EventBus, "day_ended", [&"sunset"])

func test_paciencia_zero_encerra_o_dia():
	watch_signals(EventBus)
	GameState.patience.change(-1000.0, &"teste")
	assert_true(GameClock.day_over)
	assert_signal_emitted_with_parameters(EventBus, "day_ended", [&"patience"])

func test_relogio_para_depois_do_fim_do_dia():
	GameClock.end_day(&"sunset")
	var antes := GameClock.model.minutes
	GameClock.tick(100.0)
	assert_eq(GameClock.model.minutes, antes)

func test_novo_jogo_limpa_inventario():
	GameState.inventory.add(&"prego")
	GameState.start_new_game()
	assert_eq(GameState.inventory.count(&"prego"), 0)

func test_velocidade_reduzida_deixa_o_tempo_mais_lento():
	GameClock.speed_scale = 0.5
	GameClock.tick(100.0)
	var lento := GameClock.model.minutes
	GameClock.speed_scale = 1.0
	GameState.start_new_game()
	GameClock.tick(100.0)
	assert_lt(lento, GameClock.model.minutes)

func test_novo_dia_mantem_inventario_e_chinelo_mas_reinicia_relogio_e_paciencia():
	GameState.inventory.add(&"prego")
	GameState.chinelo.on_walked(1000.0)
	GameClock.tick(100.0)
	GameState.start_new_day()
	assert_eq(GameState.day, 2)
	assert_eq(GameState.inventory.count(&"prego"), 1)
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	assert_eq(GameClock.model.whole_minutes(), 8 * 60)
	assert_eq(GameState.patience.value, GameState.patience.max_value)
	assert_false(GameClock.day_over)

func test_novo_jogo_volta_ao_dia_1():
	GameState.start_new_day()
	GameState.start_new_game()
	assert_eq(GameState.day, 1)

func test_novo_dia_emite_day_started():
	watch_signals(EventBus)
	GameState.start_new_day()
	assert_signal_emitted_with_parameters(EventBus, "day_started", [2])

func test_mae_chama_antes_de_escurecer_uma_vez_so():
	watch_signals(EventBus)
	GameClock.tick(410.0)  # 18:44: passou das 18:30 e ainda é antes das 19:00
	assert_signal_emit_count(EventBus, "mother_called", 1)
	assert_signal_emitted_with_parameters(EventBus, "mother_called", [&"time"])
	GameClock.tick(10.0)
	assert_signal_emit_count(EventBus, "mother_called", 1)

func test_mae_chama_quando_a_paciencia_fica_baixa():
	watch_signals(EventBus)
	GameState.patience.change(-80.0, &"teste")
	assert_signal_emitted_with_parameters(EventBus, "mother_called", [&"patience"])
	GameState.patience.change(-5.0, &"teste")
	assert_signal_emit_count(EventBus, "mother_called", 1)

func test_aviso_da_mae_reinicia_no_dia_seguinte():
	GameClock.tick(410.0)
	GameState.start_new_day()
	watch_signals(EventBus)
	GameClock.tick(410.0)
	assert_signal_emit_count(EventBus, "mother_called", 1)

func test_chamado_da_mae_dispara_no_horario_sorteado():
	GameState.summons_schedule = [600] as Array[int]   # 10:00
	watch_signals(EventBus)
	GameClock.tick(100.0)                              # ainda ~10:37? (>= 10:00)
	assert_true(GameState.summons.active)
	assert_signal_emit_count(EventBus, "summons_started", 1)
	assert_true(GameState.summons_schedule.is_empty())

func test_chamado_ignorado_tira_paciencia_e_avisa():
	GameState.start_summons()
	watch_signals(EventBus)
	var antes := GameState.patience.value
	GameState.tick_summons(1000.0)
	assert_almost_eq(GameState.patience.value, antes - 15.0, 0.001)
	assert_signal_emitted_with_parameters(EventBus, "summons_ended", [false])

func test_chamado_nao_conta_durante_dialogo_nem_depois_do_fim_do_dia():
	GameState.start_summons()
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	var restante := GameState.summons.remaining
	GameState.tick_summons(10.0)
	assert_eq(GameState.summons.remaining, restante)
	EventBus.dialog_finished.emit()
	GameClock.end_day(&"sunset")
	GameState.tick_summons(10.0)
	assert_eq(GameState.summons.remaining, restante)

func test_novo_dia_cancela_chamado_e_sorteia_de_novo():
	GameState.start_summons()
	GameState.chore.ask(GameState.inventory)
	GameState.start_new_day()
	assert_false(GameState.summons.active)
	assert_eq(GameState.chore.state, ChoreQuest.NOT_ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 0, "saco do dia anterior some")
	assert_eq(GameState.summons_schedule.size(), 2)
