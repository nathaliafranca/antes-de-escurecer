extends GutTest
## Dados do jogador para as cenas do chinelo (PR #18): clipes, variantes e camadas.

const APPEARANCE := preload("res://data/character/player_default.tres")
const CLIPS := preload("res://data/character/player_clips.tres")
var seq: Dictionary

func before_each():
	seq = JSON.parse_string(FileAccess.get_file_as_string("res://art_source/conserto/sequencia.json"))

func _layer(id: StringName) -> CharacterLayer:
	for l in APPEARANCE.layers:
		if l.id == id:
			return l
	return null

# --- clipes (tempos e ordem do Codex) ---

func test_ordem_e_tempo_dos_quadros_batem_com_a_sequencia_do_codex():
	for name in ["sentar", "consertar", "comemorar"]:
		var expected: Dictionary = seq.clips[name]
		assert_eq(CLIPS.order(StringName(name)).map(func(c): return int(c)),
				expected.order.map(func(c): return int(c)), "ordem de %s" % name)
		assert_eq(int(CLIPS.clips[StringName(name)].frame_ms), int(expected.frame_ms), "ms de %s" % name)

func test_duracoes_dos_clipes():
	assert_almost_eq(CLIPS.duration_seconds(&"sentar"), 0.72, 0.001)       # 4 × 180 ms
	assert_almost_eq(CLIPS.duration_seconds(&"consertar"), 0.96, 0.001)    # 6 × 160 ms
	assert_almost_eq(CLIPS.duration_seconds(&"comemorar"), 1.0, 0.001)     # 4 × 250 ms

func test_consertar_repete_os_quadros_1_e_2_antes_do_3():
	assert_eq(CLIPS.order(&"consertar").map(func(c): return int(c)), [0, 1, 2, 1, 2, 3])

func test_frame_ancora_e_linha_da_cadeira():
	assert_eq(CLIPS.frame_size, Vector2i(24, 32))
	assert_eq(CLIPS.row, 0, "linha baixo")
	assert_eq(CLIPS.offset_standing, Vector2(0, 6))
	assert_eq(CLIPS.offset_seated, Vector2(0, 3))

func test_quando_esta_sentado_conforme_o_pedido_de_integracao():
	assert_false(CLIPS.is_seated(&"sentar", 0))
	assert_false(CLIPS.is_seated(&"sentar", 1))
	assert_true(CLIPS.is_seated(&"sentar", 2))
	assert_true(CLIPS.is_seated(&"sentar", 3))
	for c in 4:
		assert_true(CLIPS.is_seated(&"consertar", c), "todo o consertar")
	assert_true(CLIPS.is_seated(&"comemorar", 0))
	for c in [1, 2, 3]:
		assert_false(CLIPS.is_seated(&"comemorar", c))

func test_deslocamento_por_quadro_soma_6_em_pe_e_3_sentado():
	assert_eq(CLIPS.offset_for(&"sentar", 1), Vector2(0, 6))
	assert_eq(CLIPS.offset_for(&"sentar", 2), Vector2(0, 3))
	assert_eq(CLIPS.offset_for(&"consertar", 3), Vector2(0, 3))
	assert_eq(CLIPS.offset_for(&"comemorar", 0), Vector2(0, 3))
	assert_eq(CLIPS.offset_for(&"comemorar", 2), Vector2(0, 6))

func test_clipe_inexistente_e_vazio():
	assert_false(CLIPS.has_clip(&"dancar"))
	assert_eq(CLIPS.order(&"dancar"), [])
	assert_eq(CLIPS.duration_seconds(&"dancar"), 0.0)

# --- camadas ---

func test_seis_camadas_com_o_acessorio_acima_do_cabelo():
	var ids: Array = APPEARANCE.layers.map(func(l): return l.id)
	assert_eq(ids, [&"body", &"footwear", &"outfit", &"eyes", &"hair_front", &"accessory"])

func test_acessorio_so_existe_em_consertar_e_comemorar():
	var acc := _layer(&"accessory")
	assert_null(acc.idle)
	assert_null(acc.walk)
	assert_eq(acc.clips.keys().size(), 2)
	assert_true(acc.clips.has(&"consertar") and acc.clips.has(&"comemorar"))
	assert_false(acc.clips.has(&"sentar"))

func test_as_outras_camadas_tem_os_tres_clipes_em_96x128():
	for id in [&"body", &"footwear", &"outfit", &"eyes", &"hair_front"]:
		var layer := _layer(id)
		for clip in [&"sentar", &"consertar", &"comemorar"]:
			if id == &"footwear" and clip == &"sentar":
				continue   # o calçado de sentar depende do estado (variantes)
			assert_not_null(layer.clips.get(clip), "%s %s" % [id, clip])
			assert_eq(layer.clips[clip].get_size(), Vector2(96, 128), "%s %s" % [id, clip])

func test_calcado_tem_uma_variante_por_estado_da_missao():
	var footwear := _layer(&"footwear")
	for state in [ChineloQuest.IDLE, ChineloQuest.BROKEN, ChineloQuest.FIXED]:
		assert_true(footwear.variants.has(state), String(state))
		var v: Dictionary = footwear.variants[state]
		assert_eq(v[&"idle"].get_size(), Vector2(24, 128))
		assert_eq(v[&"walk"].get_size(), Vector2(96, 128))
		assert_eq(v[&"sentar"].get_size(), Vector2(96, 128))

func test_variantes_apontam_para_os_arquivos_da_sequencia():
	var footwear := _layer(&"footwear")
	for state in ["idle", "broken", "fixed"]:
		for pose in seq.footwear[state]:
			var path: String = "res://" + seq.footwear[state][pose]
			assert_eq(footwear.variants[StringName(state)][StringName(pose)].resource_path, path, "%s %s" % [state, pose])

func test_estados_da_missao_tem_o_mesmo_nome_das_chaves_do_json():
	assert_eq(String(ChineloQuest.IDLE), "idle")
	assert_eq(String(ChineloQuest.BROKEN), "broken")
	assert_eq(String(ChineloQuest.FIXED), "fixed")
	for k in seq.footwear:
		assert_true(k in ["idle", "broken", "fixed"])

func test_calcado_base_e_o_chinelo_original_e_as_rampas_de_cor_nao_mudaram():
	assert_eq(_layer(&"footwear").idle, _layer(&"footwear").variants[ChineloQuest.IDLE][&"idle"])
	assert_eq(APPEARANCE.skin_ramp[1].to_html(false).to_upper(), "D98C61")
	assert_eq(APPEARANCE.hair_ramp[1].to_html(false).to_upper(), "754035")
	assert_eq(APPEARANCE.eye_ramp[1].to_html(false).to_upper(), "38212B")

func test_todas_as_texturas_importadas_sem_mipmaps():
	var seen := {}
	for l in APPEARANCE.layers:
		for t in l.clips.values():
			seen[t.resource_path] = true
		for v in l.variants.values():
			for t in v.values():
				seen[t.resource_path] = true
	assert_gte(seen.size(), 25)
	for path in seen:
		var text := FileAccess.get_file_as_string(path + ".import")
		assert_string_contains(text, "mipmaps/generate=false", path)

func test_nenhuma_cor_chave_sobra_depois_da_troca_nos_clipes():
	var visual := PlayerVisual.new()
	visual.appearance = APPEARANCE
	add_child_autofree(visual)
	var keys := {}
	for k in CharacterPalette.SKIN_KEYS + CharacterPalette.HAIR_KEYS + CharacterPalette.EYE_KEYS:
		keys[k.to_html(false).to_upper()] = true
	for clip in [&"sentar", &"consertar", &"comemorar"]:
		visual.play_clip_frame(clip, 0)
		for id in [&"body", &"eyes", &"hair_front"]:
			var img: Image = visual.get_layer(id).texture.get_image()
			for y in img.get_height():
				for x in img.get_width():
					var p := img.get_pixel(x, y)
					if p.a > 0.0:
						assert_false(keys.has(p.to_html(false).to_upper()), "%s %s ainda tem cor-chave" % [clip, id])
					if keys.has(p.to_html(false).to_upper()):
						return
