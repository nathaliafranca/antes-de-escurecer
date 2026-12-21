extends GutTest
## O cenário da rua dentro do jogo: camadas, ordenação, colisão, sombras e as mecânicas preservadas.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var data: Dictionary

func before_each():
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	data = StreetScenery.load_data()
	GameState.summons_schedule.clear()
	street.get_node("AreaManager").fade_seconds = 0.0
	await wait_physics_frames(2)

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func _sprite(id: String) -> Sprite2D:
	return street.get_node(id)

func _free_at(feet: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 6)
	query.shape = box
	query.transform = Transform2D(0.0, feet + Vector2(0, -3))
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return street.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_until(cond: Callable, max_frames: int = 150) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

# --- camadas e ordenação ---

func test_a_rua_e_y_sort_e_o_jogador_e_irmao_das_entidades():
	assert_true(street.y_sort_enabled)
	for id in ["bld_casa_familia_0", "prop_orelhao_0", "veg_arvore_grande_0", "prop_poste_concreto_0"]:
		assert_eq(_sprite(id).get_parent(), player.get_parent(), "%s no mesmo y-sort do jogador" % id)

func test_camadas_decalques_embaixo_e_aereos_em_cima_do_jogador():
	var decals: Node2D = street.get_node("Decals")
	var overhead: Node2D = street.get_node("Overhead")
	assert_eq(decals.get_child_count(), 40)
	assert_eq(overhead.get_child_count(), 5 + 11, "fios e pipas + as 11 copas")
	assert_lt(decals.z_index, player.z_index)
	assert_gt(overhead.z_index, player.z_index)
	assert_lt(street.ground.z_index if street.ground.z_index != 0 else decals.z_index - 1, decals.z_index + 1)

func test_decalques_logo_acima_do_piso():
	assert_eq(street.get_node("Decals").get_index(), street.ground.get_index() + 1)

func test_quem_esta_atras_da_construcao_tem_y_menor_e_fica_escondido_por_ela():
	var casa := _sprite("bld_casa_familia_0")
	player.position = Vector2(150, 100)
	assert_lt(player.position.y, casa.position.y, "atrás: y menor que a base do prédio")
	player.position = Vector2(136, 152)
	assert_gt(player.position.y, casa.position.y, "na frente: y maior que a base")

func test_telhado_acompanha_a_construcao():
	var casa := _sprite("bld_casa_familia_0")
	var names: Array = []
	for c in casa.get_children():
		names.append(String(c.name))
	assert_true("prop_caixa_agua_0" in names)
	assert_true("prop_antena_tv_0" in names)
	var caixa: Sprite2D = casa.get_node("prop_caixa_agua_0")
	assert_eq(caixa.position + casa.position, Vector2(190, 56), "base global do layout")

func test_os_tres_predios_nao_ficam_mais_como_tiles():
	assert_null(street.structures.get_cell_tile_data(Vector2i(8, 5)))
	assert_eq(street.structures.get_used_cells().size(), 140, "só a mata da borda")

# --- colisão ---

func test_cada_footprint_vira_uma_colisao_do_tamanho_certo():
	var n := 0
	for o in data.objects:
		if o.layer != "entities" or o.footprint == null:
			continue
		n += 1
		var body: StaticBody2D = _sprite(o.id).get_node("Body")
		var shape := (body.get_child(0) as CollisionShape2D).shape as RectangleShape2D
		assert_eq(shape.size, Vector2(o.footprint.w, o.footprint.h), o.id)
	assert_gt(n, 15)

func test_predio_so_segura_os_32px_de_baixo_dentro_do_piso_da_frente():
	var casa := _sprite("bld_casa_familia_0")
	var shape := ((casa.get_node("Body") as StaticBody2D).get_child(0) as CollisionShape2D)
	var world_rect := Rect2(casa.position + shape.position - (shape.shape as RectangleShape2D).size / 2.0,
			(shape.shape as RectangleShape2D).size)
	assert_eq(world_rect, Rect2(64, 112, 160, 32))

func test_passa_pelo_fundo_das_construcoes():
	for p in [Vector2(100, 100), Vector2(150, 100), Vector2(200, 100), Vector2(350, 100), Vector2(450, 100), Vector2(640, 100)]:
		assert_true(_free_at(p), "livre atrás do prédio em %s" % p)

func test_o_predio_continua_segurando_pela_frente():
	assert_false(_free_at(Vector2(136, 140)), "dentro do footprint da casa")
	assert_true(_free_at(Vector2(136, 152)), "na calçada, em frente à porta")

func test_aereos_e_decalques_nao_tem_colisao():
	for layer in ["Overhead", "Decals"]:
		assert_eq(street.get_node(layer).find_children("*", "CollisionObject2D", true, false).size(), 0, layer)

func test_orelhao_e_solido_mas_da_para_passar_por_baixo_na_calcada():
	player.speed = 200.0
	player.position = Vector2(230, 148)             # pés no alto da calçada: o orelhão (y 144 a 150) segura
	Input.action_press("move_right")
	await wait_physics_frames(40)
	Input.action_release("move_right")
	assert_lt(player.position.x, 260.0, "o orelhão segura por cima")
	player.position = Vector2(230, 158)             # pela parte de baixo da calçada
	Input.action_press("move_right")
	await wait_physics_frames(40)
	Input.action_release("move_right")
	assert_gt(player.position.x, 280.0, "passa por baixo")

func test_varal_so_segura_nos_dois_suportes_e_deixa_passar_entre_eles():
	var varal := _sprite("prop_varal_0")
	var body: StaticBody2D = varal.get_node("Body")
	assert_eq(body.get_child_count(), 2, "dois suportes")
	for shape in body.get_children():
		assert_eq((shape.shape as RectangleShape2D).size, Vector2(3, 4))
	assert_false(_free_at(Vector2(346.5, 348)), "no suporte da esquerda")
	assert_true(_free_at(Vector2(380, 348)), "entre os suportes")

func test_copas_das_arvores_ficam_acima_do_jogador_e_o_tronco_e_pequeno():
	var arvore := _sprite("veg_arvore_grande_0")
	var shape := ((arvore.get_node("Body") as StaticBody2D).get_child(0) as CollisionShape2D).shape as RectangleShape2D
	assert_eq(shape.size, Vector2(8, 6), "só o tronco")
	assert_not_null(street.get_node("Overhead").get_node_or_null("veg_arvore_grande_0_copa"))
	var base: Vector2 = arvore.position
	assert_true(_free_at(base + Vector2(-14, -10)), "dá para andar sob a copa, ao lado do tronco")

# --- sombras ---

func test_jogador_tem_sombra_pequena_a_35_por_cento_no_pe():
	var shadow: Sprite2D = player.get_node("Shadow")
	assert_eq(shadow.texture, load("res://assets/fx/fx_shadow_s.png"))
	assert_eq(shadow.position, Vector2.ZERO)
	assert_true(shadow.centered)
	assert_almost_eq(shadow.modulate.a, 0.35, 0.001)
	assert_eq(player.get_child(0), shadow, "a sombra é desenhada antes do personagem")

func test_objetos_tem_a_sombra_do_tamanho_pedido_atras_deles():
	var expect := {"prop_poste_concreto_0": "fx_shadow_l", "veg_arvore_grande_0": "fx_shadow_l",
			"prop_orelhao_0": "fx_shadow_m", "prop_lixeira_0": "fx_shadow_m", "prop_cadeira_plastica_0": "fx_shadow_m"}
	for id in expect:
		var shadow: Sprite2D = _sprite(id).get_node("Shadow")
		assert_eq(shadow.texture, load("res://assets/fx/%s.png" % expect[id]), id)
		assert_true(shadow.show_behind_parent, id)
		assert_true(shadow.centered)
		assert_almost_eq(shadow.modulate.a, 0.35, 0.001)
		assert_eq(shadow.position, Vector2.ZERO, "origem central, no pé do objeto")
	assert_null(_sprite("bld_casa_familia_0").get_node_or_null("Shadow"))

func test_filtro_nearest_em_todos_os_sprites_do_cenario():
	for n in street.scenery_nodes:
		for s in n.find_children("*", "Sprite2D", true, false):
			assert_eq(s.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST, String(s.name))

# --- interações e mecânicas preservadas ---

func test_interagiveis_continuam_no_centro_indicado_e_sem_retangulo_provisorio():
	for obj in data.objects:
		if obj.symbol == null:
			continue
		var it: Interactable = street.interactables[obj.symbol]
		assert_eq(it.position, Vector2(obj.interaction_center[0], obj.interaction_center[1]), obj.symbol)
		for c in it.get_children():
			assert_false(c is ColorRect, "sem retângulo provisório em %s" % obj.symbol)
	assert_eq(street.interactables.size(), 7)

func test_prego_some_do_mapa_com_a_coleta_e_nao_volta_depois_de_entrar_em_casa():
	var nail := _sprite("prop_prego_chao_0")
	assert_not_null(nail)
	street.interactables["1"].interact(player)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(nail), "o sprite do prego some junto com a coleta")
	assert_eq(GameState.inventory.count(&"prego"), 1)
	EventBus.dialog_finished.emit()
	player.position = street.interactables["c"].position
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return street.get_node("AreaManager").current == &"casa" and not street.get_node("AreaManager").busy)
	street.get_node("AreaManager").return_to_street()
	await _wait_until(func(): return street.get_node("AreaManager").current == &"rua" and not street.get_node("AreaManager").busy)
	assert_null(street.get_node_or_null("prop_prego_chao_0"), "continua sem o prego")

func test_entrar_numa_sala_guarda_todo_o_cenario_e_voltar_restaura():
	var before := street.scenery_nodes.size()
	assert_gt(before, 30)
	player.position = street.interactables["c"].position
	await wait_physics_frames(3)
	await _press_interact()
	var manager: AreaManager = street.get_node("AreaManager")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	for n in ["Decals", "Overhead", "bld_casa_familia_0", "veg_arvore_grande_0", "prop_poste_concreto_0", "Ground", "Objects"]:
		assert_null(street.get_node_or_null(n), "%s fora da árvore dentro da sala" % n)
	EventBus.dialog_finished.emit()
	manager.return_to_street()
	await _wait_until(func(): return manager.current == &"rua" and not manager.busy)
	for n in ["Decals", "Overhead", "bld_casa_familia_0", "veg_arvore_grande_0", "prop_poste_concreto_0", "Ground", "Objects"]:
		assert_not_null(street.get_node_or_null(n), "%s de volta" % n)
	assert_eq(street.detachable_nodes().size(), before + 3, "mesmos nós de antes (+ chão, estruturas e objetos)")
	assert_true(street.y_sort_enabled)

func test_cadeira_do_cenario_inicia_a_cena_de_sentar():
	GameState.chinelo.on_walked(1000.0)
	EventBus.dialog_finished.emit()
	GameState.inventory.add(&"prego")
	var chair: Interactable = street.interactables["e"]
	assert_eq(chair.data.id, &"cadeira")
	player.position = Vector2(88, 158)
	await wait_physics_frames(3)
	assert_eq(player.get_node("InteractionDetector").target, chair)
	chair.interact(player)
	await wait_physics_frames(2)
	assert_true(street.get_node("ChairSequence").active, "a cadeira agora começa a cena")
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN, "o conserto não é mais imediato")
	street.get_node("ChairSequence").cancel()

func test_jogador_anda_pela_calcada_em_frente_as_tres_casas():
	player.speed = 120.0
	player.position = Vector2(20, 158)             # faixa de baixo da calçada (a cadeira e o orelhão ocupam a de cima)
	Input.action_press("move_right")
	await wait_physics_frames(90)
	Input.action_release("move_right")
	assert_gt(player.position.x, 150.0, "andou pela calçada passando em frente à casa")
