extends GutTest
## Compras da Vó no jogo: vó, balcão do Seu Zé, entrega e os dois finais.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var shop: ShopScreen
var manager: AreaManager

func before_each():
	GameState.start_new_game()
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	shop = street.get_node("ShopScreen")
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	GameState.summons_schedule.clear()
	street.get_node("MotherController").roll_provider = func() -> float: return 0.99
	street.get_node("DayEndScreen").input_delay_ms = 0
	street.get_node("RewardScreen").input_delay_ms = 0
	await wait_physics_frames(2)

func after_each():
	GameState.start_new_game()

func _press(action: String) -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_until(cond: Callable, max_frames: int = 200) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _box() -> DialogBox:
	return street.get_node("DialogBox")

func _close_dialog() -> void:
	var n := 0
	while _box().visible and n < 10:
		await _press("interact")
		n += 1

func _room(area: StringName) -> void:
	if manager.current != &"rua":
		manager.return_to_street()
		await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	manager.go_to(area)
	await _wait_until(func(): return manager.current == area and not manager.busy)
	await wait_physics_frames(3)
	await _close_dialog()        # a fala da mãe ao entrar em casa

func _talk(key: String) -> void:
	var obj := manager.interior.get_node("Objects/%s" % key) as Node2D
	player.position = obj.position + Vector2(0, 4)
	await wait_physics_frames(4)
	await _press("interact")

func _start_mission() -> void:
	await _room(&"casa")
	await _talk("casa_avo")
	await _close_dialog()

func _shop_all(with_bala: bool) -> void:
	await _room(&"mercearia")
	await _talk("mercearia_mercearia")
	await _close_dialog()
	await _wait_until(func(): return shop.is_open())
	for id in ShoppingCart.LIST:
		shop.cart.toggle(id)
	shop.confirm_for_test_checkout()
	if with_bala:
		shop.cart.toggle_bala()
	shop.close(true)
	await wait_physics_frames(4)
	await _close_dialog()

func test_vo_entrega_lista_e_nota_uma_vez_so():
	await _start_mission()
	assert_eq(GameState.shopping.state, ShoppingMission.ASKED)
	assert_eq(GameState.inventory.count(&"lista_vo"), 1)
	assert_eq(GameState.inventory.count(&"nota_cinco"), 1)
	await _talk("casa_avo")
	await _close_dialog()
	assert_eq(GameState.inventory.count(&"nota_cinco"), 1)
	assert_eq(GameState.inventory.count(&"lista_vo"), 1)

func test_objetivo_aparece_no_hud():
	await _start_mission()
	assert_string_contains(street.get_node("HUD/QuestLabel").text, "Compras da Vó")

func test_lista_pode_ser_lida_com_a_tecla_l():
	await _start_mission()
	await _press("ver_lista")
	assert_true(street.get_node("ShoppingListView").is_open())
	await wait_physics_frames(15)
	await _press("ver_lista")
	assert_false(street.get_node("ShoppingListView").is_open())

func test_seu_ze_abre_o_balcao_com_o_nome_certo():
	await _start_mission()
	await _room(&"mercearia")
	await _talk("mercearia_mercearia")
	assert_eq(_box().name_label.text, "Seu Zé")
	await _close_dialog()
	await _wait_until(func(): return shop.is_open())
	assert_true(shop.is_open())
	shop.close(false)

func test_sem_a_missao_o_seu_ze_nao_abre_o_balcao():
	await _room(&"mercearia")
	await _talk("mercearia_mercearia")
	await _close_dialog()
	await wait_physics_frames(5)
	assert_false(shop.is_open())

func test_final_sem_bala():
	await _start_mission()
	await _shop_all(false)
	assert_eq(GameState.shopping.state, ShoppingMission.PURCHASED)
	assert_eq(Money.change_value(GameState.inventory), 60)
	assert_eq(GameState.inventory.count(&"sacola_compras"), 1)
	await _room(&"casa")
	await _talk("casa_avo")
	await _close_dialog()
	await _wait_until(func(): return street.get_node("RewardScreen").is_open())
	assert_true(street.get_node("RewardScreen").is_open())
	await _press("interact")
	await _wait_until(func(): return _box().visible)
	assert_string_contains(_box().text_flat, "troco veio certinho")
	await _close_dialog()
	assert_eq(GameState.shopping.state, ShoppingMission.DELIVERED)
	assert_eq(GameState.inventory.count(&"sacola_compras"), 0)
	assert_eq(Money.change_value(GameState.inventory), 0)

func test_final_com_bala():
	await _start_mission()
	await _shop_all(true)
	assert_eq(Money.change_value(GameState.inventory), 50)
	assert_eq(GameState.inventory.count(&"bala"), 1)
	await _room(&"casa")
	await _talk("casa_avo")
	await _close_dialog()
	await _wait_until(func(): return street.get_node("RewardScreen").is_open())
	await _press("interact")
	await _wait_until(func(): return _box().visible)
	assert_string_contains(_box().text_flat, "bala custou dez centavos")
	await _close_dialog()
	assert_eq(GameState.shopping.ending, ShoppingMission.ENDING_BALA)

func test_depois_de_entregue_nao_repete_nada():
	await _start_mission()
	await _shop_all(false)
	await _room(&"casa")
	await _talk("casa_avo")
	await _close_dialog()
	await _wait_until(func(): return street.get_node("RewardScreen").is_open())
	await _press("interact")
	await _close_dialog()
	var inv_before := GameState.inventory.items()
	await _talk("casa_avo")
	await _close_dialog()
	assert_false(street.get_node("RewardScreen").is_open())
	assert_eq(GameState.inventory.items(), inv_before)
	assert_eq(GameState.shopping.state, ShoppingMission.DELIVERED)

func test_balcao_navegacao_e_avisos():
	shop.open()
	assert_eq(shop.stage, &"balcao")
	shop.cursor = 2    # café
	shop.confirm()
	shop.cursor = 5    # ir ao caixa sem a lista toda
	shop.confirm()
	assert_eq(shop.stage, &"balcao")
	assert_string_contains(shop.message, "Falta pôr na sacola")
	shop.cursor = 1    # pão: entra, mas o caixa vai recusar
	shop.confirm()
	assert_true(shop.cart.has(&"pao_frances"))
	shop.close(false)

func test_recibo_tem_bala_rever_e_pagar():
	shop.open()
	for id in ShoppingCart.LIST:
		shop.cart.toggle(id)
	shop.cursor = 5
	shop.confirm()
	assert_eq(shop.stage, &"caixa")
	assert_string_contains(shop._receipt_body.text, "R$ 4,40")
	assert_string_contains(shop._receipt_options.text, "Bala + R$ 0,10")
	shop.cursor = 0
	shop.confirm()
	assert_true(shop.cart.bala)
	assert_string_contains(shop._receipt_options.text, "Tirar bala")
	shop.cursor = 1
	shop.confirm()
	assert_eq(shop.stage, &"balcao")
	shop.close(false)
