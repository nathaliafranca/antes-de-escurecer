extends GutTest

var q: ChoreQuest
var inv: Inventory

func before_each():
	q = ChoreQuest.new()
	inv = Inventory.new(3)

func test_comeca_sem_ter_sido_pedida():
	assert_eq(q.state, ChoreQuest.NOT_ASKED)

func test_mae_pede_e_entrega_o_saco():
	assert_true(q.ask(inv))
	assert_eq(q.state, ChoreQuest.ASKED)
	assert_eq(inv.count(ChoreQuest.BAG), 1)

func test_nao_pede_com_inventario_cheio():
	for n in 3:
		inv.add(StringName("x%d" % n))
	assert_false(q.ask(inv))
	assert_eq(q.state, ChoreQuest.NOT_ASKED)

func test_nao_pede_duas_vezes():
	q.ask(inv)
	assert_false(q.ask(inv))
	assert_eq(inv.count(ChoreQuest.BAG), 1)

func test_jogar_na_lixeira_gasta_o_saco():
	q.ask(inv)
	assert_true(q.throw_bag(inv))
	assert_eq(q.state, ChoreQuest.DONE)
	assert_eq(inv.count(ChoreQuest.BAG), 0)

func test_nao_joga_sem_saco_nem_sem_ter_sido_pedida():
	assert_false(q.throw_bag(inv))
	q.ask(inv)
	inv.remove(ChoreQuest.BAG)
	assert_false(q.throw_bag(inv))

func test_contar_pra_mae_so_depois_de_jogar():
	q.ask(inv)
	assert_false(q.report())
	q.throw_bag(inv)
	assert_true(q.report())
	assert_eq(q.state, ChoreQuest.REWARDED)
	assert_false(q.report(), "recompensa uma vez só")

func test_reset_recomeca():
	q.ask(inv)
	q.reset()
	assert_eq(q.state, ChoreQuest.NOT_ASKED)
