extends GutTest
## O bairro ao entardecer (PR #29): luzes, animais, vizinha, picolé, amigos e sem bloquear rotas.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var nb: NeighborhoodController

func before_each():
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	nb = street.get_node("NeighborhoodController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1      # a rua recomeça o jogo e sorteia chuva de novo
	await wait_physics_frames(4)

func after_each():
	GameState.start_new_game()

func test_entardecer_esquenta_a_cor_e_acende_as_luzes_aos_poucos():
	assert_eq(DuskModel.progress(16 * 60), 0.0)
	assert_eq(DuskModel.tint(0.0), Color(1, 1, 1))
	assert_eq(DuskModel.lights(0.3), 0.0)
	assert_gt(DuskModel.lights(0.55), 0.0)
	assert_eq(DuskModel.lights(0.9), 1.0)
	assert_eq(DuskModel.progress(19 * 60), 1.0)
	assert_lt(DuskModel.tint(1.0).r, DuskModel.tint(0.0).r)

func test_luzes_acendem_no_jogo_e_o_poste_pede_som():
	var heard: Array = []
	EventBus.sfx_requested.connect(func(id): heard.append(id))
	GameClock.model.minutes = 18 * 60 + 30
	await wait_physics_frames(6)
	assert_gt(nb.lights_alpha, 0.9)
	assert_true(&"sfx_poste_acende" in heard)
	assert_lt(street.get_node("WeatherView").extra_tint.r, 1.0)

func test_cachorro_late_quando_chamado_e_pede_o_som():
	var heard: Array = []
	EventBus.sfx_requested.connect(func(id): heard.append(id))
	EventBus.interaction_performed.emit(&"cachorro")
	assert_true(&"sfx_latido" in heard)

func test_elementos_do_bairro_existem_sem_duplicar():
	for node_name in ["Cachorro"]:
		var found := 0
		for c in street.get_children():
			if c.name == node_name:
				found += 1
		assert_eq(found, 1, node_name)
	assert_eq(nb._chickens.size(), 3)
	assert_eq(nb._kids.size(), 2)

func test_carrinho_de_picole_passa_e_vai_embora():
	nb._next_cart = 0.0
	GameClock.model.minutes = 14.0 * 60.0       # o sorveteiro só passa depois das 13h
	for i in 20:
		await wait_physics_frames(1)
	assert_true(nb.cart_active)
	nb._cart.position.x = NeighborhoodController.STREET_W + 100.0
	await wait_physics_frames(3)
	assert_false(nb.cart_active)

func test_amigos_aparecem_a_tarde_uma_vez_e_depois_saem():
	nb._kids_at = 15 * 60
	GameClock.model.minutes = 15 * 60
	for i in 60:
		if nb.kids_present:
			break
		await wait_physics_frames(1)        # espera os amigos chegarem (sem depender de contar quadros)
	assert_true(nb.kids_present)
	assert_true(nb._kids[0].visible)
	nb._kids_until = 0.0
	await wait_physics_frames(3)
	assert_false(nb.kids_present)
	GameClock.model.minutes = 15 * 60 + 5
	await wait_physics_frames(4)
	assert_false(nb.kids_present, "só uma vez por dia")

func test_nao_bloqueia_a_calcada_so_a_vizinha_tem_pes_solidos():
	assert_true(nb._sweeper.get_child(0) is StaticBody2D, "a vizinha tem os pés sólidos")
	for kid in nb._kids:
		for c in kid.get_children():
			if c is StaticBody2D:
				assert_true((c.get_child(0) as CollisionShape2D).disabled)

func test_vizinha_fala_do_chamado_so_depois_de_tres():
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	nb._neighbor_talk()
	assert_false(heard[0][0].text.contains("três vezes"))
	GameState.mother_calls_today = 3
	nb._neighbor_talk()
	assert_string_contains(heard[1][0].text, "três vezes")

func test_nos_interiores_o_bairro_sai_junto_e_volta():
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	var n := 0
	while not (manager.current == &"casa" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	assert_false(nb._varal.is_inside_tree())
	manager.return_to_street()
	n = 0
	while not (manager.current == &"rua" and not manager.busy) and n < 200:
		await wait_physics_frames(1)
		n += 1
	assert_true(nb._varal.is_inside_tree())

func test_sons_provisorios_existem_e_pedidos_sem_som_sao_ignorados():
	assert_not_null(SfxBank.stream(&"sfx_latido"))
	assert_not_null(SfxBank.stream(&"sfx_sininho_picole"))
	assert_null(SfxBank.stream(&"sfx_saco_plastico"))
	EventBus.sfx_requested.emit(&"sfx_saco_plastico")        # sem erro
	assert_true(true)
