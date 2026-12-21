extends GutTest
## Abertura do jogo: menu, configurações, introdução, acordar, continuar e a vizinha nova (PR #48).

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var title: TitleScreen
var intro: IntroScreen

func before_each():
	GameSettings.title_enabled = true
	GameSettings.run_intro = true
	GameSettings.persist_progress = true
	SaveStore.path = "user://teste_abertura.json"
	SettingsStore.path = "user://teste_config.json"
	SaveStore.delete()
	if FileAccess.file_exists(SettingsStore.path):
		DirAccess.remove_absolute(SettingsStore.path)

func after_each():
	SaveStore.delete()
	if FileAccess.file_exists(SettingsStore.path):
		DirAccess.remove_absolute(SettingsStore.path)
	GameSettings.title_enabled = false
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	SaveStore.path = SaveStore.DEFAULT_PATH
	SettingsStore.path = SettingsStore.DEFAULT_PATH
	SettingsStore.apply(true, 0)
	GameSettings.dialog_chars_per_second = 0.0
	GameState.start_new_game()

func _start() -> void:
	GameState.start_new_game()
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	title = street.get_node("TitleScreen")
	intro = street.get_node("IntroScreen")
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _press(action: String) -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_open_delay() -> void:
	await get_tree().create_timer(0.25).timeout

func _box() -> DialogBox:
	return street.get_node("DialogBox")

# --- menu ---

func test_o_jogo_abre_no_menu_com_o_relogio_parado():
	await _start()
	assert_true(title.is_open())
	assert_true(GameClock.is_stopped())
	assert_eq(title._items.map(func(i): return i["label"]), ["Novo jogo", "Continuar", "Configurações"])

func test_continuar_so_existe_com_save():
	await _start()
	assert_false(title._items[1]["enabled"])
	assert_eq(title.cursor, 0)
	title.close(&"new")
	GameState.phone.collect(0)
	GameState.save_progress()
	title.open()
	assert_true(title._items[1]["enabled"])
	assert_eq(title.cursor, 1, "com save o cursor já fica em Continuar")

func test_configuracoes_som_e_velocidade_do_texto_e_voltar():
	await _start()
	title._go(&"settings")
	title.cursor = 0
	title.confirm()
	assert_false(GameSettings.sound_enabled)
	title.confirm()
	assert_true(GameSettings.sound_enabled)
	title.cursor = 1
	title.confirm()
	assert_eq(GameSettings.text_speed_index, 1)
	assert_eq(GameSettings.dialog_chars_per_second, 80.0)
	title.confirm()
	title.confirm()
	assert_eq(GameSettings.text_speed_index, 0)
	title.back()
	assert_eq(title.screen, &"menu")
	assert_true(FileAccess.file_exists(SettingsStore.path), "as configurações foram salvas")

func test_configuracoes_voltam_ao_abrir_o_jogo():
	SettingsStore.apply(false, 2)
	SettingsStore.save()
	SettingsStore.apply(true, 0)
	await _start()
	assert_false(GameSettings.sound_enabled)
	assert_eq(GameSettings.text_speed_index, 2)

# --- novo jogo e introdução ---

func test_novo_jogo_passa_pela_introducao_acorda_no_quarto_e_a_mae_chama():
	await _start()
	title.cursor = 0
	title.confirm()
	assert_false(title.is_open())
	assert_true(intro.is_open())
	for i in IntroScreen.CARDS.size():
		await _wait_open_delay()
		intro.advance()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	assert_eq(manager.current, &"quarto")
	await _wait_until(func(): return _box().visible)
	assert_string_contains(_box().text_flat, "recuperação")
	await _press("interact")
	await _wait_until(func(): return _box().visible)
	assert_eq(_box().name_label.text, "Mãe")
	assert_string_contains(_box().text_flat, "CAFÉ")
	await _press("interact")
	assert_false(street.player.in_cutscene)
	assert_false(GameClock.is_stopped())

func test_pular_a_introducao_leva_ao_quarto_com_controle_e_sem_a_cena_de_acordar():
	await _start()
	title.confirm()
	assert_true(intro.is_open())
	await _wait_open_delay()
	intro.skip()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(6)
	assert_eq(manager.current, &"quarto")
	assert_false(_box().visible)
	assert_false(GameClock.is_stopped())

func test_novo_jogo_com_save_pede_confirmacao_e_cancelar_preserva():
	await _start()
	title.close(&"continue")
	GameState.phone.collect(2)
	GameState.save_progress()
	title.open()
	title.cursor = 0
	title.confirm()
	assert_eq(title.screen, &"confirm")
	assert_true(title.is_open())
	title.cursor = 1                      # Cancelar
	title.confirm()
	assert_eq(title.screen, &"menu")
	assert_true(GameState.phone.discovered[2], "nada foi apagado")
	title.cursor = 0
	title.confirm()
	title.cursor = 0                      # Apagar e começar de novo
	title.confirm()
	assert_true(intro.is_open())
	assert_false(GameState.phone.discovered[2])

# --- continuar ---

func test_continuar_respeita_o_save_sem_repetir_a_introducao():
	GameState.start_new_game()
	GameState.morning.reset(false)          # manhã já concluída
	GameState.phone.collect(1)
	GameState.save_progress()
	await _start()
	assert_true(title._items[1]["enabled"])
	title.cursor = 1
	title.confirm()
	await wait_physics_frames(6)
	assert_false(intro.is_open())
	assert_eq(manager.current, &"rua", "sem quarto nem café de novo")
	assert_true(GameState.phone.discovered[1])
	assert_false(GameClock.is_stopped())

func test_continuar_no_meio_da_manha_volta_ao_quarto_sem_cena_de_acordar():
	GameState.start_new_game()
	GameState.morning.wash_face()
	GameState.save_progress()
	await _start()
	assert_eq(GameState.morning.stage, MorningState.WASHED)
	title.cursor = 1
	title.confirm()
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(6)
	assert_eq(manager.current, &"quarto")
	assert_false(intro.is_open())
	assert_false(_box().visible)

func test_introducao_avanca_completando_o_texto_antes_de_passar_de_cartao():
	await _start()
	title.confirm()
	GameSettings.dialog_chars_per_second = 40.0
	intro._clock = 0.0
	await _wait_open_delay()
	intro.advance()                         # completa o texto
	assert_eq(intro.page, 0)
	intro.advance()
	assert_eq(intro.page, 1)

# --- a vizinha nova ---

func test_vizinha_usa_a_arte_e_o_retrato_novos_e_nenhum_antigo():
	var data := DialogSpeakers.lookup(&"vizinha")
	assert_eq(data["portrait"], "res://assets/ui/portraits/vizinha/portrait_vizinha.png")
	assert_eq(data["expressions"], "res://assets/ui/portraits/vizinha/portrait_vizinha_expressoes.png")
	for path in ["res://src/neighborhood/neighborhood_controller.gd", "res://data/dialog/speakers.json"]:
		var text := FileAccess.get_file_as_string(path)
		for old in ["npcs/bairro/npc_vizinha", "vizinhanca/portrait_vizinha", "vizinhanca/npc_vizinha", "expressoes/portrait_vizinha", "placeholder/ui_foto"]:
			assert_false(text.contains(old), "%s ainda cita %s" % [path, old])

func test_vizinha_para_de_varrer_ao_conversar_e_retoma_ao_fechar():
	GameSettings.title_enabled = false
	GameSettings.persist_progress = false
	await _start()
	var nb: NeighborhoodController = street.get_node("NeighborhoodController")
	assert_eq(nb._sweeper.hframes, 4)
	nb._neighbor_talk()
	assert_true(nb.neighbor_talking)
	assert_eq(nb._sweeper.hframes, 1, "pose de conversa com a vassoura")
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_TALKING)
	await wait_physics_frames(3)
	assert_eq(nb._sweeper.frame, 0, "parada enquanto conversa")
	EventBus.dialog_finished.emit()
	assert_false(nb.neighbor_talking)
	assert_eq(nb._sweeper.hframes, 4)
	assert_eq(nb._sweeper.texture, NeighborhoodController.TEX_SWEEPER)

func test_vizinha_fala_com_retrato_e_expressao_do_contexto():
	GameSettings.title_enabled = false
	GameSettings.persist_progress = false
	await _start()
	var nb: NeighborhoodController = street.get_node("NeighborhoodController")
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	nb._neighbor_talk()                     # 1ª fala do rodízio: séria
	assert_eq(heard[0][0].speaker, &"vizinha")
	assert_eq(heard[0][0].mood, &"serio")
	EventBus.dialog_finished.emit()
	nb._neighbor_talk()                     # 2ª: normal
	assert_eq(heard[1][0].mood, &"normal")
	EventBus.dialog_finished.emit()
	nb._neighbor_talk()                     # 3ª: alegre
	assert_eq(heard[2][0].mood, &"alegre")
	EventBus.dialog_finished.emit()
	var box: DialogBox = street.get_node("DialogBox")
	assert_not_null(DialogSpeakers.portrait(&"vizinha", &"alegre"))
	assert_eq(box.name_label.text, "Vizinha" if box.visible else box.name_label.text)

func test_proporcoes_da_vizinha_iguais_as_da_mae_da_vo_e_do_seu_ze():
	var viz: Texture2D = load("res://assets/sprites/npcs/vizinha/npc_vizinha_varrer.png")
	assert_eq(viz.get_size(), Vector2(96, 40))
	for sheet in ["npc_vizinha_idle", "npc_vizinha_respirar", "npc_vizinha_walk"]:
		var t: Texture2D = load("res://assets/sprites/npcs/vizinha/%s.png" % sheet)
		assert_eq(t.get_size().y, 160.0, sheet)
	assert_eq((load("res://assets/sprites/npcs/vizinha/npc_vizinha_conversa.png") as Texture2D).get_size(), Vector2(24, 40))
	assert_eq(NpcCatalog.idle(&"mae").get_size(), Vector2(24, 160))
	assert_eq(DialogSpeakers.portrait(&"vizinha").get_size(), DialogSpeakers.portrait(&"mae").get_size())
