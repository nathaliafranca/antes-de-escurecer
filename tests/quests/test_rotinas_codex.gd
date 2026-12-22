extends GutTest
## As poses e efeitos novos da casa (PR #70): mãe na panela, vó na novela, soneca e xícara, vidros da chuva e reações.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _enter(minutes: float, room: StringName = &"casa") -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(3)
	GameClock.model.minutes = minutes
	manager.go_to(room)
	await _wait_until(func(): return manager.current == room and not manager.busy)
	await wait_physics_frames(4)

func test_o_tamanho_das_folhas_bate_com_o_contrato():
	assert_eq(RoutineController.TEX_COOK.get_size(), Vector2(96, 40))
	assert_eq(RoutineController.TEX_SOAP.get_size(), Vector2(96, 40))
	assert_eq(RoutineController.TEX_TEA.get_size(), Vector2(96, 40))
	assert_eq(RoutineController.TEX_LYING.get_size(), Vector2(160, 24))
	assert_eq(RoutineController.TEX_STEAM.get_size(), Vector2(64, 14))
	assert_eq(RoutineController.TEX_FIRE.get_size(), Vector2(112, 20))

func test_mae_cozinha_com_a_panela_animada_e_fogo_e_vapor():
	await _enter(11.0 * 60.0)
	var mae := manager.interior.npc(&"mae")
	assert_eq(mae.position, RoutineController.STOVE)
	assert_eq(mae._sprite.texture, RoutineController.TEX_COOK)
	assert_eq(mae._sprite.hframes, 4)
	var fx := manager.interior.entities.get_children().filter(func(n): return n is Sprite2D and n.texture in [RoutineController.TEX_FIRE, RoutineController.TEX_STEAM])
	assert_eq(fx.size(), 2, "fogo e vapor")
	var positions := fx.map(func(n): return n.position)
	assert_true(RoutineController.FIRE_AT in positions)
	assert_true(RoutineController.STEAM_AT in positions)

func test_fogo_e_vapor_somem_quando_ela_para_de_cozinhar():
	await _enter(11.0 * 60.0)
	GameClock.model.minutes = 13.0 * 60.0
	var rc: RoutineController = street.get_node("RoutineController")
	rc._apply()
	await wait_physics_frames(2)
	var fx := manager.interior.entities.get_children().filter(func(n): return n is Sprite2D and n.texture in [RoutineController.TEX_FIRE, RoutineController.TEX_STEAM] and not n.is_queued_for_deletion())
	assert_eq(fx.size(), 0)

func test_vo_novela_soneca_e_cafe_usam_as_poses_novas_nos_mesmos_lugares():
	await _enter(13.0 * 60.0)
	var avo := manager.interior.npc(&"avo")
	var rc: RoutineController = street.get_node("RoutineController")
	assert_eq(avo._sprite.texture, RoutineController.TEX_SOAP)
	assert_eq(avo.position, RoutineController.TV_SIDE)
	GameClock.model.minutes = 14.5 * 60.0
	rc._apply()
	assert_eq(avo._sprite.texture, RoutineController.TEX_LYING)
	assert_eq(avo._sprite.hframes, 4)
	assert_eq(avo.position, RoutineController.SOFA_LYING_ANCHOR, "âncora em y 68, na frente do sofá (y 67)")
	assert_eq(avo._sprite.offset, RoutineController.NAP_VISUAL_OFFSET, "o desenho sobe 6 px: topo em (66,38)")
	assert_eq(avo.position + avo._sprite.offset, Vector2(66, 38))
	var talk := manager.interior.objects.get_node("casa_avo") as Node2D
	assert_eq(talk.position, RoutineController.SOFA_LYING + Vector2(0, -14), "a conversa fica no ponto de sempre")
	var body := avo.get_children().filter(func(c): return c is StaticBody2D)[0] as StaticBody2D
	assert_eq(avo.position + body.position, RoutineController.SOFA_LYING, "a colisão fica onde sempre esteve")
	GameClock.model.minutes = 16.0 * 60.0
	rc._apply()
	assert_eq(avo._sprite.texture, RoutineController.TEX_TEA)
	assert_eq(avo.position, RoutineController.TABLE_SEAT)
	assert_eq(avo._sprite.offset, Vector2(-12, -40), "volta à âncora de 24×40")
	var body_back := avo.get_children().filter(func(c): return c is StaticBody2D)[0] as StaticBody2D
	assert_eq(body_back.position, Vector2.ZERO, "o corpo de colisão volta ao lugar")

func test_os_quadros_andam_na_velocidade_da_arte():
	await _enter(11.0 * 60.0)
	var mae := manager.interior.npc(&"mae")
	var seen := {}
	for i in 40:
		await wait_physics_frames(1)
		seen[mae._sprite.frame] = true
	assert_gt(seen.size(), 1, "os quadros da panela trocam")

func test_novela_liga_a_tv_e_soneca_desliga():
	await _enter(13.0 * 60.0)
	assert_true(GameState.house.tv_is_on())
	GameClock.model.minutes = 14.5 * 60.0
	(street.get_node("RoutineController") as RoutineController)._apply()
	assert_false(GameState.house.tv_is_on())

func test_reacoes_acompanham_a_situacao_e_o_cumprimento():
	assert_eq(RoutineController.reaction_for(&"avo", 14 * 60 + 30), &"sono", "sono só no cochilo")
	assert_eq(RoutineController.reaction_for(&"mae", 14 * 60 + 30), &"", "a mãe não dorme")
	assert_eq(RoutineController.reaction_for(&"avo", 13 * 60), &"", "novela sem rádio: nada")
	GameState.house.radio_on = true
	assert_eq(RoutineController.reaction_for(&"mae", 11 * 60), &"musica", "música com o rádio ligado")
	GameState.house.radio_on = false
	var thanks := DialogLine.speech_lines(["\"Muito obrigada, meu bem!\""], &"mae")
	assert_eq(thanks[0].reaction, &"carinho", "agradecimento")
	var plain := DialogLine.speech_lines(["\"Bom dia\""], &"mae")
	assert_eq(plain[0].reaction, &"")
	GameSettings.daily_greetings = true
	var lines := DailyGreetings.take(DailyGreetings.GRANDMA)
	assert_eq(lines[1].reaction, &"carinho")
	GameSettings.daily_greetings = false

func test_caixa_de_dialogo_mostra_a_reacao_no_retrato():
	var box := DialogBox.new()
	add_child_autofree(box)
	await wait_physics_frames(2)
	var lines := DialogLine.speech_lines(["\"Zzz...\""], &"avo", &"normal", &"sono")
	EventBus.dialog_requested.emit(lines)
	await wait_physics_frames(2)
	assert_true(box.reaction_icon.visible)
	assert_eq((box.reaction_icon.texture as AtlasTexture).region.position.x, 16.0, "sono é a 2ª reação")
	EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"Oi\""], &"avo"))
	await wait_physics_frames(2)

func test_vidros_da_chuva_usam_a_arte_de_cada_tamanho():
	for r in [Vector2i(48, 28), Vector2i(50, 28), Vector2i(48, 38)]:
		var path := "res://assets/fx/pracinha/fx_janela_%dx%d.png" % [r.x, r.y]
		assert_true(ResourceLoader.exists(path), path)
		assert_eq((load(path) as Texture2D).get_size(), Vector2(r.x * 8, r.y))
	for room in WeatherView.WINDOWS:
		for rect in WeatherView.WINDOWS[room]:
			var key := Vector2i(int(rect.size.x), int(rect.size.y))
			assert_true(key in [Vector2i(48, 28), Vector2i(50, 28), Vector2i(48, 38)], "%s %s tem arte própria" % [room, rect])

func test_chuva_na_janela_acompanha_a_intensidade_do_clima():
	await _enter(10.0 * 60.0, &"quarto")
	GameState.weather.start(30.0)
	GameState.weather.intensity = 1.0
	await wait_physics_frames(6)
	var view := street.get_node("WeatherView") as WeatherView
	assert_not_null(view._window_glass, "vidro criado dentro de casa")
	assert_eq(view._window_glass.model, GameState.weather)
	GameState.weather.stop()
