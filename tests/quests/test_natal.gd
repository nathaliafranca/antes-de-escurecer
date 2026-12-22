extends GutTest
## Natal de 2005 (PR #90): árvore (estado, minigame, sala, save), música, bairro, Venda Sol e compras da ceia da mãe.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var xmas: ChristmasController

func before_each():
	GameSettings.run_intro = false
	GameSettings.cutscene_time_scale = 40.0
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _start(room: StringName = &"casa", day: int = 3) -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	await wait_physics_frames(3)
	GameState.rain_start_minute = -1
	GameState.summons_schedule.clear()
	GameState.day = day
	GameState.morning.reset(false)
	GameState.chore.state = ChoreQuest.REWARDED
	xmas = street.get_node("ChristmasController")
	if room != &"rua":
		manager.go_to(room)
		await _wait_until(func(): return manager.current == room and not manager.busy)
	await wait_physics_frames(4)

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _close_dialog() -> void:
	var box := street.get_node("DialogBox")
	var n := 0
	while box.visible and n < 14:
		await _press_interact()
		n += 1

func _make_tree(christmas: ChristmasState) -> void:
	christmas.quest = ChristmasState.IN_ROOM
	christmas.stage = 2
	for spot in [[32, 20, 0], [23, 31, 2], [39, 30, 1]]:
		christmas.ornaments.append(spot)
	christmas.topper = true
	christmas.light = 1

# --- ChristmasState (lógica pura) ---

func test_pedido_caixa_e_sala_seguem_a_ordem():
	var c := ChristmasState.new()
	assert_false(c.take_box(), "não dá para pegar a caixa sem o pedido")
	assert_true(c.ask())
	assert_false(c.ask(), "o pedido é uma vez")
	assert_false(c.leave_box(), "sem a caixa na mão")
	assert_true(c.take_box())
	assert_true(c.leave_box())
	assert_true(c.can_decorate())

func test_montagem_tres_estagios_e_enfeites_so_dentro_dos_galhos():
	var c := ChristmasState.new()
	assert_false(c.place(32, 20, 0), "antes de montar não pendura")
	assert_true(c.advance_stage())
	assert_true(c.advance_stage())
	assert_false(c.advance_stage(), "só três estágios")
	assert_true(c.place(32, 20, 0))
	assert_false(c.place(2, 20, 0), "fora dos galhos")
	assert_false(c.place(32, 5, 0), "acima da copa")
	assert_false(c.place(32, 30, 9), "tipo inválido")
	assert_eq(c.ornaments.size(), 1)

func test_arrastar_remover_e_desfazer():
	var c := ChristmasState.new()
	c.advance_stage()
	c.advance_stage()
	c.place(32, 30, 3)
	c.place(20, 50, 4)
	var idx := c.find_at(33, 31)
	assert_eq(idx, 0)
	c.remember_move()
	assert_true(c.move(idx, 30, 40))
	assert_eq(c.ornaments[0], [30, 40, 3])
	assert_false(c.move(idx, 2, 2), "não arrasta para fora")
	assert_true(c.undo(), "desfaz o arrasto")
	assert_eq(c.ornaments[0], [32, 30, 3])
	assert_true(c.remove_at(1))
	assert_eq(c.ornaments.size(), 1)
	assert_true(c.undo())
	assert_eq(c.ornaments.size(), 2, "desfaz a remoção")

func test_concluir_exige_enfeites_estrela_e_luz_e_so_premia_uma_vez():
	var c := ChristmasState.new()
	c.quest = ChristmasState.IN_ROOM
	c.advance_stage()
	c.advance_stage()
	assert_false(c.can_finish())
	for spot in [[32, 20, 0], [23, 31, 2], [39, 30, 1]]:
		c.place(spot[0], spot[1], spot[2])
	assert_false(c.can_finish(), "falta a estrela e a luz")
	c.toggle_topper()
	assert_false(c.can_finish())
	c.cycle_light()
	assert_true(c.can_finish())
	assert_true(c.finish(3), "a primeira vez dá a recompensa")
	assert_eq(c.done_day, 3)
	assert_false(c.finish(5), "redecorar não repete")
	assert_eq(c.done_day, 3)
	assert_eq(c.quest, ChristmasState.DONE)

func test_save_da_arvore_e_saves_antigos():
	var c := ChristmasState.new()
	_make_tree(c)
	c.garland = true
	var other := ChristmasState.new()
	other.from_dict(JSON.parse_string(JSON.stringify(c.to_dict())))
	assert_eq(other.to_dict(), c.to_dict())
	assert_eq(other.ornaments.size(), 3)
	other.from_dict({})
	assert_eq(other.quest, ChristmasState.NOT_ASKED, "save antigo: sem árvore")
	other.from_dict({"quest": "xyz", "ornaments": [[1, 2, 99], [32, 30, 2]], "stage": 9, "light": 7})
	assert_eq(other.quest, ChristmasState.NOT_ASKED)
	assert_eq(other.ornaments.size(), 1, "tipo inválido é ignorado")
	assert_eq(other.stage, ChristmasState.STAGE_MAX)
	assert_eq(other.light, 2)

# --- progressão ---

func test_progressao_combina_calendario_e_missoes_sem_travar_a_data():
	assert_true(ChristmasProgress.street_decorated(1))
	assert_false(ChristmasProgress.tree_available(1, true), "cedo demais")
	assert_false(ChristmasProgress.tree_available(2, false), "falta a missão do lixo")
	assert_true(ChristmasProgress.tree_available(2, true))
	assert_true(ChristmasProgress.tree_available(20, true), "não há data-limite")
	assert_false(ChristmasProgress.shop_available(3, false))
	assert_true(ChristmasProgress.shop_available(3, true))
	assert_eq(ChristmasProgress.presents_visible(3, false, 0), 0)
	assert_eq(ChristmasProgress.presents_visible(3, true, 3), 1)
	assert_eq(ChristmasProgress.presents_visible(4, true, 3), 2)
	assert_eq(ChristmasProgress.presents_visible(9, true, 3), 3, "no máximo três")

# --- compras da ceia (lógica pura) ---

func test_total_troco_e_orcamento():
	assert_eq(ChristmasShopping.full_cost(), 940)
	assert_eq(ChristmasShopping.BUDGET - ChristmasShopping.full_cost(), 60)
	assert_eq(ChristmasShopping.PRODUCTS.size(), 7)

func _fill(shop: ChristmasShopping) -> void:
	for i in ChristmasShopping.PRODUCTS.size():
		for k in ChristmasShopping.qty(i):
			shop.take(i)

func test_compras_completas_pagam_e_a_entrega_devolve_o_troco_sem_mexer_nas_moedas():
	var shop := ChristmasShopping.new()
	var inv := Inventory.new(12)
	inv.add(&"moeda_100", 2)
	assert_true(shop.ask(inv))
	assert_false(shop.ask(inv), "o pedido é uma vez")
	assert_true(inv.has(ChristmasShopping.LIST_ITEM))
	assert_false(shop.can_pay())
	assert_false(shop.pay(inv), "incompleta não paga")
	_fill(shop)
	assert_true(shop.complete())
	assert_eq(shop.change(), 60)
	assert_true(shop.pay(inv))
	assert_eq(shop.change_cents, 60)
	assert_true(inv.has(ChristmasShopping.BAG_ITEM))
	assert_eq(inv.count(&"moeda_100"), 2, "as moedas da criança não mexem")
	assert_false(inv.has(&"troco_50"), "o troco é da mãe, não vira moeda da vó")
	assert_true(shop.deliver(inv))
	assert_false(shop.deliver(inv), "entrega única")
	assert_false(inv.has(ChristmasShopping.BAG_ITEM))
	assert_false(inv.has(ChristmasShopping.LIST_ITEM))
	assert_eq(inv.count(&"moeda_100"), 2)
	assert_eq(shop.dessert, &"morango")

func test_quantidade_maxima_riscos_e_troca_de_gelatina_sem_custo_duplo():
	var shop := ChristmasShopping.new()
	shop.ask(Inventory.new(12))
	assert_eq(shop.take(0), "ok")
	assert_eq(shop.take(0), "ok")
	assert_eq(shop.take(0), "cheio", "não passa da quantidade pedida")
	assert_true(shop.is_struck(0))
	assert_false(shop.is_struck(1))
	shop.take(2)
	assert_eq(shop.cost(), 2 * 135 + 45)
	shop.swap_gelatin()
	assert_true(shop.grape)
	assert_eq(shop.bag[2], 0, "a gelatina separada volta para a prateleira")
	assert_eq(shop.cost(), 2 * 135, "sem custo duplicado")
	assert_eq(shop.product_name(2), "Gelatina de uva")
	assert_eq(shop.frame_for(2), 7)
	assert_eq(shop.missing().size(), 6)

func test_sabor_da_gelatina_fica_registrado_para_a_sobremesa():
	var shop := ChristmasShopping.new()
	var inv := Inventory.new(12)
	shop.ask(inv)
	shop.swap_gelatin()
	_fill(shop)
	shop.pay(inv)
	shop.deliver(inv)
	assert_eq(shop.dessert, &"uva")

func test_bolso_cheio_nao_paga_nem_perde_nada():
	var shop := ChristmasShopping.new()
	var inv := Inventory.new(12)
	shop.ask(inv)
	_fill(shop)
	for i in 11:
		inv.add(StringName("moeda_%d" % [100, 50, 10][i % 3]), 1) if false else null
	var full := Inventory.new(1)
	full.add(ChristmasShopping.LIST_ITEM)
	assert_false(shop.pay(full), "sem lugar para a sacola")
	assert_eq(shop.state, ChristmasShopping.ASKED)
	assert_true(shop.complete(), "a sacola continua cheia")

func test_save_das_compras_no_meio():
	var shop := ChristmasShopping.new()
	shop.ask(Inventory.new(12))
	shop.take(0)
	shop.swap_gelatin()
	shop.take(2)
	var other := ChristmasShopping.new()
	other.from_dict(JSON.parse_string(JSON.stringify(shop.to_dict())))
	assert_eq(other.state, ChristmasShopping.ASKED)
	assert_eq(other.bag, shop.bag)
	assert_true(other.grape)
	other.from_dict({})
	assert_eq(other.state, ChristmasShopping.NOT_STARTED, "save antigo")

func test_estado_entra_no_save_do_jogo():
	_make_tree(GameState.christmas)
	GameState.christmas_shop.ask(GameState.inventory)
	GameState.christmas_shop.take(0)
	var snap := GameState.export_progress()
	assert_true(snap.has("christmas") and snap.has("christmas_shop"))
	GameState.start_new_game()
	assert_eq(GameState.christmas.quest, ChristmasState.NOT_ASKED)
	GameState.import_progress(snap)
	assert_eq(GameState.christmas.ornaments.size(), 3)
	assert_eq(GameState.christmas_shop.bag[0], 1)

# --- na cena: a mãe, a caixa, a árvore ---

func test_mae_pede_a_arvore_so_depois_do_dia_e_da_primeira_tarefa():
	await _start(&"casa", 1)
	assert_eq(ChristmasController.mother_topic(), &"", "dia 1: ainda não")
	GameState.day = 2
	assert_eq(ChristmasController.mother_topic(), &"pedir_arvore")
	GameState.chore.state = ChoreQuest.ASKED
	assert_eq(ChristmasController.mother_topic(), &"", "antes de resolver o lixo")

func test_fluxo_da_missao_da_arvore_ate_a_lembranca_e_o_adesivo():
	await _start(&"casa", 2)
	EventBus.interaction_performed.emit(&"casa:mae")
	await wait_physics_frames(3)
	assert_eq(GameState.christmas.quest, ChristmasState.ASKED)
	await _close_dialog()
	# a caixa em cima do guarda-roupa
	manager.switch_room(&"quarto", Vector2(236, 123))
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	var box := manager.interior.entities.get_node("caixa_natal_armario") as Sprite2D
	assert_true(box.visible)
	assert_true(xmas.take_box())
	await _close_dialog()
	assert_true(GameState.inventory.has(&"caixa_natal"))
	assert_eq(GameState.christmas.quest, ChristmasState.HAS_BOX)
	assert_false(box.visible)
	# leva até a sala
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	EventBus.interaction_performed.emit(&"casa:arvore")
	await wait_physics_frames(3)
	await _close_dialog()
	await _wait_until(func(): return xmas.screen.is_open())
	assert_true(xmas.screen.is_open())
	assert_false(GameState.inventory.has(&"caixa_natal"))
	assert_eq(GameState.christmas.quest, ChristmasState.IN_ROOM)
	# monta: duas vezes para encaixar os galhos
	xmas.screen.press_at(Vector2(120, 120))
	xmas.screen.press_at(Vector2(120, 120))
	assert_eq(GameState.christmas.stage, 2)
	for spot in [Vector2(123, 80), Vector2(100, 150), Vector2(145, 140)]:
		xmas.screen.select_tool(int(spot.x) % 9)
		xmas.screen.press_at(spot)
	assert_eq(GameState.christmas.ornaments.size(), 3)
	xmas.screen.finish()
	assert_true(xmas.screen.is_open(), "ainda falta a estrela e a luz")
	assert_string_contains(xmas.screen.message, "estrela")
	xmas.screen.toggle_topper()
	xmas.screen.finish()
	assert_string_contains(xmas.screen.message, "pisca")
	xmas.screen.cycle_light()
	xmas.screen.finish()
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	assert_eq(GameState.christmas.quest, ChristmasState.DONE)
	assert_true(GameState.christmas.rewarded)
	await _close_dialog()
	await _wait_until(func(): return street.get_node("RewardScreen").is_open())
	assert_true(street.get_node("RewardScreen").current.card, "card de missão concluída")
	street.get_node("RewardScreen")._close(true)
	await wait_physics_frames(5)
	assert_true(&"natal_arvore" in GameState.notebook_events, "lembrança do caderno")
	assert_true("A árvore de Natal da sala" in Memories.unlocked(GameState.notebook_events))

func test_redecorar_nao_repete_a_recompensa_nem_a_lembranca():
	await _start(&"casa", 4)
	_make_tree(GameState.christmas)
	assert_true(GameState.christmas.finish(3))
	GameState.christmas.rewarded = true
	GameState.note_event(&"natal_arvore")
	xmas.open_decorator()
	assert_true(xmas.screen.is_open())
	xmas.screen.select_tool(4)
	xmas.screen.press_at(Vector2(123, 130))
	xmas.screen.finish()
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	assert_string_contains((street.get_node("DialogBox") as DialogBox).text_flat, "ainda mais linda")
	assert_false(street.get_node("RewardScreen").is_open(), "sem segundo cartão")
	assert_eq(GameState.notebook_events.count(&"natal_arvore"), 1)

func test_a_arvore_da_sala_reflete_o_estado_e_permanece_depois_de_sair_e_entrar():
	await _start(&"casa", 4)
	_make_tree(GameState.christmas)
	GameState.christmas.garland = true
	GameState.christmas.quest = ChristmasState.DONE
	GameState.christmas.rewarded = true
	GameState.christmas.changed.emit()
	await wait_physics_frames(2)
	var tree := xmas.tree_node()
	assert_not_null(tree)
	assert_eq(tree.position, ChristmasController.TREE_FEET)
	var before := tree.get_child_count()
	manager.switch_room(&"quarto", Vector2(236, 123))
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	assert_not_null(xmas.tree_node(), "a árvore continua na sala")
	assert_eq(xmas.tree_node().get_child_count(), before)
	assert_not_null(manager.interior.objects.get_node_or_null("casa_arvore"))

func test_arvore_so_bloqueia_o_pe_e_nao_a_circulacao_da_familia():
	await _start(&"casa", 4)
	_make_tree(GameState.christmas)
	GameState.christmas.changed.emit()
	await wait_physics_frames(2)
	var body: StaticBody2D
	for c in xmas.tree_node().get_children():
		if c is StaticBody2D:
			body = c
	assert_not_null(body)
	var shape := (body.get_child(0) as CollisionShape2D).shape as RectangleShape2D
	assert_lte(shape.size.x, 20.0)
	assert_lte(shape.size.y, 8.0)

func test_presentes_aparecem_aos_poucos():
	await _start(&"casa", 3)
	_make_tree(GameState.christmas)
	GameState.christmas.quest = ChristmasState.DONE
	GameState.christmas.rewarded = true
	GameState.christmas.done_day = 3
	GameState.christmas.changed.emit()
	var gifts := manager.interior.entities.get_node("presentes_natal") as Sprite2D
	assert_true(gifts.visible)
	assert_eq(int(gifts.region_rect.size.x), 18)
	GameState.day = 4
	GameState.christmas.changed.emit()
	assert_eq(int(gifts.region_rect.size.x), 31)
	GameState.day = 9
	GameState.christmas.changed.emit()
	assert_eq(int(gifts.region_rect.size.x), 68)

func test_panetone_na_mesa_fora_das_refeicoes():
	await _start(&"casa", 3)
	var p := manager.interior.entities.get_node("panetone_mesa") as Sprite2D
	assert_true(p.visible)
	GameState.night.start()
	GameState.christmas.changed.emit()
	assert_false(p.visible, "na hora do jantar a mesa fica livre")

# --- música do pisca-pisca ---

func test_musica_so_com_luz_acesa_dentro_de_casa_e_sem_radio():
	await _start(&"casa", 4)
	assert_false(xmas.music_wanted(), "sem árvore")
	_make_tree(GameState.christmas)
	GameState.christmas.light = 0
	assert_false(xmas.music_wanted(), "luz apagada")
	GameState.christmas.light = 1
	GameState.christmas.changed.emit()
	await wait_physics_frames(2)
	assert_true(xmas.music_wanted())
	assert_true(xmas.is_music_playing())
	assert_true((street.get_node("AudioDirector") as AudioDirector).external_duck, "o fundo abaixa")
	GameState.house.radio_on = true
	await wait_physics_frames(3)
	assert_false(xmas.is_music_playing(), "o rádio da casa tem prioridade")
	GameState.house.radio_on = false
	await wait_physics_frames(3)
	assert_true(xmas.is_music_playing())
	manager.switch_room(&"quarto", Vector2(236, 123))
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	assert_false(xmas.is_music_playing(), "ao mudar de ambiente o som para")
	assert_false((street.get_node("AudioDirector") as AudioDirector).external_duck)

func test_musica_e_a_do_codex_e_volume_ambiente():
	assert_eq(ChristmasController.MUSIC.resource_path, "res://assets/audio/natal/pisca_de_dezembro.wav")
	assert_lt(ChristmasController.MUSIC_DB, -10.0)

# --- bairro e Venda Sol ---

func test_quadros_do_pisca_pisca_e_subida_do_noel():
	assert_eq(ChristmasStreetController.light_frame(false, false, 3.0, 0), 0)
	for t in [0.0, 0.3, 0.6, 0.9]:
		var f := ChristmasStreetController.light_frame(true, false, t, 0)
		assert_true(f >= 1 and f <= 4)
		var g := ChristmasStreetController.light_frame(true, true, t, 2)
		assert_true(g >= 5 and g <= 8)
	assert_eq(ChristmasStreetController.noel_y(0), 108.0)
	assert_eq(ChristmasStreetController.noel_y(16), 76.0)
	assert_eq(ChristmasStreetController.noel_y(32), 108.0)

func test_rua_decorada_sem_colisao_e_luzes_so_ao_entardecer():
	await _start(&"rua", 2)
	var ctl := street.get_node("ChristmasStreetController") as ChristmasStreetController
	await wait_physics_frames(3)
	GameClock.restore(10 * 60)
	await wait_physics_frames(3)
	assert_false(ctl.lights_on, "de dia o pisca-pisca fica apagado")
	assert_eq(ctl._house.frame, 0)
	GameClock.restore(18 * 60 + 30)
	await wait_physics_frames(3)
	assert_true(ctl.lights_on)
	assert_gt(ctl._house.frame, 0)
	assert_gt(ctl._shop.frame, 4, "a Venda Sol pisca dourado")
	for n in [ctl._ladder, ctl._noel, ctl._house, ctl._shop, ctl._neighbor, ctl._stars]:
		assert_true(n.visible)
		assert_eq(n.get_child_count(), 0, "só enfeite: sem colisão")

func test_dentro_da_venda_sol_tem_pisca_estrelas_e_gorro_sem_cobrir_o_rosto():
	await _start(&"mercearia", 2)
	var e := manager.interior.entities
	assert_not_null(e.get_node_or_null("pisca_venda_dentro"))
	assert_not_null(e.get_node_or_null("estrelas_venda_dentro"))
	var ze := manager.interior.npcs[&"vendeiro"] as NpcActor
	var hat := ze.get_node("gorro_natalino") as Sprite2D
	assert_eq(hat.position, ChristmasStreetController.HAT_TOP_LEFT)
	assert_lte(hat.position.y, -42.0, "dois pixels acima da origem do sprite de 40 px")
	assert_eq(hat.texture.get_size(), Vector2(24, 40))

# --- compras da ceia na cena ---

func test_mae_pede_as_compras_so_depois_da_arvore_e_entrega_a_lista():
	await _start(&"casa", 3)
	GameState.christmas.quest = ChristmasState.DONE
	GameState.christmas.rewarded = true
	GameState.christmas.done_day = 2
	assert_eq(ChristmasController.mother_topic(), &"pedir_compras")
	EventBus.interaction_performed.emit(&"casa:mae")
	await wait_physics_frames(3)
	assert_eq(GameState.christmas_shop.state, ChristmasShopping.ASKED)
	assert_true(GameState.inventory.has(ChristmasShopping.LIST_ITEM))
	assert_eq(GameState.shopping.state, ShoppingMission.NOT_STARTED, "independente das compras da vó")
	await _close_dialog()

func test_compras_incompletas_voltam_com_o_que_ja_estava_na_sacola():
	await _start(&"mercearia", 3)
	GameState.christmas.quest = ChristmasState.DONE
	GameState.christmas.rewarded = true
	GameState.christmas_shop.ask(GameState.inventory)
	assert_true(ChristmasController.shop_turn())
	var screen := xmas.shop_screen
	screen.open()
	assert_true(screen.is_open())
	screen.activate(0)
	screen.activate(0)
	screen.activate(ChristmasShopScreen.ROW_PAY)
	assert_true(screen.is_open(), "incompleta não paga")
	assert_string_contains(screen.message, "falta")
	screen.close(false)
	assert_eq(GameState.christmas_shop.bag[0], 2, "o progresso fica")
	assert_eq(GameState.christmas_shop.state, ChristmasShopping.ASKED)

func test_compras_completas_pagam_trocam_gelatina_e_a_mae_recebe_o_troco():
	await _start(&"mercearia", 3)
	GameState.christmas.quest = ChristmasState.DONE
	GameState.christmas.rewarded = true
	GameState.christmas_shop.ask(GameState.inventory)
	var coins := GameState.inventory.count(&"moeda_100")
	var screen := xmas.shop_screen
	screen.open()
	screen.activate(ChristmasShopScreen.ROW_SWAP)
	for i in ChristmasShopping.PRODUCTS.size():
		for k in ChristmasShopping.qty(i):
			screen.activate(i)
	assert_true(screen.activate(ChristmasShopScreen.ROW_PAY))
	assert_eq(GameState.christmas_shop.state, ChristmasShopping.PURCHASED)
	assert_true(GameState.inventory.has(ChristmasShopping.BAG_ITEM))
	assert_eq(GameState.christmas_shop.change_cents, 60)
	assert_eq(GameState.inventory.count(&"moeda_100"), coins, "carteira da criança intacta")
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	await _close_dialog()
	EventBus.interaction_performed.emit(&"casa:mae")
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	assert_string_contains((street.get_node("DialogBox") as DialogBox).text_flat, "Trouxe")
	assert_eq(GameState.christmas_shop.state, ChristmasShopping.DELIVERED)
	assert_eq(GameState.christmas_shop.dessert, &"uva")
	assert_false(GameState.inventory.has(ChristmasShopping.BAG_ITEM))
	await _close_dialog()
	await _wait_until(func(): return street.get_node("RewardScreen").is_open())
	assert_true(street.get_node("RewardScreen").current.card)
	street.get_node("RewardScreen")._close(true)
	await wait_physics_frames(5)
	assert_true(&"natal_compras" in GameState.notebook_events)

func test_compras_da_vo_continuam_no_balcao_quando_so_ela_pediu():
	await _start(&"mercearia", 3)
	assert_false(ChristmasController.shop_turn())
	GameState.christmas_shop.state = ChristmasShopping.ASKED
	GameState.shopping.state = ShoppingMission.ASKED
	assert_false(ChristmasController.shop_turn(), "com a lista da vó ativa, ela vem primeiro")

func test_objetivos_do_natal_no_hud():
	GameState.christmas.quest = ChristmasState.ASKED
	var txt := ObjectiveList.as_text(ObjectiveList.active(GameState.chinelo, GameState.chore, GameState.inventory, GameState.shopping, GameState.morning, GameState.garden))
	assert_string_contains(txt, "caixa")
	GameState.christmas.quest = ChristmasState.DONE
	GameState.christmas_shop.state = ChristmasShopping.PURCHASED
	txt = ObjectiveList.as_text(ObjectiveList.active(GameState.chinelo, GameState.chore, GameState.inventory, GameState.shopping, GameState.morning, GameState.garden))
	assert_string_contains(txt, "troco")

func test_chuva_com_decoracao_nao_quebra_a_rua():
	await _start(&"rua", 3)
	GameState.weather.start(30.0)
	GameState.weather.intensity = 1.0
	await wait_physics_frames(10)
	var ctl := street.get_node("ChristmasStreetController") as ChristmasStreetController
	assert_true(ctl._noel.visible)

func test_a_lista_da_mae_aparece_no_visor_com_l():
	await _start(&"casa", 3)
	await _close_dialog()
	GameState.christmas_shop.ask(GameState.inventory)
	var view := street.get_node("ShoppingListView") as ShoppingListView
	assert_true(view.can_open())
	view.open()
	assert_true(view.is_open())
	view.close()

func test_menino_e_menina_completam_a_arvore_e_as_compras():
	for girl in [true, false]:
		GameState.start_new_game()
		var look := PlayerLook.starter()
		look.girl = girl
		GameState.set_look(look)
		await _start(&"casa", 3)
		_make_tree(GameState.christmas)
		GameState.christmas.changed.emit()
		await wait_physics_frames(2)
		assert_not_null(xmas.tree_node(), "árvore na sala (menina: %s)" % girl)
		GameState.christmas_shop.ask(GameState.inventory)
		for i in ChristmasShopping.PRODUCTS.size():
			for k in ChristmasShopping.qty(i):
				GameState.christmas_shop.take(i)
		assert_true(GameState.christmas_shop.pay(GameState.inventory))
		assert_true(GameState.inventory.has(ChristmasShopping.BAG_ITEM))
		street.queue_free()
		await wait_physics_frames(2)
