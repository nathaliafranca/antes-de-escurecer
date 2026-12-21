extends GutTest
## A colheita de manga e as copas novas (PR #84): estados, gesto, uma manga por árvore por dia, mochila cheia.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var ctl: MangoController

func before_each():
	SaveStore.path = "user://teste_colheita.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	ctl = street.get_node("MangoController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)
	GameClock.model.minutes = 12.0 * 60.0

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _wait_harvest() -> void:
	for i in 200:
		if not ctl.harvesting:
			return
		await wait_physics_frames(1)

## Uma árvore madura hoje (procura entre as cinco).
func _ripe_tree() -> StringName:
	for id in MangoHarvest.TREES:
		if GameState.mango.can_harvest(id, GameState.day, int(GameClock.model.minutes)):
			return id
	return &""

func _teleport_next_to(id: StringName) -> void:
	street.player.global_position = MangoHarvest.TREES[id] + Vector2(0, 10)

func test_as_cinco_copas_do_cenario_foram_achadas_e_os_icones_flutuantes_sairam():
	for id in MangoHarvest.TREES:
		assert_not_null(ctl.crown(id), "copa de %s" % id)
		assert_eq(ctl.crown(id).texture.get_size(), Vector2(32, 48))
	assert_false("fruits" in ctl, "as frutinhas flutuantes antigas não existem mais")
	assert_eq(MangoController.TEX_CANOPY.size(), 3)
	for k in MangoController.TEX_CANOPY:
		assert_eq(MangoController.TEX_CANOPY[k].get_size(), Vector2(32, 48))
	assert_eq(MangoController.TEX_BRANCHES.get_size(), Vector2(216, 48))
	assert_eq(MangoController.TEX_ARM.get_size(), Vector2(144, 32))
	assert_eq(MangoController.TEX_FALLING.get_size(), Vector2(144, 32))

func test_copa_verde_madura_e_vazia_seguem_o_estado_de_cada_arvore():
	GameClock.model.minutes = 9.0 * 60.0
	var seen := {}
	for id in MangoHarvest.TREES:
		var st := GameState.mango.state(id, GameState.day, 9 * 60)
		var want: StringName = &"vazia" if st == MangoHarvest.STATE_EMPTY else (&"verde" if st == MangoHarvest.STATE_GREEN else &"madura")
		assert_eq(ctl.canopy_for(id), want, String(id))
		seen[want] = true
	ctl._process(0.1)
	for id in MangoHarvest.TREES:
		assert_eq(ctl.crown(id).texture, MangoController.TEX_CANOPY[ctl.canopy_for(id)])
	assert_gte(seen.size(), 2, "há mais de um estado no dia")

func test_icones_novos_da_manga_verde_e_madura_na_mochila():
	assert_eq(ItemDB.find(&"manga").icon.get_size(), Vector2(16, 16))
	var a := ItemDB.find(&"manga").icon.get_image()
	var b: Image = (load("res://assets/fx/varal/fx_manga_madura.png") as Texture2D).get_image()
	assert_eq(a.get_data(), b.get_data(), "é o ícone do Codex")
	assert_eq(load("res://assets/items/item_manga_verde.png").get_image().get_data(), load("res://assets/fx/varal/fx_manga_verde.png").get_image().get_data())

func test_gesto_completo_so_da_a_manga_no_fim_e_uma_vez():
	var id := _ripe_tree()
	assert_ne(id, &"", "alguma mangueira madura ao meio-dia")
	_teleport_next_to(id)
	var before_crown := ctl.crown(id).texture
	var sfx: Array = []
	EventBus.sfx_requested.connect(func(s): sfx.append(s))
	EventBus.interaction_performed.emit(id)
	await wait_physics_frames(1)
	assert_true(ctl.harvesting)
	assert_eq(street.player.facing, Vector2.UP, "de frente para a árvore")
	assert_eq(GameState.inventory.count(&"manga"), 0, "ainda não: só depois do gesto")
	assert_false(ctl.crown(id).visible, "os galhos tomam o lugar da copa")
	var layers := street.get_children().filter(func(n): return n.has_meta(&"colheita"))
	assert_eq(layers.size(), 3, "galhos, braço e manga caindo")
	# repetir o gesto durante a animação não faz nada
	EventBus.interaction_performed.emit(id)
	EventBus.interaction_performed.emit(id)
	await _wait_harvest()
	assert_false(ctl.harvesting)
	assert_eq(GameState.inventory.count(&"manga"), 1, "uma só, mesmo apertando várias vezes")
	assert_true(&"sfx_manga" in sfx)
	assert_eq(sfx.count(&"sfx_manga"), 1)
	assert_eq(ctl.crown(id).texture, MangoController.TEX_CANOPY[&"vazia"], "depois da colheita a copa fica vazia")
	assert_true(ctl.crown(id).visible)
	assert_ne(ctl.crown(id).texture, before_crown)
	assert_eq(street.get_children().filter(func(n): return n.has_meta(&"colheita")).size(), 0, "as camadas do gesto somem")
	assert_eq(street.player.visual.position, Vector2.ZERO, "a criança volta ao chão")
	assert_false(GameState.mango.can_harvest(id, GameState.day, int(GameClock.model.minutes)))

func test_pulinho_segue_a_tabela_e_a_manga_cai_na_mao():
	var saved_scale := GameSettings.cutscene_time_scale
	GameSettings.cutscene_time_scale = 1.0               # tempo real: dá para amostrar o pulo quadro a quadro
	assert_eq(MangoController.JUMP, [0, 2, 5, 3, 1, 0])
	assert_eq(MangoController.FRAMES, 6)
	assert_eq(MangoController.FPS, 9.0)
	var id := _ripe_tree()
	_teleport_next_to(id)
	var seen: Array = []
	EventBus.interaction_performed.emit(id)
	for i in 120:
		if not ctl.harvesting:
			break
		seen.append(street.player.visual.position.y)
		await wait_physics_frames(1)
	var lowest := 0.0
	for y in seen:
		lowest = minf(lowest, y)
	assert_eq(lowest, -5.0, "o ponto mais alto do pulo")
	GameSettings.cutscene_time_scale = saved_scale

func test_tentar_de_novo_no_mesmo_dia_avisa_e_nao_da_outra():
	var id := _ripe_tree()
	_teleport_next_to(id)
	EventBus.interaction_performed.emit(id)
	await _wait_harvest()
	EventBus.dialog_finished.emit()
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(id)
	await wait_physics_frames(2)
	assert_eq(GameState.inventory.count(&"manga"), 1)
	assert_false(ctl.harvesting)
	assert_string_contains(heard[0][0], "já deu a manga de hoje")

func test_fruta_verde_e_arvore_vazia_nao_tocam_o_gesto():
	GameClock.model.minutes = 9.0 * 60.0
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	for id in MangoHarvest.TREES:
		var st := GameState.mango.state(id, GameState.day, 9 * 60)
		if st != MangoHarvest.STATE_RIPE:
			EventBus.interaction_performed.emit(id)
			EventBus.dialog_finished.emit()
			assert_false(ctl.harvesting, "%s não colhe" % id)
	assert_eq(GameState.inventory.count(&"manga"), 0)
	assert_gt(heard.size(), 0)

func test_mochila_cheia_avisa_sem_gesto_e_sem_gastar_a_colheita_do_dia():
	var id := _ripe_tree()
	# enche os 12 espaços com itens diferentes
	var fillers: Array[StringName] = [&"pedra", &"gude", &"disco", &"bala", &"prego", &"chiclete", &"pirulito", &"pacoca", &"picole", &"geladinho", &"salgadinho", &"figurinha"]
	for f in fillers:
		GameState.inventory.add(f)
	assert_false(GameState.inventory.can_fit({&"manga": 1}, {}))
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(id)
	await wait_physics_frames(2)
	assert_false(ctl.harvesting)
	assert_string_contains(heard[0][0], "cheia")
	assert_true(GameState.mango.can_harvest(id, GameState.day, int(GameClock.model.minutes)), "a manga continua lá")
	# abre espaço e tenta de novo
	GameState.inventory.remove(&"pedra")
	EventBus.dialog_finished.emit()
	_teleport_next_to(id)
	EventBus.interaction_performed.emit(id)
	await _wait_harvest()
	assert_eq(GameState.inventory.count(&"manga"), 1)

func test_manga_acumula_na_mochila_e_da_energia():
	var got := 0
	for id in MangoHarvest.TREES:
		if GameState.mango.can_harvest(id, GameState.day, int(GameClock.model.minutes)):
			_teleport_next_to(id)
			EventBus.interaction_performed.emit(id)
			await _wait_harvest()
			EventBus.dialog_finished.emit()
			got += 1
	assert_gte(got, 2)
	assert_eq(GameState.inventory.count(&"manga"), got)
	GameState.energy.value = 10.0
	assert_true(Consumables.use(&"manga", GameState.inventory, GameState.energy, GameState.BALANCE)["ok"])
	assert_eq(GameState.inventory.count(&"manga"), got - 1)

func test_dia_novo_no_meio_do_gesto_desfaz_tudo_sem_dar_manga():
	var id := _ripe_tree()
	_teleport_next_to(id)
	EventBus.interaction_performed.emit(id)
	await wait_physics_frames(1)
	assert_true(ctl.harvesting)
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(ctl.harvesting)
	assert_eq(GameState.inventory.count(&"manga"), 0)
	assert_eq(street.get_children().filter(func(n): return n.has_meta(&"colheita")).size(), 0)
	assert_true(ctl.crown(id).visible)
	assert_eq(street.player.visual.position, Vector2.ZERO)

func test_colheita_e_o_estado_das_copas_persistem_no_save_e_no_dia_seguinte():
	var id := _ripe_tree()
	_teleport_next_to(id)
	EventBus.interaction_performed.emit(id)
	await _wait_harvest()
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	var day := GameState.day
	var minutes := int(GameClock.model.minutes)
	GameState.start_new_game()
	GameState.import_progress(data)
	assert_false(GameState.mango.can_harvest(id, day, minutes), "a colheita do dia continua gasta")
	assert_eq(GameState.inventory.count(&"manga"), 1)
	GameState.start_new_day()
	GameClock.model.minutes = 20.0 * 60.0
	ctl._process(0.1)
	var tomorrow := GameState.mango.state(id, GameState.day, 20 * 60)
	if tomorrow == MangoHarvest.STATE_RIPE:
		assert_eq(ctl.crown(id).texture, MangoController.TEX_CANOPY[&"madura"], "amanhã tem de novo")

func test_braco_usa_o_tom_de_pele_da_crianca_escolhida_menino_e_menina():
	var boy := PlayerLook.legacy()
	GameState.look = boy
	var arm_boy := ctl.arm_texture().get_image()
	var girl := PlayerLook.starter()               # Tom 3
	GameState.look = girl
	var arm_girl := ctl.arm_texture().get_image()
	var boy_skin := boy.skin_ramp()[1].to_html(false).to_upper()
	var girl_skin := girl.skin_ramp()[1].to_html(false).to_upper()
	assert_ne(boy_skin, girl_skin)
	var boy_colors := {}
	var girl_colors := {}
	for y in 32:
		for x in 144:
			var a := arm_boy.get_pixel(x, y)
			var b := arm_girl.get_pixel(x, y)
			if a.a > 0.0:
				boy_colors[a.to_html(false).to_upper()] = true
			if b.a > 0.0:
				girl_colors[b.to_html(false).to_upper()] = true
	assert_true(boy_colors.has(boy_skin), "braço do menino")
	assert_true(girl_colors.has(girl_skin), "braço da menina")
	assert_false(girl_colors.has("EFA979") and girl_skin != "EFA979", "a pele da arte foi trocada")
	assert_ne(arm_boy.get_data(), arm_girl.get_data())
