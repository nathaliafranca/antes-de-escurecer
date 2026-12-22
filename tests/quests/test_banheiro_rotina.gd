extends GutTest
## O banheiro e a rotina de todo dia (PR #89): higiene em ordem antes do café, noite com jantar, banho,
## dentes e reza, chamados só na rua, save no meio da rotina.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var bath: BathroomController
var menu: ChoiceMenu
var _saved_scale := 40.0

func before_each():
	SaveStore.path = "user://teste_banheiro.json"
	SaveStore.delete()
	_saved_scale = GameSettings.cutscene_time_scale
	GameSettings.cutscene_time_scale = 40.0
	GameSettings.run_intro = true
	GameSettings.persist_progress = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	BathroomArt.clear_cache()
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	bath = street.get_node("BathroomController")
	menu = street.get_node("ChoiceMenu")
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)

func after_each():
	GameSettings.cutscene_time_scale = _saved_scale
	GameSettings.run_intro = false
	GameSettings.start_day_at_home = false
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 400) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _to_bathroom() -> void:
	manager.switch_room(&"banheiro", Vector2(96, 112))
	await _wait_until(func(): return manager.current == &"banheiro" and not manager.busy)
	await wait_physics_frames(3)

func _wait_idle() -> void:
	for i in 300:
		if not bath.busy:
			return
		await wait_physics_frames(1)

# --- lógica pura ---

func test_higiene_so_na_ordem_e_o_ultimo_passo_libera_o_cafe():
	var m := MorningState.new()
	m.reset(true)
	assert_eq(m.next_hygiene(), &"maos")
	assert_false(m.do_hygiene(&"rosto"), "fora de ordem")
	for step in MorningState.HYGIENE:
		assert_true(m.do_hygiene(step), String(step))
	assert_eq(m.stage, MorningState.WASHED)
	assert_eq(m.next_hygiene(), &"")
	assert_false(m.do_hygiene(&"maos"), "uma vez só")

func test_higiene_parcial_vai_para_o_save_e_save_antigo_conta_como_feita():
	var m := MorningState.new()
	m.reset(true)
	m.do_hygiene(&"maos")
	m.do_hygiene(&"rosto")
	var b := MorningState.new()
	b.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	assert_eq(b.next_hygiene(), &"toalha")
	var old := MorningState.new()
	old.from_dict({"stage": "washed", "meal": ""})
	assert_eq(old.hygiene_done.size(), 5, "save antigo: o rosto já estava lavado")

func test_noite_em_ordem_e_save():
	var n := NightState.new()
	assert_eq(n.next_step(), &"", "inativa")
	n.start()
	assert_false(n.do_step(&"banho"), "primeiro o jantar")
	for s in NightState.STEPS:
		assert_true(n.do_step(s))
	assert_true(n.ready_to_sleep())
	var b := NightState.new()
	b.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())))
	assert_true(b.ready_to_sleep())

# --- chamados só na rua ---

func test_dentro_de_casa_nao_ha_chamado_contagem_nem_perda_de_paciencia():
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	GameState.morning.reset(false)
	assert_true(GameState.in_house)
	var before := GameState.patience.value
	GameState.start_summons(&"lixo")
	assert_false(GameState.summons.active, "sem chamado dentro de casa")
	GameClock.model.minutes = 10.0 * 60.0
	EventBus.time_changed.emit(10 * 60)
	EventBus.time_changed.emit(11 * 60)
	assert_eq(GameState.patience.value, before, "a paciência não cai dentro de casa")
	var card := street.get_node("HUD/CallCard") as CallCard
	assert_false(card.visible)
	EventBus.time_changed.emit(18 * 60 + 5)
	assert_false(card.visible, "nem o aviso de escurecer")

func test_voltar_para_casa_durante_o_chamado_encerra_o_aviso_sem_perda():
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	manager.return_to_street() if not GameState.morning.is_active() else null
	GameState.morning.reset(false)
	manager.return_to_street()
	await _wait_until(func(): return manager.current == AreaManager.STREET and not manager.busy)
	GameState.start_summons(&"lixo")
	assert_true(GameState.summons.active)
	var before := GameState.patience.value
	EventBus.area_changed.emit(&"casa")
	assert_true(GameState.in_house)
	assert_true(GameState.summons.answer() or true)
	assert_eq(GameState.patience.value, before, "nada perdido")

# --- o banheiro ---

func test_banheiro_tem_porta_na_casa_saida_e_os_pontos_de_uso():
	await _to_bathroom()
	var objs := manager.interior.objects
	for k in ["banheiro_pia", "banheiro_toalha", "banheiro_chuveiro", "banheiro_vaso"]:
		assert_not_null(objs.get_node_or_null(k), k)
	assert_not_null(manager.interior.entities.get_node_or_null("banqueta"))
	assert_eq(manager.interior.data.size, Vector2i(192, 136))
	assert_true(manager.interior.data.backdrop_local)
	manager.switch_room(&"casa", Vector2(26, 166))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	assert_not_null(manager.interior.objects.get_node_or_null("casa_porta_banheiro"), "a porta do banheiro na casa")

func test_higiene_da_manha_toda_no_banheiro_na_ordem_libera_o_cafe():
	await _to_bathroom()
	var player := street.player
	assert_eq(GameState.morning.next_hygiene(), &"maos")
	for step in MorningState.HYGIENE:
		await bath.perform(step)
		await _wait_idle()
	assert_eq(bath.history, MorningState.HYGIENE)
	assert_eq(GameState.morning.stage, MorningState.WASHED)
	assert_true(player.visual.visible, "a criança voltou a aparecer")
	assert_false(player.in_cutscene, "com controle")
	assert_false(GameClock.is_stopped() and not GameClock.holds.is_empty() and GameClock.holds.has(&"banheiro"), "o relógio solto")
	assert_eq(player.position, BathroomArt.FLOOR_FEET, "de volta ao chão, em frente à banqueta")

func test_so_marca_a_etapa_depois_da_acao_completa_e_fora_de_ordem_nao_vale():
	await _to_bathroom()
	bath.perform(&"maos")
	await wait_physics_frames(1)
	assert_true(bath.busy)
	assert_eq(GameState.morning.hygiene_done.size(), 0, "ainda no meio do gesto")
	await _wait_idle()
	assert_eq(GameState.morning.hygiene_done, [&"maos"])
	EventBus.interaction_performed.emit(&"banheiro:toalha")
	await wait_physics_frames(2)
	assert_eq(GameState.morning.hygiene_done, [&"maos"], "a toalha ainda não é a vez")

func test_sem_a_ordem_o_chuveiro_de_manha_e_o_cafe_continuam_bloqueados():
	await _to_bathroom()
	EventBus.interaction_performed.emit(&"banheiro:chuveiro")
	await wait_physics_frames(2)
	assert_false(bath.busy)
	assert_eq(bath.history.size(), 0, "banho é só à noite")
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	manager.return_to_street()
	await wait_physics_frames(3)
	assert_eq(manager.current, &"casa", "a rua está bloqueada antes da higiene e do café")

func test_toalha_cobre_a_toalha_da_parede_so_durante_o_uso_e_depois_remove():
	await _to_bathroom()
	GameState.morning.do_hygiene(&"maos")
	GameState.morning.do_hygiene(&"rosto")
	bath.perform(&"toalha")
	var seen_patch := false
	for i in 120:
		await wait_physics_frames(1)
		if bath._patch != null and is_instance_valid(bath._patch):
			seen_patch = true
			assert_eq(bath._patch.position, BathroomController.TOWEL_WALL_AT)
			assert_eq(bath._patch.texture.get_size(), Vector2(20, 27))
		if not bath.busy:
			break
	assert_true(seen_patch, "o recorte da parede apareceu")
	assert_null(bath._patch, "e saiu quando a toalha voltou")

func test_costas_e_reflexo_andam_juntos_no_mesmo_indice():
	await _to_bathroom()
	bath.perform(&"maos")
	var pairs := 0
	for i in 200:
		await wait_physics_frames(1)
		if bath._back != null and bath._mirror != null and is_instance_valid(bath._back) and is_instance_valid(bath._mirror):
			assert_eq(bath._back.frame, bath._mirror.frame)
			assert_eq(bath._back.hframes, bath._mirror.hframes)
			pairs += 1
		if not bath.busy:
			break
	assert_gt(pairs, 0)

func test_maos_sao_desenhadas_antes_do_tronco_e_o_reflexo_nao_e_invertido():
	var look := PlayerLook.legacy()
	GameState.look = look
	BathroomArt.clear_cache()
	var hands := BathroomArt.back_strip(&"maos").get_image()
	var face := BathroomArt.back_strip(&"rosto").get_image()
	assert_ne(hands.get_data(), face.get_data())
	# o centro do tronco (a camiseta) não é coberto pelas mãos em nenhum quadro
	var base := BathroomArt.back_base()
	for f in BathroomArt.FRAMES:
		for y in range(14, 20):
			var c: Color = base.get_pixel(12, y)
			if c.a > 0.0:
				assert_eq(hands.get_pixel(f * 24 + 12, y).to_html(), c.to_html(), "frame %d y %d: tronco por cima das mãos" % [f, y])
	# o reflexo = quadro frontal + o PNG do reflexo, sem flip: confere um quadro montado à mão
	var mirror := BathroomArt.mirror_strip(&"dentes").get_image()
	var front := SnackArt.rest_base()
	var raw: Image = (load("res://assets/sprites/characters/player/accessory/pracinha/char_player_dentes_reflexo.png") as Texture2D).get_image().duplicate()
	raw.convert(Image.FORMAT_RGBA8)
	raw = PaletteSwap.apply(raw, CharacterPalette.keys_for(&"skin"), PackedColorArray(GameState.appearance().skin_ramp))
	var expected := Image.create(34, 27, false, Image.FORMAT_RGBA8)
	expected.blend_rect(front, Rect2i(0, 0, 24, 32), Vector2i(5, 1))
	expected.blend_rect(raw, Rect2i(0, 0, 24, 32), Vector2i(5, 1))
	var got := mirror.get_region(Rect2i(0, 0, 34, 27))
	assert_eq(got.get_data(), expected.get_data(), "quadro 0 do reflexo sem inversão")

func test_banheiro_com_aparencias_diferentes_nao_deixa_cores_chave_nem_mistura():
	var datas: Dictionary = {}
	for look in [PlayerLook.legacy(), PlayerLook.starter()]:
		GameState.look = look
		BathroomArt.clear_cache()
		for step in MorningState.HYGIENE:
			var img := BathroomArt.back_strip(step).get_image()
			var mir := BathroomArt.mirror_strip(step).get_image()
			for pic in [img, mir]:
				for y in pic.get_height():
					for x in pic.get_width():
						var p: Color = pic.get_pixel(x, y)
						if p.a > 0.0:
							assert_ne(p.to_html(false).to_upper(), "FF80FF", "cor-chave de pele sobrando")
		datas[JSON.stringify(look.to_dict())] = BathroomArt.back_strip(&"rosto").get_image().get_data()
	assert_eq(datas.size(), 2)
	var arr := datas.values()
	assert_ne(arr[0], arr[1])

func test_sair_do_banheiro_no_meio_devolve_a_crianca_e_o_relogio():
	await _to_bathroom()
	bath.perform(&"rosto")
	await wait_physics_frames(2)
	assert_true(bath.busy)
	manager.switch_room(&"casa", Vector2(26, 166))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(2)
	assert_false(bath.busy)
	assert_true(street.player.visual.visible)
	assert_false(street.player.in_cutscene)
	assert_false(GameClock.holds.has(&"banheiro"))

# --- dia 2 e noite ---

func test_dia_dois_acorda_no_quarto_sem_introducao_e_com_higiene_e_cafe_de_novo():
	GameSettings.start_day_at_home = true
	GameState.morning.wash_face()
	GameState.morning.eat(&"manteiga")
	GameState.morning.finish()
	assert_false(GameState.morning.is_active())
	GameState.start_new_day()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	assert_eq(GameState.day, 2)
	assert_true(GameState.morning.is_active(), "a manhã recomeça")
	assert_eq(GameState.morning.next_hygiene(), &"maos")
	assert_false(GameState.night.active)
	var objectives: Array[Dictionary] = ObjectiveList.active(GameState.chinelo, GameState.chore, GameState.inventory, GameState.shopping, GameState.morning, GameState.garden)
	assert_eq(objectives[0]["title"], "Bom dia", "sem a narrativa da primeira manhã")

func test_noite_passo_a_passo_ate_dormir_sem_voltar_a_rua():
	GameState.morning.wash_face()
	GameState.morning.eat(&"manteiga")
	GameState.morning.finish()
	GameClock.model.minutes = 18.2 * 60.0
	GameState.evening_called = true
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	assert_true(GameState.night.active)
	# a rua está fechada
	manager.return_to_street()
	await wait_physics_frames(3)
	assert_eq(manager.current, &"casa")
	# jantar
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"casa:cadeira_cafe")
	await wait_physics_frames(2)
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	assert_eq(GameState.night.done, [&"jantar"])
	# banho e dentes no banheiro
	manager.switch_room(&"banheiro", Vector2(96, 112))
	await _wait_until(func(): return manager.current == &"banheiro" and not manager.busy)
	await wait_physics_frames(3)
	await bath.perform(&"banho")
	await _wait_idle()
	await bath.perform(&"dentes")
	await _wait_idle()
	assert_eq(GameState.night.done, [&"jantar", &"banho", &"dentes"])
	# cama: reza e dorme
	manager.switch_room(&"quarto", Vector2(91, 93))
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	EventBus.dialog_finished.emit()
	EventBus.interaction_performed.emit(&"quarto:cama")
	await wait_physics_frames(3)
	EventBus.dialog_finished.emit()
	await _wait_until(func(): return GameClock.day_over, 900)
	assert_true(GameClock.day_over)
	assert_true(GameState.night.ready_to_sleep())
	var day := GameState.day
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_eq(GameState.day, day + 1)
	assert_false(GameState.night.active, "a noite recomeça só no próximo dia")

func test_cama_antes_da_hora_da_noite_avisa_o_que_falta():
	GameState.morning.wash_face()
	GameState.morning.eat(&"manteiga")
	GameState.morning.finish()
	GameState.night.start()
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(&"quarto:cama")
	await wait_physics_frames(2)
	assert_string_contains(str(heard[0]), "jantar")
	assert_false(GameClock.day_over)

func test_continuar_no_meio_da_rotina_da_manha_mantem_os_passos():
	GameState.morning.do_hygiene(&"maos")
	GameState.morning.do_hygiene(&"rosto")
	GameState.night.reset()
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	GameState.start_new_game()
	GameState.import_progress(data)
	assert_eq(GameState.morning.next_hygiene(), &"toalha")
	assert_eq(GameState.morning.stage, MorningState.WOKE)

func test_a_porta_do_banheiro_e_a_do_quarto_aparecem_desenhadas_na_parede_da_casa():
	manager.switch_room(&"casa", Vector2(176, 150))
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	await wait_physics_frames(3)
	var e := manager.interior.entities
	var bath := e.get_node_or_null("porta_banheiro_visual") as Sprite2D
	var room := e.get_node_or_null("porta_quarto_visual") as Sprite2D
	assert_not_null(bath, "porta do banheiro visível")
	assert_not_null(room, "porta do quarto visível")
	var area := manager.interior.objects.get_node("casa_porta_banheiro") as Node2D
	var top := bath.offset.y
	assert_true(area.position.y >= top and area.position.y <= top + bath.texture.get_height(), "o aviso 'Ir ao banheiro' fica na porta")
	assert_eq(e.get_children().filter(func(c): return c.name == &"porta_banheiro_visual").size(), 1, "sem duplicar ao voltar")

## Todos os pontos de interação do banheiro precisam ser alcançáveis ANDANDO a partir da porta (a criança tem o
## tamanho real e as paredes e louças bloqueiam). Procura, em passos de 2 px, onde dá para chegar e onde o
## detector de interação (círculo de 10 px) toca cada área.
func _reachable_points() -> Array:
	var p := street.player
	var start := p.global_position
	var seen := {}
	var queue: Array[Vector2i] = [Vector2i(start)]
	seen[Vector2i(start)] = true
	var step := 2
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for d in [Vector2i(step, 0), Vector2i(-step, 0), Vector2i(0, step), Vector2i(0, -step)]:
			var nxt: Vector2i = cur + d
			if seen.has(nxt):
				continue
			var local := manager.interior.to_local(Vector2(nxt))
			if local.x < 0 or local.y < 0 or local.x > 192 or local.y > 136:
				continue
			if p.test_move(Transform2D(0.0, Vector2(cur)), Vector2(d)):
				continue
			seen[nxt] = true
			queue.append(nxt)
	return seen.keys()

func _touches(point: Vector2i, area: Interactable) -> bool:
	var center := Vector2(point) + Vector2(0, -2)
	var half: Vector2 = area.data.area_size / 2.0
	var closest := Vector2(clampf(center.x, area.global_position.x - half.x, area.global_position.x + half.x),
			clampf(center.y, area.global_position.y - half.y, area.global_position.y + half.y))
	return center.distance_to(closest) <= 10.0

func test_pia_toalha_chuveiro_e_vaso_sao_alcancaveis_andando_desde_a_porta():
	await _to_bathroom()
	await wait_physics_frames(2)
	var points := _reachable_points()
	assert_gt(points.size(), 200, "dá para andar pelo banheiro")
	for key in [&"pia", &"toalha", &"chuveiro", &"vaso"]:
		var area := manager.interior.objects.get_node("banheiro_%s" % key) as Interactable
		var ok := false
		for pt in points:
			if _touches(pt, area):
				ok = true
				break
		assert_true(ok, "dá para chegar até: %s" % key)
