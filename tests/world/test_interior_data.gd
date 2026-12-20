extends GutTest
## Dados das salas (gerados da arte do Codex) e textos provisórios.

var room: InteriorData

func before_each():
	room = InteriorData.for_area(&"casa")

func test_molde_da_sala_do_contrato_do_codex():
	assert_eq(room.size, Vector2i(352, 192))
	assert_eq(room.offset, Vector2(64, 40))
	assert_eq(room.spawn, Vector2(176, 167))
	assert_eq(room.exit_rect, Rect2(160, 184, 32, 8))
	assert_eq(room.floor_rect, Rect2(6, 48, 340, 136))

func test_grade_de_22_por_12_tiles_existentes_no_tileset():
	assert_eq(room.grid.size(), 12)
	var names := TileNames.index(load(room.tileset_path), 0)
	for row in room.grid:
		assert_eq(row.size(), 22)
		for id in row:
			assert_true(names.has(str(int(id))), "tile %s" % id)

func test_dez_objetos_e_dois_personagens():
	var props := room.props.filter(func(p): return p.kind == "prop")
	var npcs := room.props.filter(func(p): return p.kind == "npc")
	assert_eq(props.size(), 10)
	assert_eq(npcs.size(), 2)
	for n in npcs:
		assert_eq(n.frame, Vector2i(24, 40))

func test_objetos_tem_base_footprint_dentro_do_canvas():
	for p in room.props:
		if p.kind != "prop":
			continue
		var f: Rect2 = p.footprint
		var c: Vector2i = p.canvas
		assert_true(f.position.x >= 0 and f.position.y >= 0 and f.end.x <= c.x and f.end.y <= c.y, "footprint de %s" % p.id)
		assert_true(FileAccess.file_exists(p.asset), p.asset)

func test_propostas_de_interacao_ficam_logo_abaixo_da_base():
	var com_interacao := 0
	for p in room.props:
		if p.interaction_id == &"":
			continue
		com_interacao += 1
		var r: Rect2 = p.interaction_rect
		assert_eq(r.position.y, p.base.y, "começa na base de %s" % p.id)
		assert_eq(r.get_center().x, p.base.x, "centrada no objeto %s" % p.id)
	assert_eq(com_interacao, 7)

func test_todo_ponto_de_interacao_da_casa_tem_texto():
	for p in room.props:
		if p.interaction_id != &"":
			assert_ne(InteriorTexts.prompt(&"casa", p.interaction_id), "", "sem texto para %s" % p.interaction_id)

func test_conversas_da_mae_e_da_avo_tem_falas():
	assert_gt(InteriorTexts.pools(&"casa", &"mae").size(), 1)
	assert_gt(InteriorTexts.pools(&"casa", &"avo").size(), 1)
	assert_true(InteriorTexts.is_dynamic(&"casa", &"radio_relogio"))
	assert_true(InteriorTexts.is_talk(&"casa", &"avo"))
	assert_false(InteriorTexts.is_talk(&"casa", &"tv"))

func test_sala_inexistente_da_erro_e_nulo():
	assert_null(InteriorData.for_area(&"nao_existe"))
	assert_push_error("Sala não encontrada")

func test_textos_ausentes_voltam_vazios():
	assert_eq(InteriorTexts.for_area(&"nao_existe"), {})
	assert_eq(InteriorTexts.prompt(&"nao_existe", &"x"), "")
