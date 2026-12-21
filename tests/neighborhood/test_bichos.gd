extends GutTest
## Os bichinhos do bairro (PR #86): gato no muro, pardal no fio, borboletas e pintinhos.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var crit: CritterController
var nb: NeighborhoodController

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	crit = street.get_node("CritterController")
	nb = street.get_node("NeighborhoodController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)
	GameClock.model.minutes = 12.0 * 60.0
	crit.set_process(false)
	nb.set_process(false)

func after_each():
	GameState.start_new_game()

func _step(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		nb._process(1.0 / 30.0)
		crit._process(1.0 / 30.0)
		t += 1.0 / 30.0

func test_a_arte_tem_os_tamanhos_do_contrato():
	assert_eq(CritterController.TEX_CAT.get_size(), Vector2(96, 16))
	assert_eq(CritterController.TEX_SPARROW.get_size(), Vector2(64, 16))
	assert_eq(CritterController.TEX_SPARROW_FLY.get_size(), Vector2(64, 16))
	assert_eq(CritterController.TEX_BUTTERFLY.get_size(), Vector2(48, 12))
	assert_eq(CritterController.TEX_CHICK.get_size(), Vector2(48, 12))

func test_gato_dorme_no_topo_do_muro_com_os_pes_no_muro_e_na_frente_dele():
	var wall := street.find_child("prop_muro_tijolo_2", true, false) as Sprite2D
	assert_not_null(wall)
	var wall_top := wall.position.y - 26.0                     # o muro tem 26 de altura
	var feet_y := crit.cat.position.y + crit.cat.offset.y + 16.0
	assert_eq(feet_y, CritterController.CAT_FEET.y, "os pés em y 88")
	assert_gte(feet_y, wall_top, "os pés tocam o topo do muro")
	assert_lte(feet_y, wall_top + 8.0, "e não afundam nele")
	assert_gt(crit.cat.position.y, wall.position.y, "o gato é desenhado na frente do muro")
	assert_between(crit.cat.position.x, wall.position.x - 24.0, wall.position.x + 24.0, "em cima do muro")
	var seen := {}
	for i in 20:
		_step(0.3)
		seen[crit.cat.frame] = true
	assert_gte(seen.size(), 2, "o cochilo se mexe")

func test_nenhum_bicho_tem_colisao_nem_interacao():
	var all: Array = [crit.cat, crit.sparrow] + crit.butterflies + crit.chicks
	for b in all:
		assert_eq(b.get_children().size(), 0, "sem filhos (colisão, área)")
	assert_eq(crit.butterflies.size(), 3)
	assert_eq(crit.chicks.size(), CritterController.CHICKS)

func test_pardal_pousa_no_fio_levanta_voo_quando_a_crianca_chega_e_volta_depois():
	var ai := SparrowBehavior.new(1)
	assert_eq(ai.pos, SparrowBehavior.PERCH)
	var wire := street.find_child("prop_fios_272_0", true, false) as Sprite2D
	assert_between(SparrowBehavior.PERCH.x, wire.position.x - 136.0, wire.position.x + 136.0, "sob o fio de 272")
	assert_between(SparrowBehavior.PERCH.y, wire.position.y - 22.0, wire.position.y, "na altura do fio")
	ai.tick(1.0, 700.0, true)
	assert_eq(ai.state, SparrowBehavior.PERCHED, "criança longe: fica")
	ai.tick(0.1, SparrowBehavior.PERCH.x - 30.0, true)
	assert_eq(ai.state, SparrowBehavior.FLYING)
	assert_eq(ai.facing, 1.0, "foge para longe da criança (ela está à esquerda: ele vai à direita)")
	var y0 := ai.pos.y
	ai.tick(1.0, SparrowBehavior.PERCH.x - 30.0, true)
	assert_lt(ai.pos.y, y0, "sobe")
	assert_gt(ai.pos.x, SparrowBehavior.PERCH.x, "e se afasta dela")
	ai.tick(2.0, SparrowBehavior.PERCH.x - 30.0, true)
	assert_eq(ai.state, SparrowBehavior.AWAY)
	assert_false(ai.is_visible())
	ai.tick(12.0, SparrowBehavior.PERCH.x - 30.0, true)
	assert_eq(ai.state, SparrowBehavior.AWAY, "com a criança ainda perto não volta")
	ai.tick(0.1, 700.0, true)
	assert_eq(ai.state, SparrowBehavior.RETURNING)
	var jump := 0.0
	var before := ai.pos
	for i in 60:
		ai.tick(1.0 / 30.0, 700.0, true)
		jump = maxf(jump, before.distance_to(ai.pos))
		before = ai.pos
	assert_eq(ai.state, SparrowBehavior.PERCHED)
	assert_eq(ai.pos, SparrowBehavior.PERCH)
	assert_lt(jump, 12.0, "volta voando, sem teletransporte")

func test_pardal_foge_para_o_lado_oposto_ao_da_crianca():
	var left := SparrowBehavior.new(2)
	left.tick(0.1, SparrowBehavior.PERCH.x + 20.0, true)         # criança à direita
	left.tick(1.0, SparrowBehavior.PERCH.x + 20.0, true)
	assert_lt(left.pos.x, SparrowBehavior.PERCH.x)
	var inside := SparrowBehavior.new(3)
	inside.tick(0.5, SparrowBehavior.PERCH.x, false)             # dentro de casa: não se assusta
	assert_eq(inside.state, SparrowBehavior.PERCHED)

func test_no_jogo_o_pardal_foge_quando_a_crianca_chega_perto():
	street.player.global_position = Vector2(700, 200)
	_step(0.5)
	assert_eq(crit.sparrow_ai.state, SparrowBehavior.PERCHED)
	assert_eq(crit.sparrow.texture, CritterController.TEX_SPARROW)
	street.player.global_position = Vector2(SparrowBehavior.PERCH.x - 20.0, 150.0)
	_step(0.5)
	assert_eq(crit.sparrow_ai.state, SparrowBehavior.FLYING)
	assert_eq(crit.sparrow.texture, CritterController.TEX_SPARROW_FLY)
	_step(3.0)
	assert_false(crit.sparrow.visible, "saiu de cena")

func test_borboletas_circulam_cada_uma_no_seu_ritmo_e_somem_na_chuva_e_de_noite():
	_step(1.0)
	for b in crit.butterflies:
		assert_true(b.visible)
	# ritmos diferentes: as fases dos quadros não coincidem sempre
	var all_same := true
	for i in 30:
		_step(0.17)
		var f: int = crit.butterflies[0].frame
		for b in crit.butterflies:
			if b.frame != f:
				all_same = false
	assert_false(all_same, "não batem as asas no mesmo compasso")
	for i in crit.butterflies.size():
		assert_lt(crit.butterflies[i].position.distance_to(CritterController.BUTTERFLY_SPOTS[i]), 40.0, "perto das flores")
	GameState.weather.start(1000.0)
	GameState.weather.intensity = 1.0
	_step(0.2)
	for b in crit.butterflies:
		assert_false(b.visible, "chuva: somem")
	GameState.weather.reset()
	GameClock.model.minutes = 19.0 * 60.0
	_step(0.2)
	for b in crit.butterflies:
		assert_false(b.visible, "de noite também")

func test_pintinhos_seguem_a_galinha_com_atraso_e_fases_diferentes():
	_step(4.0)
	var hen := nb.hen_feet(0)
	var near := 0
	for c in crit.chicks:
		if c.position.distance_to(hen) < 200.0:
			near += 1
	assert_eq(near, 3, "os três por perto")
	assert_ne(crit.chicks[0].position, crit.chicks[1].position, "não são o mesmo ponto")
	var frames := {}
	for c in crit.chicks:
		frames[c.frame] = true
	var varied := false
	for i in 12:
		_step(0.11)
		var fs := {}
		for c in crit.chicks:
			fs[c.frame] = true
		if fs.size() > 1:
			varied = true
	assert_true(varied, "as fases dos filhotes são diferentes")

func test_na_chuva_os_pintinhos_vao_com_a_galinha_ate_o_abrigo():
	GameState.weather.start(2000.0)
	GameState.weather.intensity = 1.0
	_step(70.0)
	var shelter := NeighborhoodController.SHELTER[0]
	assert_lt(nb.hen_feet(0).distance_to(shelter), 4.0, "a galinha chegou")
	for c in crit.chicks:
		assert_lt(c.position.distance_to(shelter), 40.0, "o filhote está junto da galinha, no abrigo")

func test_bichos_somem_nos_interiores_e_voltam_na_rua():
	var manager := street.get_node("AreaManager") as AreaManager
	manager.go_to(&"casa")
	for i in 200:
		if manager.current == &"casa" and not manager.busy:
			break
		await wait_physics_frames(1)
	for b in [crit.cat, crit.sparrow] + crit.butterflies + crit.chicks:
		assert_false(b.is_inside_tree(), "fora da árvore dentro de casa")
	manager.return_to_street()
	for i in 200:
		if manager.current == AreaManager.STREET and not manager.busy:
			break
		await wait_physics_frames(1)
	for b in [crit.cat, crit.sparrow] + crit.butterflies + crit.chicks:
		assert_true(b.is_inside_tree())
