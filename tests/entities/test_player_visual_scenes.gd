extends GutTest
## O visual do jogador nas cenas do chinelo: chinelo por estado, clipes e acessório.

const APPEARANCE := preload("res://data/character/player_default.tres")
var holder: Node2D
var visual: PlayerVisual
var footwear: CharacterLayer

func before_each():
	GameState.start_new_game()
	holder = Node2D.new()
	var shadow := Sprite2D.new()
	shadow.name = "Shadow"
	holder.add_child(shadow)
	visual = PlayerVisual.new()
	visual.appearance = APPEARANCE
	holder.add_child(visual)
	add_child_autofree(holder)
	for l in APPEARANCE.layers:
		if l.id == &"footwear":
			footwear = l

func after_each():
	GameState.start_new_game()

func _shoe() -> Texture2D:
	return visual.get_layer(&"footwear").texture

# --- chinelo por estado ---

func test_comeca_com_o_chinelo_inteiro():
	assert_eq(visual.variant(), ChineloQuest.IDLE)
	assert_eq(_shoe(), footwear.variants[ChineloQuest.IDLE][&"idle"])

func test_ao_arrebentar_o_calcado_muda_para_o_quebrado_parado_e_andando():
	GameState.chinelo.on_walked(1000.0)
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	assert_eq(visual.variant(), ChineloQuest.BROKEN)
	assert_eq(_shoe(), footwear.variants[ChineloQuest.BROKEN][&"idle"])
	visual.set_pose(true, Vector2.RIGHT)
	assert_eq(_shoe(), footwear.variants[ChineloQuest.BROKEN][&"walk"])

func test_consertado_fica_visualmente_consertado_parado_e_andando():
	GameState.chinelo.on_walked(1000.0)
	GameState.inventory.add(&"prego")
	GameState.chinelo.repair(GameState.inventory)
	assert_eq(GameState.chinelo.state, ChineloQuest.FIXED)
	assert_eq(_shoe(), footwear.variants[ChineloQuest.FIXED][&"idle"])
	visual.set_pose(true, Vector2.DOWN)
	assert_eq(_shoe(), footwear.variants[ChineloQuest.FIXED][&"walk"])
	visual.tick(0.5)
	assert_eq(_shoe(), footwear.variants[ChineloQuest.FIXED][&"walk"], "segue consertado enquanto anda")

func test_o_calcado_so_muda_o_calcado_as_outras_camadas_ficam():
	var body_before := visual.get_layer(&"body").texture
	GameState.chinelo.on_walked(1000.0)
	assert_eq(visual.get_layer(&"body").texture, body_before)

func test_calcado_de_sentar_depende_do_estado():
	for state in [ChineloQuest.IDLE, ChineloQuest.BROKEN, ChineloQuest.FIXED]:
		visual.set_variant(state)
		visual.play_clip_frame(&"sentar", 0)
		assert_eq(_shoe(), footwear.variants[state][&"sentar"], "sentar com chinelo %s" % state)
	visual.end_clip()

func test_consertar_e_comemorar_usam_a_folha_propria_do_calcado():
	visual.play_clip_frame(&"consertar", 0)
	assert_eq(_shoe(), footwear.clips[&"consertar"])
	visual.play_clip_frame(&"comemorar", 0)
	assert_eq(_shoe(), footwear.clips[&"comemorar"])

# --- clipes ---

func test_clipe_mostra_a_coluna_pedida_na_linha_de_baixo():
	visual.play_clip_frame(&"sentar", 2, 0)
	for id in [&"body", &"footwear", &"outfit", &"eyes", &"hair_front"]:
		var s := visual.get_layer(id)
		assert_eq(s.hframes, 4)
		assert_eq(s.vframes, 4)
		assert_eq(s.frame, 0 * 4 + 2, String(id))
		assert_true(s.visible)
	assert_true(visual.clip_active)
	assert_eq(visual.current_clip, &"sentar")

func test_acessorio_aparece_so_em_consertar_e_comemorar_e_acima_do_cabelo():
	var acc := visual.get_layer(&"accessory")
	visual.play_clip_frame(&"sentar", 0)
	assert_false(acc.visible, "sentar não tem acessório")
	for clip in [&"consertar", &"comemorar"]:
		visual.play_clip_frame(clip, 1)
		assert_true(acc.visible, String(clip))
		assert_not_null(acc.texture)
		assert_gt(acc.get_index(), visual.get_layer(&"hair_front").get_index(), "acima do cabelo")
	visual.end_clip()
	assert_false(acc.visible, "some ao voltar para a pose normal")

func test_sinal_do_quadro_e_fim_do_clipe_volta_a_pose_normal():
	watch_signals(visual)
	visual.play_clip_frame(&"comemorar", 3)
	assert_signal_emitted_with_parameters(visual, "clip_frame_shown", [&"comemorar", 3])
	visual.end_clip()
	assert_false(visual.clip_active)
	assert_eq(visual.get_layer(&"body").hframes, 1, "pose parado: 1 coluna")

func test_pose_normal_fica_suspensa_durante_o_clipe():
	visual.play_clip_frame(&"sentar", 1)
	visual.set_pose(true, Vector2.RIGHT)
	visual.tick(1.0)
	assert_eq(visual.get_layer(&"body").hframes, 4)
	assert_eq(visual.current_clip, &"sentar")
	visual.end_clip()
	assert_true(visual.is_walking(), "a pose pedida durante o clipe vale depois")
	assert_eq(visual.get_layer(&"body").frame, 2 * 4 + visual.animator.frame)

func test_cores_da_pele_nos_clipes_vem_da_rampa():
	visual.play_clip_frame(&"comemorar", 0)
	var found := {}
	var img: Image = visual.get_layer(&"body").texture.get_image()
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				found[p.to_html(false).to_upper()] = true
	assert_true(found.has("D98C61") or found.has("EFA979"), "pele da rampa nos clipes")

# --- deslocamento ---

func test_move_to_leva_o_visual_e_a_sombra_juntos():
	visual.move_to(Vector2(10, -4))
	assert_eq(visual.position, Vector2(10, -4))
	assert_eq(holder.get_node("Shadow").position, Vector2(10, -4))
	visual.move_to(Vector2.ZERO)
	assert_eq(holder.get_node("Shadow").position, Vector2.ZERO)
