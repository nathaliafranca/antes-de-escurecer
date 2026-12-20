extends GutTest

var cfg: BalanceConfig

func before_each():
	cfg = BalanceConfig.new()
	cfg.water_from_minutes = 1050
	cfg.lockout_base_chance = 0.15
	cfg.lockout_patience_factor = 0.5

func test_antes_do_horario_da_agua_nao_ha_risco():
	assert_eq(HomeEntry.lockout_chance(1049, 0.0, cfg), 0.0)

func test_com_paciencia_cheia_a_chance_e_a_base():
	assert_almost_eq(HomeEntry.lockout_chance(1050, 1.0, cfg), 0.15, 0.0001)

func test_paciencia_baixa_aumenta_a_chance():
	assert_almost_eq(HomeEntry.lockout_chance(1100, 0.0, cfg), 0.65, 0.0001)
	assert_gt(HomeEntry.lockout_chance(1100, 0.2, cfg), HomeEntry.lockout_chance(1100, 0.8, cfg))

func test_chance_nunca_passa_de_1():
	cfg.lockout_base_chance = 0.9
	assert_eq(HomeEntry.lockout_chance(1100, 0.0, cfg), 1.0)

func test_sorte_decide():
	assert_true(HomeEntry.locked_out(0.3, 0.29))
	assert_false(HomeEntry.locked_out(0.3, 0.3))
	assert_false(HomeEntry.locked_out(0.0, 0.0))
