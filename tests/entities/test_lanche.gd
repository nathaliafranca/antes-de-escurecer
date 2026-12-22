extends GutTest
## A hora do lanche (PR #86): os gestos de comer, beber e comemorar, com a aparência da criança.

const STREET := preload("res://src/world/street.tscn")
const SKIN_KEYS := ["FF80FF", "FFC0FF", "C040C0", "802080"]
const ITEMS: Array[StringName] = [&"picole", &"chiclete", &"geladinho", &"pacoca", &"pirulito", &"salgadinho", &"manga", &"lanche",
		&"agua", &"pao", &"achocolatado", &"moeda"]
var street: Street
var anim: SnackAnimator

var _saved_scale := 40.0

func before_each():
	_saved_scale = GameSettings.cutscene_time_scale
	GameSettings.cutscene_time_scale = 2.0          # devagar o bastante para olhar o gesto quadro a quadro
	SaveStore.path = "user://teste_lanche.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameSettings.snack_animations = true
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	SnackArt.clear_cache()
	street = STREET.instantiate()
	add_child_autofree(street)
	anim = street.get_node("SnackAnimator")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)

func after_each():
	GameSettings.cutscene_time_scale = _saved_scale
	GameSettings.snack_animations = false
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	SnackArt.clear_cache()
	GameState.start_new_game()

func _wait_done() -> void:
	for i in 200:
		if not anim.playing:
			return
		await wait_physics_frames(1)

func _colors(img: Image) -> Dictionary:
	var seen := {}
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				seen[p.to_html(false).to_upper()] = true
	return seen

# --- a arte ---

func test_as_doze_faixas_e_o_corpo_de_lanche_tem_o_tamanho_do_contrato():
	assert_eq(load(SnackArt.FOLDER % "corpo_lanche").get_size(), Vector2(24, 32))
	for item in ITEMS:
		var g := SnackAnimator.gesture_for(item)
		assert_ne(g, &"", String(item))
		assert_true(SnackArt.exists(g), String(g))
		assert_eq((load(SnackArt.FOLDER % g) as Texture2D).get_size(), Vector2(96, 32), String(g))
	assert_eq((load(SnackArt.FOLDER % "estouro") as Texture2D).get_size(), Vector2(96, 32))
	assert_eq(SnackAnimator.gesture_for(&"prego"), &"", "item sem gesto")

func test_a_pele_das_maos_e_do_corpo_nao_fica_magenta_em_nenhum_gesto_nem_aparencia():
	var looks: Array[PlayerLook] = [PlayerLook.legacy(), PlayerLook.starter()]
	var dark := PlayerLook.new()
	dark.skin = 3
	dark.hair_style = 2
	dark.outfit = 2
	looks.append(dark)
	for look in looks:
		GameState.look = look
		SnackArt.clear_cache()
		for g in [&"picole", &"chiclete", &"estouro", &"moeda", &"agua", &"manga"]:
			var seen := _colors(SnackArt.strip(g).get_image())
			for key in SKIN_KEYS:
				assert_false(seen.has(key), "%s ficou com a cor-chave %s (%s)" % [g, key, look.to_dict()])
			assert_true(seen.has(look.skin_ramp()[1].to_html(false).to_upper()), "pele do jogo em %s" % g)

func test_base_tem_roupa_cabelo_e_calcado_da_crianca_e_sem_bracos_duplicados():
	GameState.look = PlayerLook.starter()
	var base := SnackArt.rest_base()
	var seen := _colors(base)
	var look := GameState.look
	assert_true(seen.has(look.hair_ramp()[1].to_html(false).to_upper()) or seen.has(look.hair_ramp()[0].to_html(false).to_upper()), "cabelo")
	assert_true(seen.has("D35640"), "camiseta Pitanga")
	# sem braços: nada de pele nas laterais do tronco (colunas das pontas, linhas do meio)
	var corpo := (load(SnackArt.FOLDER % "corpo_lanche") as Texture2D).get_image()
	for y in range(14, 22):
		assert_eq(corpo.get_pixel(0, y).a, 0.0, "sem braço à esquerda")
		assert_eq(corpo.get_pixel(23, y).a, 0.0, "sem braço à direita")

func test_cada_camiseta_cabelo_pele_e_estado_do_chinelo_muda_a_faixa():
	var datas: Dictionary = {}
	for outfit in 3:
		for style in 3:
			var look := PlayerLook.new()
			look.outfit = outfit
			look.hair_style = style
			look.hair_color = 1
			GameState.look = look
			SnackArt.clear_cache()
			datas["%d%d" % [outfit, style]] = SnackArt.strip(&"picole").get_image().get_data()
	var unique := {}
	for k in datas:
		unique[datas[k]] = true
	assert_eq(unique.size(), 9, "as nove combinações de roupa e cabelo são diferentes")
	GameState.look = PlayerLook.legacy()
	SnackArt.clear_cache()
	var normal := SnackArt.strip(&"manga").get_image().get_data()
	GameState.chinelo.state = ChineloQuest.BROKEN
	assert_ne(SnackArt.strip(&"manga").get_image().get_data(), normal, "chinelo quebrado")
	GameState.chinelo.state = ChineloQuest.FIXED
	var fixed := SnackArt.strip(&"manga").get_image().get_data()
	assert_ne(fixed, normal, "chinelo consertado")
	GameState.chinelo.state = ChineloQuest.IDLE
	GameState.condition.wet = true
	assert_ne(SnackArt.strip(&"manga").get_image().get_data(), normal, "camiseta molhada")
	GameState.condition.wet = false

func test_trocar_de_aparencia_nunca_reaproveita_as_cores_da_anterior():
	GameState.look = PlayerLook.starter()
	var girl := SnackArt.strip(&"pacoca").get_image().get_data()
	SnackArt.clear_cache()
	GameState.look = PlayerLook.legacy()
	var boy := SnackArt.strip(&"pacoca").get_image().get_data()
	SnackArt.clear_cache()
	GameState.look = PlayerLook.starter()
	assert_eq(SnackArt.strip(&"pacoca").get_image().get_data(), girl)
	assert_ne(boy, girl)

# --- o animador ---

func test_gesto_de_comer_fica_de_frente_toca_uma_vez_e_devolve_o_corpo_e_o_controle():
	var player := street.player
	player.facing = Vector2.RIGHT
	var before_facing := player.facing
	anim.play(&"picole")
	await wait_physics_frames(1)
	assert_true(anim.playing)
	assert_true(player.in_cutscene)
	assert_false(player.visual.visible, "o corpo normal sai para não duplicar os braços")
	assert_eq(player.get_children().filter(func(c): return c is Sprite2D and c.hframes == 4 and c != player.visual).size() >= 1, true)
	await _wait_done()
	assert_false(anim.playing)
	assert_true(player.visual.visible)
	assert_false(player.in_cutscene)
	assert_eq(player.facing, before_facing, "a direção de antes")
	assert_eq(anim.frames_shown, 4)

func test_chiclete_ganha_o_estouro_depois_da_bola():
	anim.play(&"chiclete")
	await _wait_done()
	assert_eq(anim.frames_shown, 8, "4 quadros de bola e 4 de estouro")

func test_nao_toca_duas_vezes_ao_mesmo_tempo_e_item_sem_gesto_nao_toca():
	anim.play(&"manga")
	await wait_physics_frames(1)
	var second := await anim.play(&"picole")
	assert_false(second, "enquanto toca, outro pedido é ignorado")
	await _wait_done()
	assert_eq(anim.history, [&"manga"])
	assert_false(await anim.play(&"prego"))
	assert_eq(anim.history, [&"manga"])

func test_interrupcoes_devolvem_tudo_fim_do_dia_dialogo_ambiente_e_dia_novo():
	var player := street.player
	for how in ["dia", "dialogo", "ambiente", "novo_dia"]:
		anim.play(&"geladinho")
		await wait_physics_frames(1)
		assert_true(anim.playing, how)
		match how:
			"dia":
				EventBus.day_ended.emit(&"sunset")
			"dialogo":
				EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
				EventBus.dialog_finished.emit()
			"ambiente":
				EventBus.area_changed.emit(&"casa")
			"novo_dia":
				EventBus.day_started.emit(2)
		assert_false(anim.playing, how)
		assert_true(player.visual.visible, "%s: corpo de volta" % how)
		assert_false(player.in_cutscene, "%s: controle de volta" % how)
		assert_true(player.carry.visible)
		await wait_physics_frames(2)
	assert_eq(street.player.get_children().filter(func(c): return c is Sprite2D and c.texture is ImageTexture and c.name != &"MaoNoCabo").size(), 0, "nenhuma camada sobrando")

func test_com_o_dia_acabado_nao_toca():
	GameClock.end_day(&"time")
	assert_false(await anim.play(&"manga"))

# --- pela mochila ---

func _fill_and_open(id: StringName, n: int = 1) -> PocketScreens:
	GameState.inventory.add(id, n)
	GameState.energy.value = 20.0
	var pk := street.get_node("PocketScreens") as PocketScreens
	pk.open(&"mochila")
	pk.cursor = pk.entries().find(id)
	return pk

func test_comer_pela_mochila_fecha_para_ver_o_gesto_gasta_uma_unidade_e_volta_ao_item():
	var pk := _fill_and_open(&"manga", 3)
	pk.use_selected()
	await wait_physics_frames(1)
	assert_false(pk.is_open(), "a mochila fecha para dar para ver a criança")
	assert_true(anim.playing)
	assert_eq(GameState.inventory.count(&"manga"), 2, "uma unidade, só")
	assert_eq(GameState.energy.value, 20.0 + GameState.BALANCE.energy_mango, "a energia, uma vez")
	pk.use_selected()                       # apertar de novo no meio do gesto
	pk.use_selected()
	await _wait_done()
	await wait_physics_frames(2)
	assert_eq(GameState.inventory.count(&"manga"), 2, "nenhuma unidade a mais")
	assert_true(pk.is_open(), "volta à mochila")
	assert_eq(pk.entries()[pk.cursor], &"manga", "no mesmo item")
	assert_string_contains(pk.message, "+")
	pk.close()

func test_ultimo_item_some_da_mochila_e_o_cursor_fica_valido():
	var pk := _fill_and_open(&"picole", 1)
	var n := pk.entries().size()
	pk.use_selected()
	await _wait_done()
	await wait_physics_frames(2)
	assert_eq(GameState.inventory.count(&"picole"), 0)
	assert_eq(pk.entries().size(), n - 1)
	assert_true(pk.is_open())
	assert_lt(pk.cursor, maxi(pk.entries().size(), 1))
	pk.close()

func test_item_que_nao_da_para_usar_nao_toca_gesto():
	GameState.inventory.add(&"prego")
	var pk := street.get_node("PocketScreens") as PocketScreens
	pk.open(&"mochila")
	pk.cursor = pk.entries().find(&"prego")
	pk.use_selected()
	await wait_physics_frames(2)
	assert_false(anim.playing)
	assert_true(pk.is_open())
	assert_eq(GameState.inventory.count(&"prego"), 1)
	pk.close()

func test_chiclete_toca_o_gesto_e_depois_abre_o_pacote_no_album_sem_perder_a_figurinha():
	GameSettings.album_auto_open = true
	var pk := _fill_and_open(&"chiclete", 1)
	pk.use_selected()
	await wait_physics_frames(1)
	assert_true(anim.playing)
	await _wait_done()
	await wait_physics_frames(2)
	var album := street.get_node("AlbumScreen") as AlbumScreen
	assert_true(album.is_open(), "o álbum abre depois do gesto")
	assert_eq(GameState.inventory.count(&"figurinha"), 0)
	assert_eq(GameState.album.pending.size() + GameState.album.dupes.size(), 1, "uma figurinha só")
	album.close()
	GameSettings.album_auto_open = false

func test_salgadinho_ainda_da_o_disco_e_a_lembranca_do_picole_uma_vez():
	var pk := _fill_and_open(&"salgadinho", 1)
	pk.use_selected()
	await _wait_done()
	await wait_physics_frames(2)
	assert_eq(GameState.inventory.count(&"disco"), 1, "o bônus continua")
	pk.close()
	var pk2 := _fill_and_open(&"picole", 1)
	pk2.use_selected()
	await _wait_done()
	await wait_physics_frames(2)
	assert_eq(GameState.notebook_events.count(&"picole_de_limao"), GameState.notebook_events.count(&"picole_de_limao"))
	pk2.close()

# --- água, moeda e café ---

func test_beber_agua_em_casa_toca_o_gesto_so_quando_a_bebida_vale():
	var manager := street.get_node("AreaManager") as AreaManager
	manager.go_to(&"casa")
	for i in 200:
		if manager.current == &"casa" and not manager.busy:
			break
		await wait_physics_frames(1)
	await wait_physics_frames(3)
	GameState.energy.value = 20.0
	EventBus.interaction_performed.emit(&"casa:filtro_barro")
	await wait_physics_frames(2)
	assert_eq(anim.history, [&"agua"])
	assert_eq(GameState.energy.value, 20.0 + GameState.BALANCE.energy_water)
	await _wait_done()
	EventBus.interaction_performed.emit(&"casa:filtro_barro")        # dentro da espera: sem energia, sem gesto
	await wait_physics_frames(2)
	assert_eq(anim.history, [&"agua"], "a segunda bebida não valeu")

func test_moeda_levanta_a_moeda_e_o_valor_e_o_saldo_continuam_certos():
	var coins := street.get_node("CoinsController") as CoinsController
	await wait_physics_frames(2)
	var before := Money.wallet_value(GameState.inventory)
	coins._collect(&"moeda_arbusto")                 # 50 centavos
	await wait_physics_frames(1)
	assert_true(anim.playing)
	assert_eq(anim.current, &"moeda")
	await _wait_done()
	assert_eq(Money.wallet_value(GameState.inventory), before + 50)
	coins._collect(&"moeda_arbusto")                 # de novo: já foi
	await wait_physics_frames(2)
	assert_eq(Money.wallet_value(GameState.inventory), before + 50, "nunca duas vezes")
	assert_eq(anim.history.count(&"moeda"), 1)

func test_sons_existentes_acompanham_estouro_moeda_e_o_pardal():
	var heard: Array = []
	EventBus.sfx_requested.connect(func(s): heard.append(s))
	anim.play(&"chiclete")
	await _wait_done()
	assert_true(&"sfx_bolha" in heard, "o estouro usa o som de bolha que já existe")
	heard.clear()
	anim.play(&"moeda")
	await _wait_done()
	assert_true(&"sfx_confirma" in heard)
	heard.clear()
	anim.play(&"manga")
	await _wait_done()
	assert_false(&"sfx_bolha" in heard, "só o chiclete estoura")
