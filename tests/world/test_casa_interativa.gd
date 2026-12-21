extends GutTest
## A casa interativa (PR #27): TV, rádio, ventilador, geladeira e congelador, pote de feijão,
## telefone, sofá, e que nenhuma tela deixe a criança travada.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var manager: AreaManager
var house: HouseController
var menu: ChoiceMenu
var inspect: InspectView

func before_each():
	GameState.start_new_game()
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	manager = street.get_node("AreaManager")
	house = street.get_node("HouseController")
	menu = street.get_node("ChoiceMenu")
	inspect = street.get_node("InspectView")
	manager.fade_seconds = 0.0
	GameState.summons_schedule.clear()
	street.get_node("MotherController").roll_provider = func() -> float: return 0.99
	await wait_physics_frames(2)
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	await _close_dialog()

func after_each():
	GameState.start_new_game()

func _press(action: String) -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_until(cond: Callable, max_frames: int = 240) -> void:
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

func _use(key: String, id: StringName = &"") -> void:
	var node := manager.interior.objects.get_node("casa_%s" % key) as Interactable
	player.position = node.position
	await wait_physics_frames(4)
	await _press("interact")

# --- estado puro ---

func test_tv_passa_pelos_canais_e_desliga():
	var h := HouseState.new()
	assert_false(h.tv_is_on())
	h.next_channel()
	assert_eq(h.tv_channel_id(), &"canal_2")
	h.next_channel()
	assert_eq(h.tv_channel_id(), &"canal_5")
	h.next_channel()
	assert_false(h.tv_is_on())

func test_descoberta_do_feijao_so_conta_na_primeira_vez():
	var h := HouseState.new()
	assert_true(h.discover_beans())
	assert_false(h.discover_beans())
	h.leave()
	assert_true(h.beans_discovered, "sair da casa não apaga a descoberta")

func test_sair_da_casa_fecha_a_geladeira_e_poe_o_fone_no_gancho():
	var h := HouseState.new()
	h.open_door(HouseState.DOOR_FREEZER)
	h.toggle_phone()
	h.toggle_radio()
	h.leave()
	assert_eq(h.fridge_door, HouseState.DOOR_CLOSED)
	assert_false(h.phone_off_hook)
	assert_true(h.radio_on, "o rádio continua ligado")

# --- objetos ---

func test_tv_liga_e_a_tela_acompanha_o_canal():
	await _use("tv")
	assert_true(menu.is_open())
	menu.choose(0)                       # Ligar a TV
	await wait_physics_frames(3)
	assert_eq(GameState.house.tv_channel, 1)
	assert_true(house._tv.visible)
	assert_eq(house._tv.frame, 1)
	await _close_dialog()

func test_radio_liga_toca_e_desliga():
	await _use("radio_relogio")
	assert_true(GameState.house.radio_on)
	assert_true(house._radio.visible)
	assert_true(house._radio_player.playing)
	await _close_dialog()
	await _press("interact")
	assert_false(GameState.house.radio_on)
	assert_false(house._radio_player.playing)
	await _close_dialog()

func test_ventilador_liga_e_as_helices_giram_depois_desliga():
	await _use("ventilador")
	assert_true(GameState.house.fan_on)
	await _close_dialog()
	await wait_physics_frames(20)
	assert_true(house._fan.frame != 0 or house._clock > 0.0)
	await _press("interact")
	assert_true(menu.is_open(), "ligado: falar no ventilador ou desligar")
	menu.choose(1)
	await wait_physics_frames(2)
	assert_false(GameState.house.fan_on)
	await _close_dialog()

func test_telefone_sai_e_volta_ao_gancho():
	await _use("telefone")
	assert_true(GameState.house.phone_off_hook)
	assert_true(house._phone.visible)
	await _close_dialog()
	await _press("interact")
	assert_false(GameState.house.phone_off_hook)
	await _close_dialog()

func test_filtro_mostra_a_agua_por_um_instante():
	await _use("filtro_barro")
	assert_true(house._filter.visible)
	await _close_dialog()

# --- geladeira, congelador e o pote ---

func _open_freezer_and_pote() -> void:
	await _use("geladeira")
	assert_true(menu.is_open())
	menu.choose(1)                        # Abrir o congelador
	await wait_physics_frames(3)

func test_geladeira_abre_e_fecha_as_portas():
	await _use("geladeira")
	menu.choose(0)                        # Abrir a geladeira
	await wait_physics_frames(3)
	assert_eq(GameState.house.fridge_door, HouseState.DOOR_FRIDGE)
	assert_eq(house._doors.frame, 1)
	await _close_dialog()
	await _press("interact")
	menu.choose(1)                        # Fechar a porta
	await wait_physics_frames(3)
	assert_eq(GameState.house.fridge_door, HouseState.DOOR_CLOSED)
	assert_false(house._doors.visible)
	await _close_dialog()

func test_congelador_primeira_vez_empolga_abre_e_revela_o_feijao():
	await _open_freezer_and_pote()
	assert_eq(GameState.house.fridge_door, HouseState.DOOR_FREEZER)
	assert_string_contains(_box().text_flat, "NOSSA! Tem sorvete!")
	await _close_dialog()
	await _wait_until(func(): return menu.is_open())
	assert_true(menu.is_open(), "abrir ou guardar o pote")
	menu.choose(0)                        # Abrir o pote
	await wait_physics_frames(2)
	assert_true(inspect.is_open())
	assert_eq(inspect.kind, &"pote")
	await _wait_until(func(): return _box().visible)
	assert_true(GameState.house.beans_discovered)
	assert_eq(inspect.pote_frame, 4, "a tampa abriu até o fim")
	assert_string_contains(_box().text_flat, "…")
	await _close_dialog()
	await _wait_until(func(): return menu.is_open())
	menu.choose(0)                        # Guardar o pote
	await wait_physics_frames(3)
	assert_false(inspect.is_open())
	assert_eq(GameState.house.fridge_door, HouseState.DOOR_CLOSED)

func test_depois_de_descobrir_a_reacao_muda():
	GameState.house.beans_discovered = true
	await _open_freezer_and_pote()
	assert_string_contains(_box().text_flat, "Nem vou me iludir.")
	assert_eq(_box().text_flat.contains("NOSSA"), false)
	await _close_dialog()
	await _wait_until(func(): return menu.is_open())
	menu.choose(1)                        # Guardar
	await wait_physics_frames(3)
	assert_false(menu.is_open())
	assert_false(inspect.is_open())

func test_o_pote_gigante_so_existe_na_inspecao_nunca_na_cozinha():
	for child in manager.interior.entities.get_children():
		if child is Sprite2D and child.texture != null:
			assert_lt(child.texture.get_size().x, 200.0, "nenhum sprite gigante no cenário")
	assert_false(inspect.is_open())

# --- sofá e controle ---

func test_sofa_senta_e_levanta_devolvendo_o_controle():
	await _use("sofa")
	assert_true(house._sitting)
	assert_true(player.in_cutscene)
	await wait_physics_frames(10)
	await _press("interact")
	assert_false(house._sitting)
	assert_false(player.in_cutscene)
	assert_eq(player.visual.position, Vector2.ZERO)

func test_novo_dia_fecha_tudo_e_devolve_o_controle():
	await _use("sofa")
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(house._sitting)
	assert_false(player.in_cutscene)
	assert_false(menu.is_open())
	assert_false(inspect.is_open())

func test_menu_cancelado_nao_trava_o_jogador():
	await _use("tv")
	assert_true(menu.is_open())
	menu.cancel()
	await wait_physics_frames(3)
	assert_false(menu.is_open())
	assert_false(GameClock.is_stopped(), "o relógio voltou")

func test_sair_da_casa_guarda_o_estado_e_fecha_as_portas():
	GameState.house.open_door(HouseState.DOOR_FREEZER)
	GameState.house.next_channel()
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	await wait_physics_frames(3)
	assert_eq(GameState.house.fridge_door, HouseState.DOOR_CLOSED)
	assert_eq(GameState.house.tv_channel, 1)
	assert_false(house._radio_player.playing)
