extends GutTest
## Dados do cenário (gerados do layout.json do Codex) e consistência com o mapa em texto.

var data: Dictionary
var layout: MapLayout

func before_each():
	data = StreetScenery.load_data()
	layout = MapLayout.load_file("res://data/maps/rua_01.txt")

func _objects(layer: String) -> Array:
	return data.objects.filter(func(o): return o.layer == layer)

func _by_asset(asset: String) -> Array:
	return data.objects.filter(func(o): return o.asset == asset)

func test_85_posicionamentos_nas_quatro_camadas_sem_o_varal_de_baixo():
	assert_eq(data.objects.size(), 85)
	assert_eq(_objects("ground").size(), 40)
	assert_eq(_objects("entities").size(), 37)
	assert_eq(_objects("overhead").size(), 5)
	assert_eq(_objects("roof").size(), 3)
	assert_eq([int(data.canvas[0]), int(data.canvas[1])], [768, 384])

func test_ids_sao_unicos():
	var seen := {}
	for o in data.objects:
		assert_false(seen.has(o.id), o.id)
		seen[o.id] = true

func test_tres_construcoes_com_a_base_a_esquerda_e_colisao_nos_32px_de_baixo():
	var expected := {"bld_casa_familia": [Vector2(64, 144), Vector2(160, 96)],
			"bld_mercearia": [Vector2(304, 144), Vector2(192, 96)],
			"bld_casa_vizinho": [Vector2(576, 144), Vector2(128, 96)]}
	for asset in expected:
		var o: Dictionary = _by_asset(asset)[0]
		assert_eq(o.origin, "bottom_left", asset)
		assert_eq(Vector2(o.base[0], o.base[1]), expected[asset][0], asset)
		assert_eq(Vector2(o.canvas[0], o.canvas[1]), expected[asset][1], asset)
		var f: Dictionary = o.footprint
		assert_eq([int(f.x), int(f.y), int(f.w), int(f.h)], [0, 64, int(o.canvas[0]), 32], "só os 32 px de baixo: passa-se pelo fundo")

func test_blocos_de_predio_do_mapa_batem_com_as_construcoes():
	var cells := []
	for c in layout.cells:
		if layout.cells[c] == 3:
			cells.append(c)
	var rects := {}
	for c in cells:
		var key := int(c.x < 14) * 0 + (0 if c.x < 14 else (1 if c.x < 31 else 2))
		var r: Rect2 = rects.get(key, Rect2(Vector2(c) * 16, Vector2.ZERO))
		rects[key] = r.expand(Vector2(c) * 16).expand(Vector2(c + Vector2i.ONE) * 16)
	var buildings: Array = _objects("entities").filter(func(o): return o.origin == "bottom_left")
	assert_eq(buildings.size(), 3)
	for o in buildings:
		var rect := Rect2(Vector2(o.base[0], o.base[1] - o.canvas[1]), Vector2(o.canvas[0], o.canvas[1]))
		assert_true(rects.values().has(rect), "o prédio %s cobre um bloco # do mapa" % o.id)

func test_as_11_arvores_isoladas_do_mapa_viram_arvores_do_cenario():
	var from_map := []
	for c in layout.cells:
		var border: bool = c.x == 0 or c.y == 0 or c.x == layout.size.x - 1 or c.y == layout.size.y - 1
		if layout.cells[c] == 4 and not border:
			from_map.append(c)
	var trees: Array = data.objects.filter(func(o): return o.replace == "placeholder_arvore")
	assert_eq(trees.size(), from_map.size())
	for o in trees:
		var cell := Vector2i(o.cell[0], o.cell[1])
		assert_true(from_map.has(cell), "árvore em célula de árvore do mapa %s" % cell)
		assert_eq(Vector2(o.base[0], o.base[1]), Vector2(cell.x * 16 + 8, (cell.y + 1) * 16), "base no pé da célula")
		assert_not_null(o.overhead, "toda árvore tem copa")
		assert_true(FileAccess.file_exists(o.overhead))

func test_marcadores_batem_com_as_celulas_do_mapa_e_com_os_interagiveis_existentes():
	var marked: Array = data.objects.filter(func(o): return o.symbol != null)
	assert_eq(marked.size(), 7)
	for o in marked:
		var cell := Vector2i.ZERO
		for ob in layout.objects:
			if ob.symbol == o.symbol:
				cell = ob.cell
		assert_eq(Vector2(o.interaction_center[0], o.interaction_center[1]), MapLayout.cell_center(cell), "centro de %s" % o.symbol)
	assert_eq(data.objects.filter(func(o): return o.hide_on_pickup).map(func(o): return o.symbol), ["1"])

func test_texturas_existem_e_tem_o_tamanho_do_canvas():
	for o in data.objects:
		assert_true(FileAccess.file_exists(o.texture), o.texture)
		var tex := load(o.texture) as Texture2D
		assert_eq(tex.get_size(), Vector2(o.canvas[0], o.canvas[1]), "tamanho de %s" % o.asset)

func test_origem_no_centro_cai_em_pixel_inteiro_largura_par():
	for o in data.objects:
		if o.origin == "bottom_center":
			assert_eq(int(o.canvas[0]) % 2, 0, "%s: largura par" % o.asset)

func test_footprints_ficam_dentro_do_canvas():
	for o in data.objects:
		if o.footprint != null:
			var f: Dictionary = o.footprint
			assert_true(f.x >= 0 and f.y >= 0 and f.x + f.w <= o.canvas[0] and f.y + f.h <= o.canvas[1], o.id)

func test_sombras_do_pedido():
	assert_eq(data.shadow_opacity, 0.35)
	assert_eq(data.player_shadow, "fx_shadow_s")
	for asset in ["prop_poste_concreto", "veg_arvore_grande", "veg_goiabeira"]:
		assert_eq(_by_asset(asset)[0].shadow, "fx_shadow_l", asset)
	for asset in ["prop_orelhao", "prop_lixeira", "prop_cadeira_plastica"]:
		assert_eq(_by_asset(asset)[0].shadow, "fx_shadow_m", asset)
	assert_null(_by_asset("bld_casa_familia")[0].shadow)

func test_texturas_importadas_sem_mipmaps_e_sem_perda():
	for o in data.objects:
		var text := FileAccess.get_file_as_string(o.texture + ".import")
		assert_string_contains(text, "mipmaps/generate=false")
		assert_string_contains(text, "compress/mode=0")
