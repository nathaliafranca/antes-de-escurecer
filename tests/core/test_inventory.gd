extends GutTest

var inv: Inventory

func before_each():
	inv = Inventory.new(2)

func test_adiciona_e_conta():
	assert_true(inv.add(&"prego"))
	assert_true(inv.add(&"prego", 2))
	assert_eq(inv.count(&"prego"), 3)
	assert_true(inv.has(&"prego", 3))
	assert_false(inv.has(&"prego", 4))

func test_remove_e_apaga_quando_zera():
	inv.add(&"prego", 2)
	assert_true(inv.remove(&"prego"))
	assert_eq(inv.count(&"prego"), 1)
	assert_true(inv.remove(&"prego"))
	assert_false(inv.items().has(&"prego"))

func test_nao_remove_mais_do_que_tem():
	inv.add(&"prego")
	assert_false(inv.remove(&"prego", 2))
	assert_eq(inv.count(&"prego"), 1)

func test_limite_de_espacos_so_vale_para_itens_novos():
	assert_true(inv.add(&"a"))
	assert_true(inv.add(&"b"))
	assert_false(inv.add(&"c"), "cheio")
	assert_true(inv.add(&"a"), "empilhar no que já existe continua valendo")
	assert_eq(inv.count(&"c"), 0)

func test_quantidade_invalida_e_recusada():
	assert_false(inv.add(&"prego", 0))
	assert_false(inv.add(&"prego", -1))

func test_emite_changed():
	watch_signals(inv)
	inv.add(&"prego")
	inv.remove(&"prego")
	assert_signal_emit_count(inv, "changed", 2)

func test_items_devolve_copia():
	inv.add(&"prego")
	var copy := inv.items()
	copy[&"prego"] = 99
	assert_eq(inv.count(&"prego"), 1)

func test_itens_do_jogo_existem_no_banco():
	assert_not_null(ItemDB.find(&"prego"))
	assert_not_null(ItemDB.find(&"cartao_telefonico"))
	assert_null(ItemDB.find(&"inexistente"))
