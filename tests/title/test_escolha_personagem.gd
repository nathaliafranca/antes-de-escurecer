extends GutTest
## Escolha de personagem: modelo, aparência montada, save compatível e o fluxo Novo jogo.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_escolha.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameSettings.choose_character = false
	GameState.start_new_game()

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameSettings.choose_character = false
	GameSettings.persist_progress = false
	GameSettings.title_enabled = false
	GameState.start_new_game()

func test_o_visual_antigo_e_o_padrao_e_igual_ao_de_antes():
	var l := PlayerLook.legacy()
	assert_true(l.is_legacy())
	assert_eq(l.skin_ramp()[1].to_html(false).to_upper(), "D98C61")
	assert_eq(l.hair_ramp()[1].to_html(false).to_upper(), "754035")

func test_trocar_de_personagem_sugere_cabelo_e_camiseta():
	var l := PlayerLook.new()
	l.step(0, 1)
	assert_true(l.girl != PlayerLook.legacy().girl)
	assert_eq(l.hair_style, 1 if l.girl else 0)
	assert_eq(l.outfit, 1 if l.girl else 0)

func test_cada_linha_da_a_volta():
	var l := PlayerLook.starter()
	for r in PlayerLook.ROWS:
		var start := l.option_index(r)
		for i in PlayerLook.option_count(r):
			l.step(r, 1)
		assert_eq(l.option_index(r) % PlayerLook.option_count(r), start % PlayerLook.option_count(r))

func test_aparencia_de_todas_as_combinacoes_monta_com_as_camadas_certas():
	var seen := {}
	for style in 3:
		for outfit in 3:
			var l := PlayerLook.new()
			l.hair_style = style
			l.hair_color = 1
			l.outfit = outfit
			var a := PlayerLooks.appearance_for(l)
			var ids: Array = a.layers.map(func(x): return x.id)
			assert_eq(ids, [&"body", &"footwear", &"outfit", &"eyes", &"hair_front", &"accessory"])
			for layer in a.layers:
				if layer.id in [&"accessory"]:
					continue
				assert_not_null(layer.idle if layer.id != &"accessory" else true, "%s idle (%d,%d)" % [layer.id, style, outfit])
				assert_not_null(layer.walk, "%s walk" % layer.id)
			for layer in a.layers:
				if layer.id in [&"body", &"eyes", &"hair_front"]:
					assert_true(layer.clips.has(&"dormir"), "%s dorme" % layer.id)
				if layer.id in [&"outfit", &"hair_front"]:
					for c in [&"sentar", &"consertar", &"comemorar"]:
						assert_true(layer.clips.has(c), "%s %s (%d,%d)" % [layer.id, c, style, outfit])
			assert_not_null(a.layers[2].wet_walk, "roupa molhada de cada camiseta")
			seen[a] = true
	assert_eq(seen.size(), 9)

func test_cores_das_pelagens_e_cabelos_seguem_o_pedido_do_codex():
	var l := PlayerLook.new()
	l.skin = 0
	assert_eq(l.skin_ramp()[0].to_html(false).to_upper(), "FFCCA0")
	l.hair_color = 2
	assert_eq(l.hair_ramp()[0].to_html(false).to_upper(), "F6B94F")

func test_save_guarda_a_escolha_e_save_antigo_continua_o_mesmo():
	var l := PlayerLook.starter()
	GameState.look = l
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	GameState.start_new_game()
	assert_true(GameState.look.is_legacy())
	GameState.import_progress(data)
	assert_true(GameState.look.girl)
	assert_eq(GameState.look.hair_style, 1)
	assert_eq(GameState.look.outfit, 1)
	data.erase("look")
	GameState.import_progress(data)
	assert_true(GameState.look.is_legacy(), "save antigo = aparência de antes")

func test_a_escolha_aparece_no_jogador_e_na_chuva():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var visual: PlayerVisual = street.player.visual
	var l := PlayerLook.starter()
	GameState.set_look(l)
	assert_eq(visual.appearance.skin_ramp[1], l.skin_ramp()[1])
	var outfit_tex: Texture2D = visual.get_layer(&"outfit").texture
	assert_true(outfit_tex.resource_path.contains("pitanga") or outfit_tex is ImageTexture or outfit_tex != null)
	assert_eq(visual.appearance.layers[2].wet_walk.resource_path.contains("pitanga"), true)
	visual.set_wet(true)
	assert_not_null(visual.get_layer(&"outfit").texture)

func test_novo_jogo_abre_a_escolha_antes_da_introducao_e_continuar_nao():
	GameSettings.title_enabled = true
	GameSettings.choose_character = true
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(6)
	var title: TitleScreen = street.get_node("TitleScreen")
	var select: CharacterSelectScreen = street.get_node("CharacterSelectScreen")
	var intro: IntroScreen = street.get_node("IntroScreen")
	assert_true(title.is_open())
	title.close(TitleScreen.ACTION_NEW)
	await wait_physics_frames(3)
	assert_true(select.is_open(), "primeiro a escolha")
	assert_false(intro.is_open())
	select.change(1, 1)
	select.change(2, 1)
	select.close(CharacterSelectScreen.ACTION_START)
	await wait_physics_frames(3)
	assert_true(intro.is_open(), "depois a introdução")
	assert_eq(GameState.look.skin, select.look.skin, "a escolha foi guardada")
	assert_false(GameState.look.is_legacy())

func test_voltar_da_escolha_reabre_o_menu():
	GameSettings.title_enabled = true
	GameSettings.choose_character = true
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(6)
	var title: TitleScreen = street.get_node("TitleScreen")
	var select: CharacterSelectScreen = street.get_node("CharacterSelectScreen")
	title.close(TitleScreen.ACTION_NEW)
	await wait_physics_frames(3)
	select.close(CharacterSelectScreen.ACTION_BACK)
	await wait_physics_frames(3)
	assert_true(title.is_open())

func test_continuar_nao_repete_escolha_nem_introducao():
	GameSettings.title_enabled = true
	GameSettings.choose_character = true
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(6)
	var title: TitleScreen = street.get_node("TitleScreen")
	title.close(TitleScreen.ACTION_CONTINUE)
	await wait_physics_frames(3)
	assert_false(street.get_node("CharacterSelectScreen").is_open())
	assert_false(street.get_node("IntroScreen").is_open())
