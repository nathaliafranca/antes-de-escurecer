extends GutTest

var s: MotherSummons

func before_each():
	s = MotherSummons.new()

func test_comeca_inativo():
	assert_false(s.active)
	assert_false(s.answer())

func test_start_ativa_a_janela():
	watch_signals(s)
	s.start(40.0)
	assert_true(s.active)
	assert_eq(s.remaining, 40.0)
	assert_signal_emitted_with_parameters(s, "started", [40.0])

func test_atender_a_tempo():
	s.start(40.0)
	s.tick(10.0)
	watch_signals(s)
	assert_true(s.answer())
	assert_false(s.active)
	assert_signal_emitted(s, "answered")
	s.tick(100.0)
	assert_signal_not_emitted(s, "expired")

func test_ignorar_expira_uma_vez():
	s.start(5.0)
	watch_signals(s)
	s.tick(3.0)
	assert_signal_not_emitted(s, "expired")
	s.tick(3.0)
	assert_signal_emit_count(s, "expired", 1)
	assert_false(s.active)
	s.tick(10.0)
	assert_signal_emit_count(s, "expired", 1)

func test_tick_sem_chamado_nao_faz_nada():
	watch_signals(s)
	s.tick(100.0)
	assert_signal_not_emitted(s, "expired")

func test_reset_cancela():
	s.start(10.0)
	s.reset()
	assert_false(s.active)
