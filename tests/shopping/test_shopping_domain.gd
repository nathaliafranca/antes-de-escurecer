extends GutTest
## Compras da Vó: sacola, dinheiro em centavos e a missão (regras puras).

var cart: ShoppingCart
var inv: Inventory
var mission: ShoppingMission

func before_each():
	cart = ShoppingCart.new()
	inv = Inventory.new(8)
	mission = ShoppingMission.new()

func _fill_list() -> void:
	for id in ShoppingCart.LIST:
		cart.toggle(id)

func test_dinheiro_formata_centavos():
	assert_eq(Money.format(440), "R$ 4,40")
	assert_eq(Money.format(60), "R$ 0,60")
	assert_eq(Money.format(500), "R$ 5,00")

func test_troco_em_moedas():
	assert_eq(Money.coins_for(60), {&"troco_50": 1, &"troco_10": 1})
	assert_eq(Money.coins_for(50), {&"troco_50": 1})
	assert_eq(Money.coins_for(0), {})

func test_pedido_da_vo_custa_440_e_o_troco_e_60():
	_fill_list()
	assert_eq(cart.total(), 440)
	assert_eq(cart.change(), 60)

func test_bala_custa_10_e_o_troco_cai_para_50():
	_fill_list()
	cart.toggle_bala()
	assert_eq(cart.total(), 450)
	assert_eq(cart.change(), 50)
	cart.toggle_bala()
	assert_eq(cart.change(), 60)

func test_aviso_quando_nao_cabe():
	cart.toggle(&"cafe")
	cart.toggle(&"acucar")
	cart.toggle(&"margarina")
	var before := cart.selected.duplicate()
	assert_eq(cart.toggle(&"tubaina"), "Não cabe nos cinco reais!")
	assert_eq(cart.selected, before)

func test_caixa_exige_a_lista_e_recusa_o_que_nao_e_pedido():
	assert_eq(cart.checkout_error(), "Falta pôr na sacola: açúcar.")
	cart.toggle(&"acucar")
	cart.toggle(&"cafe")
	assert_eq(cart.checkout_error(), "Falta pôr na sacola: margarina.")
	cart.toggle(&"margarina")
	assert_eq(cart.checkout_error(), "")
	cart.toggle(&"pao_frances")
	assert_eq(cart.checkout_error(), "Tire da sacola: pão francês.")
	cart.toggle(&"pao_frances")
	assert_eq(cart.checkout_error(), "")

func test_tirar_produto_da_sacola():
	cart.toggle(&"acucar")
	cart.toggle(&"acucar")
	assert_eq(cart.selected.size(), 0)

# --- missão ---

func test_vo_entrega_lista_e_nota_uma_unica_vez():
	assert_true(mission.ask(inv))
	assert_eq(inv.count(&"lista_vo"), 1)
	assert_eq(inv.count(&"nota_cinco"), 1)
	assert_false(mission.ask(inv))
	assert_eq(inv.count(&"nota_cinco"), 1)

func test_nao_pede_com_bolso_cheio_e_nada_muda():
	var small := Inventory.new(1)
	small.add(&"x")
	assert_false(mission.ask(small))
	assert_eq(mission.state, ShoppingMission.NOT_STARTED)
	assert_eq(small.count(&"nota_cinco"), 0)

func test_pagar_sem_bala():
	mission.ask(inv)
	_fill_list()
	assert_true(mission.pay(cart, inv))
	assert_eq(inv.count(&"nota_cinco"), 0)
	assert_eq(inv.count(&"sacola_compras"), 1)
	assert_eq(Money.change_value(inv), 60)
	assert_eq(inv.count(&"bala"), 0)
	assert_eq(mission.ending, ShoppingMission.ENDING_PLAIN)

func test_pagar_com_bala():
	mission.ask(inv)
	_fill_list()
	cart.toggle_bala()
	assert_true(mission.pay(cart, inv))
	assert_eq(Money.change_value(inv), 50)
	assert_eq(inv.count(&"bala"), 1)
	assert_eq(mission.ending, ShoppingMission.ENDING_BALA)

func test_nao_paga_duas_vezes_nem_duplica_produtos_ou_troco():
	mission.ask(inv)
	_fill_list()
	mission.pay(cart, inv)
	assert_false(mission.pay(cart, inv))
	assert_eq(inv.count(&"sacola_compras"), 1)
	assert_eq(Money.change_value(inv), 60)

func test_nao_paga_com_sacola_errada():
	mission.ask(inv)
	cart.toggle(&"acucar")
	assert_false(mission.pay(cart, inv))
	assert_eq(inv.count(&"nota_cinco"), 1)
	assert_eq(mission.state, ShoppingMission.ASKED)

func test_entrega_leva_tudo_e_so_acontece_uma_vez():
	mission.ask(inv)
	_fill_list()
	mission.pay(cart, inv)
	assert_true(mission.deliver(inv))
	assert_eq(mission.state, ShoppingMission.DELIVERED)
	assert_eq(inv.count(&"sacola_compras"), 0)
	assert_eq(Money.change_value(inv), 0)
	assert_eq(inv.count(&"lista_vo"), 0)
	assert_false(mission.deliver(inv))

func test_entrega_sem_comprar_nao_vale():
	mission.ask(inv)
	assert_false(mission.deliver(inv))

func test_pagar_com_bolso_cheio_nao_gasta_a_nota():
	var small := Inventory.new(3)
	mission.ask(small)           # lista + nota = 2 espaços
	small.add(&"extra")          # 3 de 3
	_fill_list()
	assert_false(mission.pay(cart, small))   # sacola + 2 moedas não cabem
	assert_eq(small.count(&"nota_cinco"), 1)
	assert_eq(mission.state, ShoppingMission.ASKED)

func test_inventario_can_fit_simula_sem_mexer():
	var i := Inventory.new(2)
	i.add(&"a")
	assert_true(i.can_fit({&"b": 1}, {}))
	assert_false(i.can_fit({&"b": 1, &"c": 1}, {}))
	assert_true(i.can_fit({&"b": 1, &"c": 1}, {&"a": 1}))
	assert_false(i.can_fit({}, {&"z": 1}))
	assert_eq(i.count(&"a"), 1)
