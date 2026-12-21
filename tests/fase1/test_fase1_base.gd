extends GutTest
## Fase 1 (parte 1): menu, cartão de missão, energia, carteira x troco da vó e a sacolinha.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player

func before_each():
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _make() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	street.get_node("AreaManager").fade_seconds = 0.0
	street.get_node("RewardScreen").input_delay_ms = 0
	GameState.summons_schedule.clear()
	await wait_physics_frames(4)

# --- energia ---

func test_energia_gasta_andando_recupera_e_nunca_passa_do_maximo():
	var e := EnergyModel.new()
	e.walk_drain = 1.0
	e.drain_walk(30.0)
	assert_eq(e.value, 70.0)
	assert_eq(e.cells(), 7)
	assert_eq(e.recover(50.0), 30.0, "só recupera até o máximo")
	assert_true(e.is_full())
	e.drain_walk(1000.0)
	assert_true(e.is_empty())
	assert_eq(e.cells(), 0)
	assert_eq(e.speed_multiplier(), e.empty_speed)

func test_energia_zerada_so_deixa_mais_devagar_nunca_trava():
	await _make()
	GameState.energy.value = 0.0
	player.move(Vector2.RIGHT)
	assert_gt(player.velocity.length(), 0.0)
	assert_almost_eq(player.velocity.length(), player.speed * GameState.energy.empty_speed, 0.01)

func test_andar_gasta_energia_pouco_e_novo_dia_enche_de_novo():
	var before := GameState.energy.value
	EventBus.player_walked.emit(100.0)
	assert_almost_eq(GameState.energy.value, before - 100.0 * GameState.BALANCE.energy_walk_drain, 0.01)
	GameState.start_new_day()
	assert_eq(GameState.energy.value, GameState.energy.max_value)

func test_um_dia_andando_sem_parar_nao_cansa_demais():
	var e := EnergyModel.new()
	e.walk_drain = GameState.BALANCE.energy_walk_drain
	e.drain_walk(300.0)
	assert_gt(e.value, 20.0, "um dia andando sem parar não zera a energia")
	assert_lt(e.value, 90.0, "mas a barra se mexe de verdade")

func test_energia_vai_para_o_save():
	GameState.energy.value = 42.0
	var data := GameState.export_progress()
	GameState.energy.value = 100.0
	GameState.import_progress(data)
	assert_eq(GameState.energy.value, 42.0)

func test_hud_tem_a_barra_de_energia_separada_da_paciencia():
	await _make()
	assert_not_null(street.get_node("HUD/EnergyBar"))
	assert_not_null(street.get_node("HUD/PatienceBox/Bar"))
	assert_ne(GameState.energy, GameState.patience)

# --- cartão de missão ---

func test_cartao_mostra_titulo_proximo_passo_e_as_outras_missoes():
	await _make()
	GameState.chore.ask(GameState.inventory)
	GameState.shopping.ask(GameState.inventory)
	var label: Label = street.get_node("HUD/QuestLabel")
	var hud0: Hud = street.get_node("HUD")
	assert_true(street.get_node("HUD/MissionCard").visible)
	assert_string_contains(label.text, "Compras da Vó")           # a mais importante primeiro
	assert_true("Levar o lixo" in hud0.other_titles)
	assert_string_contains(street.get_node("HUD/MoreLabel").text, "+1")
	var hud: Hud = street.get_node("HUD")
	hud.mission_index += 1
	hud._update_quest()
	assert_string_contains(label.text, "Levar o lixo")
	assert_string_contains(label.text, "Jogar na lixeira")

func test_missao_cumprida_sai_do_cartao_e_o_cartao_some_sem_missoes():
	await _make()
	GameState.chore.ask(GameState.inventory)
	var label: Label = street.get_node("HUD/QuestLabel")
	assert_true(label.visible)
	GameState.chore.throw_bag(GameState.inventory)
	GameState.chore.report()
	assert_false(label.visible)
	assert_false(street.get_node("HUD/MissionCard").visible)
	assert_eq(label.text, "")

# --- cartão de missão concluída ---

func test_lixo_concluido_mostra_o_cartao_uma_so_vez():
	await _make()
	var screen: RewardScreen = street.get_node("RewardScreen")
	GameState.chore.ask(GameState.inventory)
	GameState.chore.throw_bag(GameState.inventory)
	var mother: MotherController = street.get_node("MotherController")
	mother._chore_lines()
	await wait_physics_frames(3)
	assert_true(screen.is_open())
	assert_true(screen.current.card)
	assert_string_contains(screen.card_body.text, "Lixo levado")
	screen._close(true)
	mother._chore_lines()           # já reconhecido: nada de novo
	await wait_physics_frames(3)
	assert_false(screen.is_open())

# --- carteira x troco da vó ---

func test_troco_da_vo_e_carteira_nunca_se_misturam():
	var inv := Inventory.new(12)
	inv.add(&"moeda_50", 2)
	inv.add(&"troco_50")
	inv.add(&"troco_10")
	assert_eq(Money.wallet_value(inv), 100)
	assert_eq(Money.change_value(inv), 60)

func test_entrega_nao_remove_as_moedas_da_crianca_nem_depois_de_carregar_o_save():
	var inv := GameState.inventory
	inv.add(&"moeda_50", 3)
	inv.add(&"moeda_10", 2)
	GameState.shopping.ask(inv)
	var cart := ShoppingCart.new()
	for id in ShoppingCart.LIST:
		cart.toggle(id)
	GameState.shopping.pay(cart, inv)
	assert_eq(Money.wallet_value(inv), 170)
	assert_eq(Money.change_value(inv), 60)
	var data := GameState.export_progress()          # recarga com tudo
	GameState.import_progress(data)
	assert_true(GameState.shopping.deliver(inv))
	assert_eq(Money.wallet_value(inv), 170, "as moedas dela continuam")
	assert_eq(Money.change_value(inv), 0)

func test_gastar_da_carteira_exato_com_troco_e_sem_saldo_negativo():
	var inv := Inventory.new(12)
	inv.add(&"moeda_100")
	assert_false(Money.spend_wallet(inv, 150), "sem saldo")
	assert_true(Money.spend_wallet(inv, 50))
	assert_eq(Money.wallet_value(inv), 50, "o que passou volta em moedas")
	assert_false(Money.spend_wallet(inv, 0))
	assert_eq(Money.wallet_value(inv), 50)

# --- sacolinha ---

func test_sacolinha_na_mao_e_na_mochila_do_pagamento_ate_a_entrega():
	await _make()
	var inv := GameState.inventory
	GameState.shopping.ask(inv)
	assert_false(player.carry.is_shown())
	var cart := ShoppingCart.new()
	for id in ShoppingCart.LIST:
		cart.toggle(id)
	GameState.shopping.pay(cart, inv)
	assert_eq(inv.count(&"sacola_compras"), 1)
	assert_true(player.carry.is_shown(), "sacolinha na mão")
	assert_eq(ItemDB.find(&"sacola_compras").icon.resource_path, "res://assets/items/item_sacola_plastica.png")
	GameState.shopping.deliver(inv)
	assert_false(player.carry.is_shown(), "entregue: a mão fica vazia")

# --- menu ---

func test_confirmacao_do_menu_usa_o_rotulo_curto_e_cabe_no_botao():
	GameSettings.title_enabled = true
	GameSettings.persist_progress = false
	await _make()
	var title: TitleScreen = street.get_node("TitleScreen")
	title.has_save = true
	title._go(&"confirm")
	assert_eq(title._items[0]["label"], "Apagar e recomeçar")
	var width := TitleScreen.FONT.get_string_size("Apagar e recomeçar", HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	assert_lt(width, TitleScreen.BUTTON.x, "o texto cabe dentro do botão de 136 px")
	GameSettings.title_enabled = false
