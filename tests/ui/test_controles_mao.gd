extends GutTest
## Os novos atalhos (M mochila, C caderno, J missões, L lista) e o item na mão (teclas 1 a 9 e 0).

const STREET := preload("res://src/world/street.tscn")
var street: Street
var hand: HandController

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	hand = street.get_node("HandController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)

func after_each():
	GameState.start_new_game()

func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e

func test_atalhos_novos_no_mapa_de_entrada():
	var expect := {"abrir_mochila": KEY_M, "abrir_caderno": KEY_C, "ver_missoes": KEY_J, "ver_lista": KEY_L, "interact": KEY_E}
	for action in expect:
		var found := false
		for ev in InputMap.action_get_events(action):
			if ev is InputEventKey and (ev.physical_keycode == expect[action] or ev.keycode == expect[action]):
				found = true
		assert_true(found, "%s = %s" % [action, OS.get_keycode_string(expect[action])])
	for old in [["abrir_mochila", KEY_B], ["abrir_caderno", KEY_N], ["ver_missoes", KEY_M]]:
		for ev in InputMap.action_get_events(old[0]):
			if ev is InputEventKey:
				assert_ne(ev.physical_keycode, old[1], "%s não usa mais a tecla antiga" % old[0])

func test_nenhum_texto_do_jogo_manda_apertar_as_teclas_antigas():
	for path in ["res://src/neighborhood/mango_controller.gd", "res://src/quests/garden_controller.gd", "res://src/ui/shop/vendor_screen.gd", "res://src/ui/hud/hud.gd"]:
		var code := FileAccess.get_file_as_string(path)
		assert_false(code.contains("mochila (B)") or code.contains("mochila. (B)"), path)
	assert_true(FileAccess.get_file_as_string("res://src/ui/hud/hud.gd").contains('"J +%d"'))

func test_teclas_de_um_a_zero_dao_os_dez_espacos():
	assert_eq(HandController.slot_for_key(KEY_1), 0)
	assert_eq(HandController.slot_for_key(KEY_9), 8)
	assert_eq(HandController.slot_for_key(KEY_0), 9)
	assert_eq(HandController.slot_for_key(KEY_A), -1)
	assert_eq(HandController.SLOTS, 10)

func test_escolher_poe_na_mao_destaca_e_a_mesma_tecla_guarda_sem_consumir():
	GameState.inventory.add(&"manga", 2)
	GameState.inventory.add(&"picole", 1)
	var before := GameState.inventory.count(&"manga")
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"manga")
	await wait_physics_frames(3)
	assert_true(hand.hand_icon().visible, "o objeto aparece na mão")
	assert_eq(hand.hand_icon().texture, ItemDB.find(&"manga").icon)
	var bar := street.get_node("HUD/InventoryBar") as Control
	var slot := bar.get_child(0) as Panel
	var style: StyleBoxFlat = slot.get_theme_stylebox("panel")
	assert_eq(style.border_color, Color("FFDA7B"), "o espaço escolhido fica destacado")
	hand._unhandled_input(_key(KEY_2))
	assert_eq(GameState.held_item, &"picole", "troca para o outro")
	hand._unhandled_input(_key(KEY_2))
	assert_eq(GameState.held_item, &"", "a mesma tecla guarda")
	await wait_physics_frames(2)
	assert_false(hand.hand_icon().visible)
	assert_eq(GameState.inventory.count(&"manga"), before, "não gasta nada")

func test_espaco_vazio_ou_alem_do_inventario_nao_faz_nada():
	hand._unhandled_input(_key(KEY_5))
	assert_eq(GameState.held_item, &"")
	GameState.inventory.add(&"gude")
	hand._unhandled_input(_key(KEY_0))
	assert_eq(GameState.held_item, &"")

func test_sai_da_mao_quando_acaba_e_com_inventario_vazio_nao_quebra():
	GameState.inventory.add(&"pedra", 1)
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"pedra")
	GameState.inventory.remove(&"pedra")
	assert_eq(GameState.held_item, &"", "acabou: sai da mão")
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"")

func test_quantidade_diminui_mas_o_item_continua_na_mao_enquanto_houver():
	GameState.inventory.add(&"chiclete", 2)
	hand._unhandled_input(_key(KEY_1))
	GameState.inventory.remove(&"chiclete")
	assert_eq(GameState.held_item, &"chiclete")
	GameState.inventory.remove(&"chiclete")
	assert_eq(GameState.held_item, &"")

func test_nao_equipa_em_dialogo_tela_ou_cena():
	GameState.inventory.add(&"manga")
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"", "durante o diálogo")
	EventBus.dialog_finished.emit()
	EventBus.modal_opened.emit(&"telefone")
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"", "no orelhão os números discam")
	EventBus.modal_closed.emit(&"telefone")
	street.player.begin_cutscene()
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"", "em cena")
	street.player.end_cutscene()
	hand._unhandled_input(_key(KEY_1))
	assert_eq(GameState.held_item, &"manga")

func test_o_item_some_da_mao_durante_uma_cena_e_volta_depois():
	GameState.inventory.add(&"manga")
	hand._unhandled_input(_key(KEY_1))
	await wait_physics_frames(3)
	street.player.begin_cutscene()
	await wait_physics_frames(3)
	assert_false(hand.hand_icon().visible)
	street.player.end_cutscene()

func test_mochila_com_m_e_caderno_com_c_pelas_acoes():
	var pockets := street.get_node("PocketScreens") as PocketScreens
	var m := InputEventAction.new()
	m.action = "abrir_mochila"
	m.pressed = true
	pockets._unhandled_input(m)
	assert_true(pockets.is_open())
	assert_eq(pockets.mode, &"mochila")
	pockets.close()
	var c := InputEventAction.new()
	c.action = "abrir_caderno"
	c.pressed = true
	pockets._unhandled_input(c)
	assert_eq(pockets.mode, &"caderno")
	pockets.close()
