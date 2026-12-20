extends GutTest

var cfg: BalanceConfig
var clock: ClockModel

func before_each():
	cfg = BalanceConfig.new()
	cfg.day_start_hour = 8
	cfg.day_end_hour = 19
	cfg.real_seconds_per_day = 420.0
	clock = ClockModel.from_config(cfg)

func test_comeca_as_8h():
	assert_eq(ClockModel.format_minutes(clock.whole_minutes()), "08:00")
	assert_false(clock.is_over())

func test_metade_do_tempo_real_e_metade_do_dia():
	clock.advance(210.0)
	assert_eq(ClockModel.format_minutes(clock.whole_minutes()), "13:30")
	assert_almost_eq(clock.progress(), 0.5, 0.001)

func test_dia_termina_as_19h_e_nao_passa():
	clock.advance(420.0)
	assert_true(clock.is_over())
	clock.advance(100.0)
	assert_eq(ClockModel.format_minutes(clock.whole_minutes()), "19:00")

func test_reset_volta_ao_inicio():
	clock.advance(300.0)
	clock.reset()
	assert_eq(clock.whole_minutes(), 8 * 60)

func test_duracao_do_dia_e_configuravel():
	cfg.real_seconds_per_day = 60.0
	var c := ClockModel.from_config(cfg)
	c.advance(60.0)
	assert_true(c.is_over())

func test_formata_com_zeros():
	assert_eq(ClockModel.format_minutes(9 * 60 + 5), "09:05")
