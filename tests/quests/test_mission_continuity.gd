extends GutTest
## Continuidade: cada ação concluída muda na hora inventário, barra, objetivos e prompts.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player

func before_each():
	GameState.start_new_game()
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	GameState.summons_schedule.clear()
	await wait_physics_frames(2)

func after_each():
	GameState.start_new_game()

func _quest_text() -> String:
	var label: Label = street.get_node("HUD/QuestLabel")
	if not label.visible:
		return ""
	return label.text + " " + " ".join(street.get_node("HUD").other_titles)      # a missão em foco e as outras

func _prompt_at(pos: Vector2) -> String:
	player.position = pos
	await wait_physics_frames(3)
	return street.get_node("HUD/Prompt").text

func _slots_with_icon() -> int:
	var n := 0
	for slot in street.get_node("HUD/InventoryBar").get_children():
		if slot.get_child_count() > 0:
			n += 1
	return n

func test_chinelo_pego_o_prego_atualiza_objetivo_barra_e_cadeira():
	GameState.chinelo.state = ChineloQuest.BROKEN
	GameState.chinelo.state_changed.emit(ChineloQuest.BROKEN)   # abre o aviso do chinelo
	EventBus.dialog_finished.emit()
	assert_string_contains(_quest_text(), "Achar um prego")
	assert_eq(await _prompt_at(Vector2(88, 158)), "E: Sentar na cadeira")
	GameState.inventory.add(ChineloQuest.NAIL)
	assert_string_contains(_quest_text(), "Consertar na cadeira")
	assert_eq(_slots_with_icon(), 1)
	assert_eq(street.get_node("HUD/Prompt").text, "E: Sentar e consertar o chinelo")

func test_chinelo_consertado_limpa_o_objetivo():
	GameState.chinelo.state = ChineloQuest.BROKEN
	GameState.inventory.add(ChineloQuest.NAIL)
	GameState.chinelo.repair(GameState.inventory)
	assert_eq(_quest_text(), "")
	assert_eq(_slots_with_icon(), 0)

func test_lixo_do_pedido_a_recompensa_o_objetivo_acompanha():
	GameState.chore.ask(GameState.inventory)
	assert_string_contains(_quest_text(), "Jogar na lixeira")
	assert_eq(_slots_with_icon(), 1)
	GameState.chore.throw_bag(GameState.inventory)
	assert_string_contains(_quest_text(), "Contar pra mãe")
	assert_eq(_slots_with_icon(), 0)
	GameState.chore.report()
	assert_eq(_quest_text(), "")

func test_compras_objetivos_por_etapa():
	GameState.shopping.ask(GameState.inventory)
	assert_string_contains(_quest_text(), "Compras da Vó")
	assert_string_contains(_quest_text(), "Venda Sol")
	var cart := ShoppingCart.new()
	for id in ShoppingCart.LIST:
		cart.toggle(id)
	GameState.shopping.pay(cart, GameState.inventory)
	assert_string_contains(_quest_text(), "pra vó")
	GameState.shopping.deliver(GameState.inventory)
	assert_eq(_quest_text(), "")

func test_missoes_juntas_nao_se_atrapalham():
	GameState.chore.ask(GameState.inventory)
	GameState.shopping.ask(GameState.inventory)
	var text := _quest_text()
	assert_string_contains(text, "Levar o lixo")
	assert_string_contains(text, "Compras da Vó")
	GameState.chore.throw_bag(GameState.inventory)
	assert_string_contains(_quest_text(), "Compras da Vó")
	assert_eq(GameState.inventory.count(&"lista_vo"), 1)

func test_novo_dia_mantem_compras_e_chinelo_mas_zera_o_lixo():
	GameState.shopping.ask(GameState.inventory)
	GameState.chore.ask(GameState.inventory)
	GameState.start_new_day()
	await wait_physics_frames(2)
	assert_eq(GameState.shopping.state, ShoppingMission.ASKED)
	assert_eq(GameState.inventory.count(&"nota_cinco"), 1)
	assert_eq(GameState.chore.state, ChoreQuest.NOT_ASKED)
	assert_eq(GameState.inventory.count(ChoreQuest.BAG), 0)
	assert_string_contains(_quest_text(), "Compras da Vó")
