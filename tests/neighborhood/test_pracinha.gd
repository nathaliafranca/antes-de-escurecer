extends GutTest
## Pracinha (balanço, escorregador, gira-gira, areia, Bia e Dudu) e guarda-chuva do PR #89.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var play: PlaygroundController
var umbrella: UmbrellaController
var player: Player

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	GameState.rain_start_minute = -1
	GameState.summons_schedule.clear()
	GameState.morning.reset(false)
	GameClock.restore(11 * 60)
	play = street.get_node("PlaygroundController")
	umbrella = street.get_node("UmbrellaController")
	player = street.player
	player.global_position = Vector2(345, 340)
	await wait_physics_frames(3)

func after_each():
	GameState.start_new_game()

func _free_at(feet: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 6)
	query.shape = box
	query.transform = Transform2D(0.0, feet + Vector2(0, -3))
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return street.get_world_2d().direct_space_state.intersect_shape(query, 4).is_empty()

# --- cenário ---

func test_areia_e_brinquedos_nos_lugares_do_contrato():
	var floor_layer := street.get_node("PracinhaChao")
	assert_eq((floor_layer.get_child(0) as Sprite2D).position, PlaygroundController.SAND_AT)
	assert_lt(floor_layer.get_index(), street.get_node("Objects").get_index(), "a areia fica abaixo dos objetos")
	assert_not_null(street.get_node_or_null("escorregador_pracinha"))
	assert_not_null(street.get_node_or_null("gira_gira_pracinha"))
	assert_null(street.get_node_or_null("prop_varal_0"), "o varal de baixo saiu")
	assert_not_null(street.get_node_or_null("WeatherView"))

func test_colisao_so_nos_pes_e_a_areia_e_o_acesso_ficam_livres():
	assert_false(_free_at(Vector2(PlaygroundController.SWING_AT.x + 5, PlaygroundController.SWING_AT.y + 52)), "poste do balanço")
	assert_false(_free_at(Vector2(PlaygroundController.MERRY_AT.x + 26, PlaygroundController.MERRY_AT.y + 30)), "base do gira-gira")
	assert_true(_free_at(Vector2(300, 300)), "areia livre entre os brinquedos")
	for key in PlaygroundController.STAND_FEET:
		assert_true(_free_at(PlaygroundController.STAND_FEET[key]), "onde a criança desce: %s" % key)

# --- balanço ---

func test_balanco_cada_lado_tem_o_seu_relogio_e_pára_ao_sair():
	assert_true(play.begin_ride(&"balanco", &"esq"))
	assert_true(player.in_cutscene)
	assert_eq(player.global_position, PlaygroundController.SEAT_FEET[&"esq"])
	assert_eq(player.z_index, 3, "a criança aparece por cima do balanço")
	var seen_left := {}
	for i in 14:
		await wait_seconds(0.05)
		seen_left[int(play._swing_l.region_rect.position.x / 76)] = true
		assert_eq(int(play._swing_r.region_rect.position.x), 38, "o lado direito fica parado no quadro 0")
	assert_gt(seen_left.size(), 2, "o esquerdo balança")
	play.end_ride(false)
	assert_eq(int(play._swing_l.region_rect.position.x), 0)
	assert_eq(play._swing_l.region_rect.size, Vector2(38, 56))
	assert_false(player.in_cutscene)
	assert_eq(player.z_index, 0)
	assert_eq(player.global_position, PlaygroundController.STAND_FEET[&"esq"])
	# e o direito, sem mexer no esquerdo
	assert_true(play.begin_ride(&"balanco", &"dir"))
	await wait_seconds(0.4)
	assert_eq(int(play._swing_l.region_rect.position.x), 0)
	assert_gt(int(play._swing_r.region_rect.position.x), 38)
	play.end_ride(false)

func test_deslocamento_do_assento_segue_o_indice_dx_e_dy():
	assert_eq(PlaygroundController.SWING_DX, [0, 1, 2, 1, 0, -1, -2, -1])
	play.begin_ride(&"balanco", &"esq")
	play.ride["t"] = 2.0 / PlaygroundController.SWING_FPS + 0.001          # quadro 2: dx 2, dy -4
	play._update_ride(0.0)
	var base := play.CLIPS.offset_for(&"sentar", 3)
	assert_eq(player.visual.position, base + Vector2(2, -4))
	play.end_ride(false)

func test_esc_desce_e_gasta_a_energia_uma_vez_so_depois_de_brincar_de_verdade():
	var energy := GameState.energy.value
	play.begin_ride(&"balanco", &"esq")
	await wait_seconds(0.5)
	assert_eq(GameState.energy.value, energy, "sem consumo contínuo")
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	play._unhandled_input(ev)
	assert_false(play.is_riding())
	assert_eq(GameState.energy.value, energy, "menos de um ciclo completo: não gasta")
	play.begin_ride(&"balanco", &"esq")
	play.ride["t"] = 3.0 * 8.0 / PlaygroundController.SWING_FPS + 0.1      # três balançadas
	play._update_ride(0.0)
	play._unhandled_input(ev)
	assert_almost_eq(GameState.energy.value, energy - MinigameScreen.ENERGY_COST, 0.01)
	assert_true(&"brincadeira_pracinha" in GameState.notebook_events)

# --- escorregador e gira-gira ---

func test_escorregador_sobe_a_escada_e_desce_e_a_criança_volta_em_piso_livre():
	play.begin_ride(&"escorregador", &"")
	play.ride["t"] = 0.5
	play._update_ride(0.0)
	var up := player.global_position
	play.ride["t"] = 1.0
	play._update_ride(0.0)
	assert_lt(player.global_position.y, up.y, "subindo")
	assert_eq(player.facing, Vector2.UP)
	play.ride["t"] = 1.1 + 1.2
	play._update_ride(0.0)
	assert_gt(player.global_position.x, 400.0, "chegou embaixo do escorregador")
	assert_eq(player.visual.current_clip, &"sentar")
	play.ride["t"] = PlaygroundController.SLIDE_LOOP + 0.1
	play._update_ride(0.0)
	assert_eq(int(play.ride["cycles"]), 1)
	play.end_ride(true)
	assert_true(_free_at(player.global_position))
	assert_false(player.in_cutscene)

func test_gira_gira_gira_em_volta_do_centro():
	play.begin_ride(&"gira_gira", &"")
	var xs := {}
	for f in 12:
		play.ride["t"] = (f + 0.5) / PlaygroundController.MERRY_FPS
		play._update_ride(0.0)
		xs[snappedf(player.global_position.x, 0.1)] = true
		assert_eq(play._merry.frame, f)
	assert_gt(xs.size(), 4)
	play.end_ride(false)
	assert_eq(play._merry.frame, 0, "parado sem ninguém")

func test_sem_energia_ou_na_chuva_nao_brinca():
	GameState.energy.value = 1.0
	assert_false(play.begin_ride(&"balanco", &"esq"))
	GameState.energy.value = 80.0
	GameState.weather.start(30.0)
	GameState.weather.intensity = 1.0
	assert_false(play.begin_ride(&"gira_gira", &""))
	assert_false(play.is_riding())

func test_comeca_a_chover_no_meio_e_a_criança_desce():
	play.begin_ride(&"balanco", &"dir")
	GameState.weather.start(30.0)
	GameState.weather.intensity = 1.0
	await wait_physics_frames(3)
	assert_false(play.is_riding())
	assert_false(player.in_cutscene)

func test_mudar_de_dia_solta_a_brincadeira():
	play.begin_ride(&"gira_gira", &"")
	EventBus.day_started.emit(2)
	assert_false(play.is_riding())
	assert_false(player.in_cutscene)

# --- Bia e Dudu ---

func test_bia_e_dudu_na_pracinha_de_dia_e_na_chuva_se_abrigam_sob_o_toldo():
	await wait_physics_frames(3)
	assert_true(play.kids_here())
	for id in [&"bia", &"dudu"]:
		var kid: NpcActor = play._kids[id]
		assert_true(kid.visible)
		assert_eq(kid.position, PlaygroundController.KID_FEET[id])
	assert_true(GameState.friends_nearby)
	GameState.weather.start(30.0)
	GameState.weather.intensity = 1.0
	await wait_physics_frames(3)
	for id in [&"bia", &"dudu"]:
		assert_eq((play._kids[id] as NpcActor).position, PlaygroundController.KID_SHELTER[id], "recolhidos na chuva")

func test_a_turma_so_aparece_de_dia():
	assert_false(PlaygroundController.kids_wanted(8 * 60, false))
	assert_true(PlaygroundController.kids_wanted(12 * 60, false))
	assert_false(PlaygroundController.kids_wanted(18 * 60, false))

func test_conversa_com_a_turma_usa_os_convites_de_sempre():
	var got := []
	var cb := func(id): got.append(id)
	EventBus.interaction_performed.connect(cb)
	EventBus.interaction_performed.emit(&"pracinha_bia")
	EventBus.interaction_performed.disconnect(cb)
	assert_true(&"amigos" in got)

# --- guarda-chuva ---

func _rain() -> void:
	GameState.weather.start(60.0)
	GameState.weather.intensity = 1.0

func test_guarda_chuva_so_na_rua_e_com_chuva():
	assert_false(umbrella.wanted(), "sem chuva")
	_rain()
	assert_true(umbrella.wanted())
	GameState.area = &"casa"
	assert_false(umbrella.wanted(), "dentro de casa não")
	GameState.area = AreaManager.STREET
	assert_true(umbrella.wanted())

func test_guarda_chuva_some_em_gestos_cenas_e_com_item_na_mao():
	_rain()
	player.begin_cutscene()
	assert_false(umbrella.wanted(), "em cena")
	player.end_cutscene()
	GameState.inventory.add(&"picole")
	GameState.select_slot(0)
	assert_false(umbrella.wanted(), "item escolhido na mão")
	GameState.select_slot(0)
	assert_eq(GameState.held_item, &"")
	GameState.inventory.add(ChoreQuest.BAG)
	await wait_physics_frames(2)
	assert_false(umbrella.wanted(), "carregando o saco de lixo")

func test_guarda_chuva_anima_a_5_fps_e_alinha_com_a_origem_da_criança():
	_rain()
	await wait_physics_frames(4)
	var u := player.get_node("GuardaChuva") as Sprite2D
	assert_true(u.visible)
	assert_eq(u.hframes, 4)
	assert_eq(u.texture.get_size(), Vector2(160, 40))
	assert_eq(u.position, Vector2(-20, -40), "8 px à esquerda e acima do canto da criança (24×32 sobre os pés)")
	var seen := {}
	for i in 14:
		seen[u.frame] = true
		await wait_seconds(0.07)
	assert_eq(seen.size(), 4, "quatro quadros")

func test_mao_do_cabo_so_de_frente_e_com_a_pele_da_criança():
	_rain()
	player.facing = Vector2.DOWN
	await wait_physics_frames(3)
	var hand := player.get_node("MaoNoCabo") as Sprite2D
	assert_true(hand.visible)
	player.facing = Vector2.LEFT
	await wait_physics_frames(3)
	assert_false(hand.visible, "poses de lado e de costas aguardam arte")
	var before := hand.texture.get_image().get_data()
	var original := UmbrellaController.TEX_HAND.get_image().get_data()
	var look := PlayerLook.starter()
	look.skin = 0 if GameState.look.skin != 0 else 3
	GameState.set_look(look)
	await wait_physics_frames(2)
	assert_ne(hand.texture.get_image().get_data(), before, "troca a pele junto com a criança")
	assert_eq(UmbrellaController.TEX_HAND.get_image().get_data(), original, "a imagem do recurso não é alterada")

func test_guarda_chuva_some_quando_a_chuva_para():
	_rain()
	await wait_physics_frames(3)
	assert_true(umbrella.shown)
	GameState.weather.reset()
	await wait_physics_frames(3)
	assert_false(umbrella.shown)
