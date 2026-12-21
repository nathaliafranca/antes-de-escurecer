extends GutTest
## A arte das brincadeiras (PR #67): gestos com as cores da escolha, cenários, telas desenhando sem erro.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_arte_brincar.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()
	MinigameArt.clear_cache()

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()
	MinigameArt.clear_cache()

func test_todos_os_gestos_montam_e_tem_quatro_quadros_de_24_por_32():
	for g in [&"chutar", &"pular", &"festa", &"dor", &"equilibrar", &"mancar", &"cair", &"soprar"]:
		var t := MinigameArt.gesture(g)
		assert_eq(t.get_size(), Vector2(96, 32), String(g))

func test_a_pele_e_a_roupa_do_gesto_seguem_a_escolha():
	var look := PlayerLook.starter()          # pele Tom 3, camiseta Pitanga
	GameState.look = look
	var img := MinigameArt.gesture(&"cair").get_image()
	var skin_hex := look.skin_ramp()[1].to_html(false).to_upper()
	var cloth_hex := MinigameArt.CLOTH_COLORS[&"pitanga"].to_html(false).to_upper()
	var seen := {}
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				seen[p.to_html(false).to_upper()] = true
	assert_true(seen.has(skin_hex), "pele escolhida")
	assert_true(seen.has(cloth_hex), "roupa escolhida")
	assert_false(seen.has("EFA979") and skin_hex != "EFA979", "a pele da arte foi trocada")

func test_trocar_de_personagem_gera_outro_gesto():
	GameState.look = PlayerLook.legacy()
	var a := MinigameArt.gesture(&"festa")
	GameState.look = PlayerLook.starter()
	var b := MinigameArt.gesture(&"festa")
	assert_ne(a, b)
	assert_ne(a.get_image().get_data(), b.get_image().get_data())

func test_o_centro_da_criança_e_sobreposto_nos_gestos():
	GameState.look = PlayerLook.starter()
	var gesture := MinigameArt.gesture(&"dor").get_image()
	var walk := MinigameArt.walk_sheet().get_image()
	var center := walk.get_region(Rect2i(24, 0, 24, 32))
	# um pixel opaco do alto da cabeça (retângulo 0,0,24,19) veio do quadro de andar
	var found := false
	for y in 19:
		for x in 24:
			var c := center.get_pixel(x, y)
			if c.a == 1.0:
				assert_eq(gesture.get_pixel(x, y).to_html(false), c.to_html(false), "pixel %d,%d" % [x, y])
				found = true
	assert_true(found)

func test_cenarios_e_quadros_existem_com_o_tamanho_do_contrato():
	for path in MinigameScreen.BACKDROPS:
		assert_true(ResourceLoader.exists(path), path)
	for i in [0, 1, 2, 3, 9]:
		assert_eq(load(MinigameScreen.BACKDROPS[i]).get_size(), Vector2(480, 270), MinigameScreen.BACKDROPS[i])
	assert_eq(MinigameArt.fx("fx_bola_giro").get_size(), Vector2(48, 12))
	assert_eq(MinigameArt.fx("fx_trave").get_size(), Vector2(32, 16))
	assert_eq(MinigameArt.fx("fx_dedao").get_size(), Vector2(128, 32))
	assert_eq(MinigameArt.fx("fx_estrela_pontos").get_size(), Vector2(100, 20))
	assert_eq(MinigameArt.fx("fx_bolha_azul").get_size(), Vector2(96, 24))
	assert_eq(MinigameArt.fx("fx_bolha_ouro").get_size(), Vector2(96, 24))
	assert_eq(MinigameArt.tex(MinigameScreen.CHALK).get_size(), Vector2(248, 48))
	assert_eq(MinigameArt.tex(MinigameScreen.SCOREBOARD).get_size(), Vector2(464, 22))
	assert_eq(MinigameArt.tex(MinigameScreen.RESULT_PANEL).get_size(), Vector2(280, 88))

func test_os_visuais_batem_com_as_areas_de_interacao():
	# os chinelos (x 180 e 284, 16 de largura) ficam nas pontas da zona de trave do gol
	var left_post := 180.0 + 8.0
	var right_post := 284.0 + 8.0
	var half := (right_post - left_post) / 2.0
	assert_gt(half, ChineloGame.ZONE_GOAL)
	assert_lt(half, ChineloGame.ZONE_POST)
	# o poste de chegada da corrida está logo depois de onde a criança para
	assert_lt(396.0 + 12.0, 414.0)
	# o aro da mira das bolhas mostra o alcance real do estouro
	assert_eq(BubbleGame.HIT_RADIUS, 17.0)

func test_todas_as_telas_desenham_sem_erro_em_jogo_e_no_resultado():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	GameState.look = PlayerLook.starter()
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 80.0
	screen.open()
	await wait_physics_frames(2)
	for game in [0, 1, 2, 3, 9]:
		screen.play(game)
		await wait_physics_frames(3)
		screen.mode = &"result"
		screen._canvas.queue_redraw()
		await wait_physics_frames(3)
		screen.mode = &"hub"
	assert_true(screen.is_open())
	screen.close()

func test_a_vo_trata_o_dedao_com_a_vista_do_dedao_e_cura():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	GameState.condition.hurt_toe()
	var talk := street.get_node("InteriorTalk") as InteriorTalk
	var asked: Array = []
	EventBus.dialog_requested.connect(func(l): asked.append(l))
	talk.talk(&"casa:avo", true)
	await wait_physics_frames(2)
	assert_false(GameState.condition.toe_hurt, "curou na hora")
	assert_eq(asked.size(), 1)
	var view: ToeTreatmentView = null
	for c in talk.get_children():
		if c is ToeTreatmentView:
			view = c
	assert_not_null(view)
	assert_eq(view.frame, 0)
	EventBus.dialog_finished.emit()
	await wait_physics_frames(2)
	assert_eq(view.frame, 1, "antisséptico")
	EventBus.dialog_finished.emit()
	await wait_physics_frames(2)
	assert_eq(view.frame, 2, "curativo")
	EventBus.dialog_finished.emit()
	await wait_physics_frames(2)
	assert_eq(view.frame, 3, "recuperado")
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	assert_false(is_instance_valid(view) and view.is_inside_tree(), "a vista some no fim")

func test_dicas_e_mensagens_cabem_na_largura_util_da_placa():
	var font: FontFile = load("res://assets/fonts/varanda.fnt")
	for i in [0, 1, 2, 3, 9]:
		assert_lte(font.get_string_size(MinigameModel.HINTS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 330.0, MinigameModel.HINTS[i])
		assert_lte(font.get_string_size(MinigameModel.NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 330.0)
	for t in ["Pisou na linha! Volta ao 1 (2 tentativas).", "Chutou demais, por cima!", "Bola mole, nem chegou lá! (0)"]:
		for line in PocketScreens.wrap_text(t, MinigameScreen.MESSAGE_WIDTH):
			assert_lte(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, MinigameScreen.MESSAGE_WIDTH)

func test_placas_novas_e_posicoes_da_revisao():
	assert_eq(load(MinigameScreen.TITLE_PLATE).get_size(), Vector2(342, 46))
	assert_eq(load(MinigameScreen.CONTROLS_PLATE).get_size(), Vector2(360, 18))
	assert_eq(MinigameScreen.RESULT_AT, Vector2(100, 104))
	assert_gt(MinigameScreen.BALL_START.x, 240.0, "a bola começa ao lado do pé")

func test_pintar_o_gesto_de_um_personagem_nao_estraga_o_proximo():
	GameState.look = PlayerLook.starter()
	var girl := MinigameArt.gesture(&"festa").get_image().get_data()
	MinigameArt.clear_cache()
	GameState.look = PlayerLook.legacy()
	var boy := MinigameArt.gesture(&"festa").get_image().get_data()
	MinigameArt.clear_cache()
	GameState.look = PlayerLook.starter()
	assert_eq(MinigameArt.gesture(&"festa").get_image().get_data(), girl, "o mesmo personagem dá o mesmo gesto, na ordem que for")
	assert_ne(boy, girl)
