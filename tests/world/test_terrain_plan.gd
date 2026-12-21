extends GutTest
## Regras do pedido de integração do PR #3 aplicadas ao mapa da rua.

const TILESET := preload("res://data/tilesets/rua.tres")
var layout: MapLayout
var plan: TerrainPlan

func before_each():
	layout = MapLayout.load_file("res://data/maps/rua_01.txt")
	plan = TerrainPlan.build(layout)

func _name(x: int, y: int) -> String:
	return plan.ground[Vector2i(x, y)]

func _variant(tile: String, prefix: String) -> int:
	return int(tile.trim_prefix(prefix))

# --- Calçada ---

func test_calcada_norte_tem_meio_fio_norte_com_rampa_na_frente_da_casa():
	var casa_x := 8
	assert_eq(_name(casa_x, 9), "meio_fio_norte_3", "variante 3 = rampa")
	for x in [1, 2, 3, 5, 11, 12, 16, 33, 38, 46]:
		var n := _name(x, 9)
		assert_true(n.begins_with("meio_fio_norte_"), "x=%d: %s" % [x, n])
		assert_between(_variant(n, "meio_fio_norte_"), 0, 2, "só a casa usa a rampa (x=%d)" % x)

func test_frente_da_venda_tem_caquinhos_alternados_de_x20_a_x28():
	for x in range(20, 29):
		assert_eq(_name(x, 9), "caquinho_%d" % (x % 2), "x=%d" % x)
	assert_true(_name(19, 9).begins_with("meio_fio_norte_"))
	assert_true(_name(29, 9).begins_with("meio_fio_norte_"))

func test_calcada_sul_tem_meio_fio_sul():
	for x in [1, 5, 8, 20, 30, 46]:
		assert_true(_name(x, 14).begins_with("meio_fio_sul_"), "x=%d" % x)
		assert_between(_variant(_name(x, 14), "meio_fio_sul_"), 0, 2)

func test_bueiros_opcionais_nas_duas_calcadas():
	assert_eq(_name(14, 9), "bueiro_norte")
	assert_eq(_name(14, 14), "bueiro_sul")
	assert_eq(_name(44, 9), "bueiro_norte")

# --- Asfalto ---

func test_asfalto_de_y10_a_y13_e_so_ali():
	for x in range(1, 47):
		for y in [10, 11, 12, 13]:
			var n := _name(x, y)
			assert_true(n.begins_with("asfalto_") or n.begins_with("faixa_"), "(%d,%d) %s" % [x, y, n])

func test_faixa_tracejada_unica_em_x_multiplo_de_3():
	var superior := 0
	var inferior := 0
	for x in range(1, 47):
		for y in [10, 11, 12, 13]:
			var n := _name(x, y)
			if n == "faixa_superior":
				superior += 1
				assert_eq(y, 11, "faixa_superior só em y=11")
				assert_eq(x % 3, 0)
			elif n == "faixa_inferior":
				inferior += 1
				assert_eq(y, 12, "faixa_inferior só em y=12")
				assert_eq(x % 3, 0)
	assert_eq(superior, 15, "x = 3, 6, ..., 45")
	assert_eq(inferior, 15)

func test_remendos_aparecem_com_moderacao():
	var patches := 0
	var plain := 0
	for x in range(1, 47):
		for y in [10, 13, 11, 12]:
			var n := _name(x, y)
			if n == "asfalto_3":
				patches += 1
			elif n.begins_with("asfalto_"):
				plain += 1
	assert_gt(patches, 0, "tem alguns")
	assert_lt(float(patches) / (patches + plain), 0.12, "mas poucos")

# --- Borda, estruturas e grama ---

func test_so_a_borda_do_mapa_vira_mata_solida_predios_e_arvores_vem_do_cenario():
	var border := 0
	for cell in plan.structures:
		var piece: Dictionary = plan.structures[cell]
		var is_edge: bool = cell.x == 0 or cell.y == 0 or cell.x == layout.size.x - 1 or cell.y == layout.size.y - 1
		assert_true(piece.name.begins_with("mata_"), "só mata: %s" % piece.name)
		assert_true(is_edge, "mata só na borda %s" % cell)
		assert_eq(piece.source, TerrainPlan.SOURCE_STREET)
		border += 1
	assert_eq(border, 2 * 48 + 2 * 22, "todo o perímetro 48×24")

func test_blocos_de_predio_e_arvores_isoladas_viram_so_grama():
	var predios := 0
	var arvores := 0
	for cell in layout.cells:
		if layout.cells[cell] == 3:
			predios += 1
			assert_true(plan.grass.has(cell), "grama sob o prédio %s" % cell)
			assert_false(plan.structures.has(cell), "sem tile provisório de prédio")
		elif layout.cells[cell] == 4 and not plan.structures.has(cell):
			arvores += 1
			assert_true(plan.grass.has(cell), "grama sob a árvore %s" % cell)
	assert_eq(predios, 6 * (10 + 12 + 8))
	assert_eq(arvores, 11, "as 11 árvores isoladas do mapa")

func test_toda_celula_do_mapa_e_coberta_exatamente_uma_vez_no_chao():
	for cell in layout.cells:
		var in_ground: bool = plan.ground.has(cell)
		var in_grass: bool = plan.grass.has(cell)
		assert_true(in_ground != in_grass, "%s deve estar em exatamente um" % cell)

func test_objetos_sobre_grama_entram_no_terreno():
	for obj in layout.objects:
		if obj.symbol >= "0" and obj.symbol <= "9":
			assert_true(plan.grass.has(obj.cell))

func test_plano_e_deterministico():
	var again := TerrainPlan.build(layout)
	assert_eq(again.ground, plan.ground)
	assert_eq(again.structures, plan.structures)

func test_todos_os_nomes_existem_no_tileset():
	var by_source := {0: TileNames.index(TILESET, 0), 1: TileNames.index(TILESET, 1)}
	for cell in plan.ground:
		assert_true(by_source[0].has(plan.ground[cell]), "chão %s" % plan.ground[cell])
	for cell in plan.structures:
		var p: Dictionary = plan.structures[cell]
		assert_true(by_source[p.source].has(p.name), "estrutura %s" % p.name)
