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
