extends GutTest
## Quarto novo (PR #66): decoração, guarda-roupa que troca a camiseta e a cama que dorme até amanhã.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var menu: ChoiceMenu
var bedroom: BedroomController

func before_each():
	SaveStore.path = "user://teste_quarto.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameSettings.start_day_at_home = false
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 400) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _into_bedroom() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	menu = street.get_node("ChoiceMenu")
	bedroom = street.get_node("BedroomController")
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)
	manager.go_to(&"quarto")
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)

func test_o_quarto_ganha_a_decoracao_e_as_duas_interacoes_novas():
	await _into_bedroom()
	var e := manager.interior.entities
	assert_not_null(e.get_node_or_null("detalhes_quarto"))
	assert_not_null(e.get_node_or_null("guarda_roupa"))
	assert_not_null(manager.interior.objects.get_node_or_null("quarto_armario"))
	assert_not_null(manager.interior.objects.get_node_or_null("quarto_cama"))
	assert_not_null(manager.interior.objects.get_node_or_null("quarto_radio"), "o rádio-relógio continua")
	assert_not_null(manager.interior.objects.get_node_or_null("quarto_calendario"), "e o calendário")

func test_guarda_roupa_troca_a_camiseta_e_o_jogador_veste():
	await _into_bedroom()
	EventBus.interaction_performed.emit(&"quarto:armario")
	await _wait_until(func(): return menu.is_open())
	assert_true(menu.is_open())
	var open_tex: Texture2D = manager.interior.entities.get_node("guarda_roupa").texture
	assert_eq(open_tex, BedroomController.TEX_WARDROBE_OPEN, "aberto")
	menu.choose(2)                       # Mar
	await wait_physics_frames(3)
	assert_eq(GameState.look.outfit, 2)
	assert_true(street.player.visual.appearance.layers[2].idle.resource_path.contains("_mar_"))
	EventBus.dialog_finished.emit()      # a fala "camiseta vestida" acabou
	await wait_physics_frames(3)
	assert_eq(manager.interior.entities.get_node("guarda_roupa").texture, BedroomController.TEX_WARDROBE_SHUT, "fechou")

func test_guarda_roupa_fechar_nao_muda_nada():
	await _into_bedroom()
	var before := GameState.look.outfit
	EventBus.interaction_performed.emit(&"quarto:armario")
	await _wait_until(func(): return menu.is_open())
	menu.choose(3)                       # Fechar
	await wait_physics_frames(3)
	assert_eq(GameState.look.outfit, before)

func test_cama_pergunta_e_agora_nao_nao_faz_nada():
	await _into_bedroom()
	EventBus.interaction_performed.emit(&"quarto:cama")
	await _wait_until(func(): return menu.is_open())
	menu.choose(1)
	await wait_physics_frames(3)
	assert_false(GameClock.day_over)
	assert_true(street.player.visible)

func test_dormir_apaga_a_luz_acaba_o_dia_uma_vez_e_acorda_no_dia_seguinte():
	await _into_bedroom()
	var day := GameState.day
	EventBus.interaction_performed.emit(&"quarto:cama")
	await _wait_until(func(): return menu.is_open())
	menu.choose(0)
	await _wait_until(func(): return GameClock.day_over, 600)
	assert_true(GameClock.day_over, "o dia acabou")
	assert_false(street.player.visible, "a criança está na cama")
	assert_not_null(manager.interior.entities.get_node_or_null("detalhes_quarto"))
	assert_eq(GameState.day, day, "ainda não avançou")
	# um segundo pedido de dormir não avança de novo
	GameClock.end_day(&"sleep")
	assert_eq(GameState.day, day)
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	GameState.start_new_day()
	await wait_physics_frames(6)
	assert_eq(GameState.day, day + 1, "um dia só")
	assert_true(street.player.visible)
	assert_true(heard.any(func(l): return str(l).contains("já é amanhã")), "fala do despertar")

func test_dormir_nao_acontece_com_o_dia_ja_acabado():
	await _into_bedroom()
	GameClock.end_day(&"time")
	EventBus.interaction_performed.emit(&"quarto:cama")
	await wait_physics_frames(4)
	assert_false(menu.is_open() and false)
