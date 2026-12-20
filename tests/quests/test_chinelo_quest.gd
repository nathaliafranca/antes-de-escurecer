extends GutTest

var q: ChineloQuest
var inv: Inventory

func before_each():
	q = ChineloQuest.new(10.0, 0.5)
	inv = Inventory.new(6)

func test_nao_conta_andar_antes_do_jogo_comecar():
	q.on_walked(100.0)
	assert_eq(q.state, ChineloQuest.IDLE)

func test_comeca_com_chinelo_bom_e_velocidade_normal():
	q.reset()
	assert_eq(q.state, ChineloQuest.IDLE)
	assert_eq(q.speed_multiplier(), 1.0)

func test_arrebenta_depois_de_andar_o_tempo_configurado():
	q.reset()
	watch_signals(q)
	q.on_walked(6.0)
	assert_eq(q.state, ChineloQuest.IDLE)
	q.on_walked(5.0)
	assert_eq(q.state, ChineloQuest.BROKEN)
	assert_signal_emitted_with_parameters(q, "state_changed", [ChineloQuest.BROKEN])

func test_quebrado_fica_mais_lento():
	q.reset()
	q.on_walked(10.0)
	assert_eq(q.speed_multiplier(), 0.5)

func test_nao_conserta_sem_prego():
	q.reset()
	q.on_walked(10.0)
	assert_false(q.repair(inv))
	assert_eq(q.state, ChineloQuest.BROKEN)

func test_nao_conserta_se_nao_esta_quebrado():
	q.reset()
	inv.add(&"prego")
	assert_false(q.repair(inv))
	assert_eq(inv.count(&"prego"), 1, "prego não é gasto à toa")

func test_conserta_com_prego_gasta_o_prego_e_volta_a_velocidade():
	q.reset()
	q.on_walked(10.0)
	inv.add(&"prego")
	assert_true(q.repair(inv))
	assert_eq(q.state, ChineloQuest.FIXED)
	assert_eq(inv.count(&"prego"), 0)
	assert_eq(q.speed_multiplier(), 1.0)

func test_depois_de_consertado_nao_quebra_de_novo():
	q.reset()
	q.on_walked(10.0)
	inv.add(&"prego")
	q.repair(inv)
	q.on_walked(500.0)
	assert_eq(q.state, ChineloQuest.FIXED)

func test_reset_recomeca_a_missao():
	q.reset()
	q.on_walked(10.0)
	q.reset()
	assert_eq(q.state, ChineloQuest.IDLE)
	q.on_walked(5.0)
	assert_eq(q.state, ChineloQuest.IDLE)
