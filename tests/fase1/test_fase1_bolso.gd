extends GutTest
## Fase 1 (parte 2): mochila, caderno, doces e energia, moedas no mapa, orelhão sem cartão e sorveteiro.

const STREET := preload("res://src/world/street.tscn")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
var street: Street

func before_each():
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameSettings.persist_progress = false
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _make() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	await wait_physics_frames(4)

# --- doces, picolé e energia ---

func test_picole_recupera_energia_e_registra_a_lembranca_uma_vez():
	var inv := Inventory.new(12)
	var e := EnergyModel.new()
	e.value = 50.0
	inv.add(&"picole", 2)
	var r := Consumables.use(&"picole", inv, e, BALANCE)
	assert_true(r["ok"])
	assert_eq(e.value, 50.0 + BALANCE.energy_popsicle)
	assert_true(r["memory_new"])
	assert_eq(inv.count(&"picole"), 1)
	var again := Consumables.use(&"picole", inv, e, BALANCE)
	assert_false(again["memory_new"], "a lembrança só uma vez")
	assert_eq(GameState.notebook_events.count(&"picole_de_limao"), 1)

func test_chiclete_da_figurinha_e_salgadinho_da_disco():
	var inv := Inventory.new(12)
	var e := EnergyModel.new()
	e.value = 10.0
	inv.add(&"chiclete")
	inv.add(&"salgadinho")
	Consumables.use(&"chiclete", inv, e, BALANCE)
	Consumables.use(&"salgadinho", inv, e, BALANCE)
	assert_eq(inv.count(&"figurinha"), 1)
	assert_eq(inv.count(&"disco"), 1)
	assert_eq(e.value, 10.0 + 2.0 * BALANCE.energy_sweet)

func test_nao_consome_o_que_nao_tem_nem_colecionavel_e_energia_nao_passa_do_maximo():
	var inv := Inventory.new(12)
	var e := EnergyModel.new()
	assert_false(Consumables.use(&"picole", inv, e, BALANCE)["ok"], "sem saldo negativo")
	inv.add(&"gude")
	assert_false(Consumables.use(&"gude", inv, e, BALANCE)["ok"])
	assert_eq(inv.count(&"gude"), 1)
	inv.add(&"pirulito")
	Consumables.use(&"pirulito", inv, e, BALANCE)
	assert_eq(e.value, e.max_value)

func test_agua_do_filtro_recupera_energia_com_espera():
	GameSettings.run_intro = false
	await _make()
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	var n := 0
	while not (manager.current == &"casa" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	await wait_physics_frames(3)
	GameState.energy.value = 50.0
	EventBus.interaction_performed.emit(&"casa:filtro_barro")
	assert_eq(GameState.energy.value, 50.0 + BALANCE.energy_water)
	EventBus.interaction_performed.emit(&"casa:filtro_barro")
	assert_eq(GameState.energy.value, 50.0 + BALANCE.energy_water, "com espera: beber de novo logo não rende")

# --- telas da mochila e do caderno ---

func test_mochila_abre_lista_o_inventario_e_usa_doce():
	await _make()
	var screens: PocketScreens = street.get_node("PocketScreens")
	GameState.inventory.add(&"pirulito")
	GameState.energy.value = 40.0
	screens.open(&"mochila")
	assert_true(screens.is_open())
	assert_true(GameClock.is_stopped())
	screens.cursor = screens.entries().find(&"pirulito")
	screens.use_selected()
	assert_eq(GameState.inventory.count(&"pirulito"), 0)
	assert_eq(GameState.energy.value, 40.0 + BALANCE.energy_sweet)
	screens.close()
	assert_false(GameClock.is_stopped())

func test_mochila_mostra_carteira_separada_do_troco():
	await _make()
	GameState.inventory.add(&"moeda_50")
	GameState.inventory.add(&"troco_10")
	assert_eq(Money.wallet_value(GameState.inventory), 50)
	assert_eq(Money.change_value(GameState.inventory), 10)

func test_caderno_so_mostra_lembrancas_vividas():
	assert_eq(Memories.unlocked(GameState.notebook_events), [] as Array[String])
	GameState.note_event(&"primeiro_trote")
	GameState.note_event(&"plantinha_da_vo")
	var m := Memories.unlocked(GameState.notebook_events)
	assert_eq(m.size(), 2)
	assert_false("O pote do congelador" in m, "nada de spoiler das futuras")

# --- moedas no mapa ---

func test_poucas_moedas_a_de_um_real_e_unica_e_a_mais_valiosa():
	assert_lte(CoinsController.SPOTS.size(), 5, "poucas moedas")
	var rare := 0
	for s in CoinsController.SPOTS:
		if s["item"] == &"moeda_100":
			rare += 1
	assert_eq(rare, 1)
	assert_gt(CoinsController.VALUES[&"moeda_100"], CoinsController.VALUES[&"moeda_50"])

func test_moedas_em_lugares_livres_e_coleta_unica_acumulando_centavos():
	await _make()
	for spot in CoinsController.SPOTS:
		var cell := Vector2i(int(spot["at"].x) / 16, int(spot["at"].y) / 16)
		assert_eq(street.structures.get_cell_source_id(cell), -1, "livre em %s" % spot["at"])
	var ctl: CoinsController = street.get_node("CoinsController")
	assert_eq(ctl.pickups.size(), CoinsController.SPOTS.size())
	EventBus.interaction_performed.emit(&"moeda_hibisco")
	EventBus.interaction_performed.emit(&"moeda_hibisco")
	assert_eq(Money.wallet_value(GameState.inventory), 10, "sem duplicar")
	EventBus.interaction_performed.emit(&"moeda_arbusto")
	assert_eq(Money.wallet_value(GameState.inventory), 60, "acumula")
	EventBus.interaction_performed.emit(&"moeda_canto")
	assert_eq(Money.wallet_value(GameState.inventory), 160)
	assert_true(&"moeda_de_um_real" in GameState.notebook_events)

func test_moeda_coletada_nao_reaparece_depois_de_carregar_o_save():
	SaveStore.path = "user://teste_moedas.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	GameState.collectibles.take(&"moeda_lixeira")
	GameState.save_progress()
	await _make()
	var ctl: CoinsController = street.get_node("CoinsController")
	assert_false(ctl.pickups.has(&"moeda_lixeira"))
	assert_eq(ctl.pickups.size(), CoinsController.SPOTS.size() - 1)
	SaveStore.delete()

# --- orelhão ---

func test_comeca_sem_cartao_e_os_cartoes_ficam_longe_da_saida_de_casa():
	await _make()
	assert_false(GameState.phone.has_any())
	assert_eq(GameState.inventory.count(&"cartao_telefonico"), 0)
	var door := Vector2(136, 152)
	for spot in PhoneController.SPOTS:
		assert_gt(spot.distance_to(door), 140.0, "longe da saída inicial: %s" % spot)
		var cell := Vector2i(int(spot.x) / 16, int(spot.y) / 16)
		assert_eq(street.structures.get_cell_source_id(cell), -1)

func test_sem_cartao_so_a_cobrar_e_depende_do_aceite():
	var cards := PhoneCards.new()
	var booth := PhoneBooth.new(cards)
	for ch in "2315":
		booth.type(ch)
	assert_false(booth.call_number())
	assert_eq(booth.error, "Use 9090 antes")
	booth.number = ""
	for ch in "90902315":
		booth.type(ch)
	assert_true(booth.call_number())
	booth.advance()
	assert_eq(booth.mode, PhoneBooth.MODE_TALK, "a primeira a cobrar é aceita")
	for i in 4:
		booth.advance()
	for ch in "90902315":
		booth.type(ch)
	booth.call_number()
	booth.advance()
	assert_eq(booth.mode, PhoneBooth.MODE_REFUSED, "a segunda é recusada")

# --- sorveteiro ---

func test_picole_custa_o_preco_do_cadastro_e_sem_moedas_mostra_quanto_falta():
	assert_eq(VendorScreen.price(), 50)
	var inv := Inventory.new(12)
	var r := VendorScreen.buy(inv)
	assert_false(r["ok"])
	assert_eq(r["missing"], 50)
	inv.add(&"moeda_10", 3)
	r = VendorScreen.buy(inv)
	assert_eq(r["missing"], 20, "saldo parcial")
	assert_eq(Money.wallet_value(inv), 30, "nada foi debitado")

func test_compra_com_saldo_exato_e_com_excedente_devolve_o_troco_em_moedas():
	var inv := Inventory.new(12)
	inv.add(&"moeda_50")
	assert_true(VendorScreen.buy(inv)["ok"])
	assert_eq(Money.wallet_value(inv), 0)
	assert_eq(inv.count(&"picole"), 1)
	var inv2 := Inventory.new(12)
	inv2.add(&"moeda_100")
	assert_true(VendorScreen.buy(inv2)["ok"])
	assert_eq(Money.wallet_value(inv2), 50, "o que passou do preço volta")

func test_nunca_gasta_a_nota_nem_o_troco_da_vo():
	var inv := Inventory.new(12)
	inv.add(&"nota_cinco")
	inv.add(&"troco_50")
	var r := VendorScreen.buy(inv)
	assert_false(r["ok"])
	assert_eq(inv.count(&"nota_cinco"), 1)
	assert_eq(inv.count(&"troco_50"), 1)
	assert_eq(inv.count(&"picole"), 0)

func test_mochila_cheia_nao_cobra_nada():
	var inv := Inventory.new(3)
	inv.add(&"moeda_100")
	inv.add(&"gude")
	inv.add(&"pedra")
	var r := VendorScreen.buy(inv)          # o troco ocuparia o espaço do picolé
	assert_false(r["ok"])
	assert_eq(inv.count(&"moeda_100"), 1, "desfez: nenhum débito")
	assert_eq(inv.count(&"picole"), 0)
	assert_eq(inv.count(&"moeda_50"), 0)

func test_tela_do_sorveteiro_cancelar_e_confirmar_duas_vezes_nao_cobra_extra():
	await _make()
	var vendor: VendorScreen = street.get_node("VendorScreen")
	GameState.inventory.add(&"moeda_50", 2)
	vendor.open()
	assert_true(GameClock.is_stopped(), "o carrinho para enquanto compra")
	vendor.cursor = 1                       # Sair
	vendor.confirm()
	assert_eq(Money.wallet_value(GameState.inventory), 100, "cancelar não debita")
	assert_false(GameClock.is_stopped(), "o carrinho retoma")
	vendor.open()
	vendor.cursor = 0
	vendor.confirm()
	vendor.confirm()                        # toque duplo
	assert_eq(GameState.inventory.count(&"picole"), 1)
	assert_eq(Money.wallet_value(GameState.inventory), 50, "debitou uma vez só")
	assert_false(vendor.is_open())

func test_o_carrinho_novo_vem_com_sorveteiro_e_so_oferece_conversa_quando_passa():
	await _make()
	var nb: NeighborhoodController = street.get_node("NeighborhoodController")
	assert_eq(NeighborhoodController.TEX_CART.get_size(), Vector2(272, 40))
	assert_false(nb._cart_talk.monitorable)
	nb._next_cart = 0.0
	GameClock.model.minutes = 9.0 * 60.0
	for i in 10:
		await wait_physics_frames(2)
	assert_false(nb.cart_active, "de manhã ninguém toma sorvete")
	GameClock.model.minutes = 13.5 * 60.0
	for i in 10:
		await wait_physics_frames(2)
	assert_true(nb.cart_active)
	assert_true(nb._cart_talk.monitorable)
	EventBus.interaction_performed.emit(&"sorveteiro")
	assert_true(street.get_node("VendorScreen").is_open())
	street.get_node("VendorScreen").close()
