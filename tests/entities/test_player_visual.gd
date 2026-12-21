extends GutTest
## Visual do jogador: camadas, cores, quatro direções, pausa e lentidão do chinelo.

const WORLD := preload("res://src/world/test_world.tscn")
const LAYER_ORDER := [&"body", &"footwear", &"outfit", &"eyes", &"hair_front"]
const SKIN := ["EFA979", "D98C61", "98563B", "542F30"]

var world: Node2D
var player: Player
var visual: PlayerVisual

func before_each():
	GameState.start_new_game()
	world = WORLD.instantiate()
	add_child_autofree(world)
	player = world.get_node("Player")
	visual = player.get_node("Visual")
	await wait_physics_frames(2)

func after_each():
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)
	GameState.start_new_game()

func _colors_of(img: Image) -> Dictionary:
	var found := {}
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a > 0.0:
				found[p.to_html(false).to_upper()] = true
	return found

# --- Estrutura ---

func test_camadas_na_ordem_do_contrato_com_o_acessorio_por_ultimo_e_escondido():
	var names: Array = []
	for child in visual.get_children():
		names.append(child.name)
	assert_eq(names, LAYER_ORDER + [&"accessory"])
	assert_false(visual.get_layer(&"accessory").visible, "o acessório só aparece nas cenas")

func test_ancora_no_centro_base_do_frame_24x32():
	for id in LAYER_ORDER:
		var s: Sprite2D = visual.get_layer(id)
		assert_false(s.centered)
		assert_eq(s.offset, Vector2(-12, -32))
		assert_eq(s.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)

func test_colisao_dos_pes_12x6_com_base_em_y_zero():
	var shape: CollisionShape2D = player.get_node("CollisionShape2D")
	assert_eq((shape.shape as RectangleShape2D).size, Vector2(12, 6))
	assert_eq(shape.position.y + 3.0, 0.0, "base do retângulo nos pés (y=0)")

func test_quadro_do_sheet_tem_o_tamanho_do_frame():
	var body: Sprite2D = visual.get_layer(&"body")
	var tex_size := body.texture.get_size()
	assert_eq(tex_size / Vector2(body.hframes, body.vframes), Vector2(24, 32))

# --- Cores ---

func test_pele_cabelo_e_olhos_ganham_as_rampas_e_nao_sobra_cor_chave():
	var keys := {}
	for k in CharacterPalette.SKIN_KEYS + CharacterPalette.HAIR_KEYS + CharacterPalette.EYE_KEYS:
		keys[k.to_html(false).to_upper()] = true
	for id in LAYER_ORDER:
		var s: Sprite2D = visual.get_layer(id)
		for tex in [s.texture]:
			var found := _colors_of(tex.get_image())
			for k in keys:
				assert_false(found.has(k), "camada %s ainda tem a cor-chave %s" % [id, k])
	var body_colors := _colors_of(visual.get_layer(&"body").texture.get_image())
	for c in SKIN:
		assert_true(body_colors.has(c), "pele deveria ter %s" % c)
	var hair := _colors_of(visual.get_layer(&"hair_front").texture.get_image())
	assert_true(hair.has("754035"))
	var eyes := _colors_of(visual.get_layer(&"eyes").texture.get_image())
	assert_true(eyes.has("542F30") or eyes.has("38212B"))

func test_walk_tambem_recebe_as_cores_certas():
	visual.set_pose(true, Vector2.DOWN)
	var body_walk := _colors_of(visual.get_layer(&"body").texture.get_image())
	for c in SKIN:
		assert_true(body_walk.has(c))

# --- Quatro direções ---

func test_parado_mostra_a_linha_de_cada_direcao():
	var expected := {Vector2.DOWN: 0, Vector2.LEFT: 1, Vector2.RIGHT: 2, Vector2.UP: 3}
	for dir in expected:
		visual.set_pose(false, dir)
		for id in LAYER_ORDER:
			var s: Sprite2D = visual.get_layer(id)
			assert_eq(s.frame, expected[dir], "idle %s %s" % [id, dir])
			assert_eq(s.hframes, 1)
			assert_eq(s.vframes, 4)

func test_andando_usa_o_sheet_de_96x128_e_a_linha_da_direcao():
	var expected := {Vector2.DOWN: 0, Vector2.LEFT: 1, Vector2.RIGHT: 2, Vector2.UP: 3}
	for dir in expected:
		visual.set_pose(true, dir)
		for id in LAYER_ORDER:
			var s: Sprite2D = visual.get_layer(id)
			assert_eq(s.frame, expected[dir] * 4, "walk %s %s" % [id, dir])
			assert_eq(s.hframes, 4)
			assert_eq(s.texture.get_size(), Vector2(96, 128))

func test_todas_as_camadas_trocam_de_quadro_juntas():
	visual.set_pose(true, Vector2.RIGHT)
	visual.tick(0.13)
	for id in LAYER_ORDER:
		assert_eq(visual.get_layer(id).frame, 2 * 4 + 1)

func test_comeca_o_passo_sempre_no_quadro_zero():
	visual.set_pose(true, Vector2.RIGHT)
	visual.tick(0.3)
	visual.set_pose(false, Vector2.RIGHT)
	visual.set_pose(true, Vector2.RIGHT)
	assert_eq(visual.get_layer(&"body").frame, 2 * 4)

func test_no_jogo_cada_tecla_vira_a_direcao_certa_e_anda():
	var cases := {"move_down": [Vector2.DOWN, 0], "move_left": [Vector2.LEFT, 1],
			"move_right": [Vector2.RIGHT, 2], "move_up": [Vector2.UP, 3]}
	for action in cases:
		player.position = Vector2(80, 60)
		var start := player.position
		Input.action_press(action)
		await wait_physics_frames(12)
		var dir: Vector2 = cases[action][0]
		var row: int = cases[action][1]
		assert_true(visual.is_walking(), action)
		assert_eq(player.facing, dir, action)
		assert_true(((player.position - start) * dir).length() > 0.0, "%s: andou na direção" % action)
		assert_eq(visual.get_layer(&"body").frame / 4, row, "%s: linha do sheet" % action)
		Input.action_release(action)
		await wait_physics_frames(4)
		assert_false(visual.is_walking(), "%s: parou" % action)
		assert_eq(visual.get_layer(&"body").frame, row, "%s: idle olhando para a mesma direção" % action)

func test_o_passo_anima_enquanto_anda():
	Input.action_press("move_right")
	var seen := {}
	for i in 40:
		await wait_physics_frames(1)
		seen[visual.get_layer(&"body").frame] = true
	assert_gte(seen.size(), 3, "passou por vários quadros do ciclo")

# --- Pausa em diálogo, chinelo e fim do dia ---

func test_durante_o_dialogo_fica_parado_e_a_animacao_congela():
	Input.action_press("move_right")
	await wait_physics_frames(8)
	assert_true(visual.is_walking())
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	await wait_physics_frames(3)
	assert_false(visual.is_walking())
	var frame := visual.get_layer(&"body").frame
	assert_eq(frame, 2, "idle olhando para a direita")
	var pos := player.position
	await wait_physics_frames(20)
	assert_eq(visual.get_layer(&"body").frame, frame)
	assert_eq(player.position, pos)
	assert_true(GameClock.paused, "o relógio continua pausado")
	EventBus.dialog_finished.emit()
	await wait_physics_frames(8)
	assert_true(visual.is_walking(), "volta a andar depois do diálogo")

func test_chinelo_arrebentado_anda_e_anima_mais_devagar():
	player.set_process(false)   # chamo o _process à mão, para medir sem ruído
	GameState.chinelo.reset()
	player.get_node("StateMachine").transition_to(&"Walk")
	player._process(0.0)
	player._process(0.125)
	assert_eq(visual.animator.frame, 1, "chinelo bom: quadro a cada 125 ms")
	visual.animator.reset()
	GameState.chinelo.on_walked(1000.0)
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	player._process(0.125)
	assert_eq(visual.animator.frame, 0, "chinelo quebrado: 60% da velocidade do passo")
	player.move(Vector2.RIGHT)
	assert_almost_eq(player.velocity.length(), player.speed * 0.6, 0.01)

func test_fim_do_dia_deixa_o_personagem_parado_no_idle():
	Input.action_press("move_right")
	await wait_physics_frames(8)
	GameClock.end_day(&"sunset")
	await wait_physics_frames(3)
	assert_false(visual.is_walking())
	assert_eq(visual.get_layer(&"body").frame, 2)
