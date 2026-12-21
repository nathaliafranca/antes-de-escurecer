extends GutTest
## Venda Sol com pedidos que mudam por dia: itens e quantidades, sacola com unidades, a vó pede de novo.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_pedidos.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _fill(cart: ShoppingCart, order: ShoppingOrder) -> void:
	for it in order.items:
		for n in int(it["qty"]):
			assert_eq(cart.add(it["id"]), "")

func test_todos_os_pedidos_cabem_nos_cinco_reais_e_a_bala_tambem():
	for i in ShoppingOrder.POOL.size():
		var o := ShoppingOrder.from_pool(i)
		assert_lte(o.cost(), ShoppingOrder.BUDGET - ShoppingCart.BALA_PRICE, "pedido %d custa %d" % [i, o.cost()])
		for it in o.items:
			assert_true(ShoppingCart.PRODUCTS.has(it["id"]))
			assert_gt(int(it["qty"]), 0)

func test_dia_um_e_a_lista_de_sempre_e_os_outros_dias_rodam():
	assert_true(ShoppingOrder.for_day(1).is_default())
	assert_eq(ShoppingOrder.for_day(1).ids(), [&"acucar", &"cafe", &"margarina"])
	var seen := {}
	for day in range(2, 2 + ShoppingOrder.POOL.size() - 1):
		var o := ShoppingOrder.for_day(day)
		assert_false(o.is_default(), "dia %d muda" % day)
		seen[JSON.stringify(o.to_dict())] = true
		assert_eq(JSON.stringify(ShoppingOrder.for_day(day).to_dict()), JSON.stringify(o.to_dict()), "o mesmo dia dá o mesmo pedido")
	assert_eq(seen.size(), ShoppingOrder.POOL.size() - 1, "quatro pedidos diferentes")
	assert_eq(JSON.stringify(ShoppingOrder.for_day(2).to_dict()), JSON.stringify(ShoppingOrder.for_day(6).to_dict()), "depois volta a rodar")
	var quantities := false
	for i in ShoppingOrder.POOL.size():
		for it in ShoppingOrder.from_pool(i).items:
			if int(it["qty"]) > 1:
				quantities = true
	assert_true(quantities, "há pedidos com mais de uma unidade")

func test_sacola_com_unidades_poe_tira_e_confere_a_quantidade_exata():
	var o := ShoppingOrder.for_day(2)             # 6 pães, 1 café, 1 margarina
	var cart := ShoppingCart.new(o)
	assert_ne(cart.checkout_error(), "")
	_fill(cart, o)
	assert_eq(cart.checkout_error(), "")
	assert_eq(cart.count(&"pao_frances"), 6)
	assert_eq(cart.subtotal(), o.cost())
	assert_eq(cart.change(), 500 - o.cost())
	# unidade a mais
	assert_eq(cart.add(&"pao_frances"), "")
	assert_string_contains(cart.checkout_error(), "demais")
	assert_true(cart.remove(&"pao_frances"))
	assert_eq(cart.checkout_error(), "")
	# produto de fora
	assert_eq(cart.add(&"tubaina"), "Não cabe nos cinco reais!", "470 + 90 passa dos cinco reais")
	cart.counts[&"tubaina"] = 1                  # (forçado: produto fora do pedido)
	assert_string_contains(cart.checkout_error(), "Tire da sacola")
	cart.remove(&"tubaina")
	# falta unidade
	cart.remove(&"pao_frances")
	assert_string_contains(cart.checkout_error(), "5 de 6")
	assert_false(cart.remove(&"acucar"), "não tem açúcar para tirar")

func test_orcamento_vale_para_as_unidades():
	var cart := ShoppingCart.new(ShoppingOrder.for_day(3))
	var refused := ""
	for i in 10:
		var r := cart.add(&"cafe")
		if r != "":
			refused = r
			break
	assert_eq(refused, "Não cabe nos cinco reais!")
	assert_lte(cart.total(), 500)

func test_missao_pede_de_novo_no_dia_seguinte_com_outro_pedido():
	var m := GameState.shopping
	assert_true(m.order.is_default())
	var inv := GameState.inventory
	assert_true(m.ask(inv))
	var cart := ShoppingCart.new(m.order)
	_fill(cart, m.order)
	assert_true(m.pay(cart, inv))
	assert_true(m.deliver(inv))
	assert_eq(m.state, ShoppingMission.DELIVERED)
	GameState.start_new_day()
	assert_eq(m.state, ShoppingMission.NOT_STARTED, "a vó pede de novo")
	assert_false(m.order.is_default())
	assert_eq(JSON.stringify(m.order.to_dict()), JSON.stringify(ShoppingOrder.for_day(2).to_dict()))
	assert_true(m.ask(inv))
	assert_eq(inv.count(Money.NOTE_ITEM), 1)

func test_missao_em_andamento_guarda_o_pedido_ao_virar_o_dia():
	var m := GameState.shopping
	m.ask(GameState.inventory)
	var before := JSON.stringify(m.order.to_dict())
	GameState.start_new_day()
	assert_eq(m.state, ShoppingMission.ASKED)
	assert_eq(JSON.stringify(m.order.to_dict()), before, "ainda é a lista de ontem")

func test_pagar_um_pedido_com_unidades_da_o_troco_certo():
	GameState.start_new_day()                      # dia 2: 6 pães, café e margarina
	var m := GameState.shopping
	var inv := GameState.inventory
	assert_true(m.ask(inv))
	var cart := ShoppingCart.new(m.order)
	_fill(cart, m.order)
	assert_true(m.pay(cart, inv))
	assert_eq(m.change_cents, 500 - m.order.cost())
	assert_eq(Money.change_value(inv), 500 - m.order.cost(), "o troco em moedas bate")
	assert_true(m.deliver(inv))

func test_save_guarda_o_pedido_do_dia_e_save_antigo_usa_o_de_sempre():
	GameState.start_new_day()
	GameState.start_new_day()
	var expected := JSON.stringify(GameState.shopping.order.to_dict())
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	GameState.start_new_game()
	GameState.import_progress(data)
	assert_eq(JSON.stringify(GameState.shopping.order.to_dict()), expected)
	data["shopping"].erase("order")
	GameState.import_progress(data)
	assert_true(GameState.shopping.order.is_default(), "save antigo")

func test_folha_da_lista_mostra_o_pedido_e_os_vistos():
	var sheet := OrderSheet.new()
	add_child_autofree(sheet)
	var o := ShoppingOrder.for_day(2)
	var cart := ShoppingCart.new(o)
	sheet.show_order(o, cart)
	assert_false(sheet.row_done(0))
	for n in 6:
		cart.add(&"pao_frances")
	sheet.show_order(o, cart)
	assert_true(sheet.row_done(0))
	assert_false(sheet.row_done(1))
	assert_eq(o.lines()[0], "6 × Pão francês")

func test_balcao_poe_varias_unidades_e_tira_uma():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(3)
	GameState.start_new_day()
	var shop := street.get_node("ShopScreen") as ShopScreen
	shop.open()
	assert_eq(shop.order.to_dict(), GameState.shopping.order.to_dict())
	var pao := ShoppingCart.PRODUCTS.keys().find(&"pao_frances")
	shop.cursor = pao
	for i in 3:
		shop.confirm()
	assert_eq(shop.cart.count(&"pao_frances"), 3)
	shop.remove_one()
	assert_eq(shop.cart.count(&"pao_frances"), 2)
	shop.cursor = ShopScreen.CELL_CHECKOUT
	shop.confirm()
	assert_eq(shop.stage, &"balcao", "faltam coisas: não vai ao caixa")
	assert_string_contains(shop.message, "Falta")
	shop.close(false)
