extends GutTest
## Músicas e efeitos do Codex (PR #70): uma trilha por ambiente, transição suave, fundo que abaixa,
## chuva em loop, efeitos nos eventos certos e o controle de som.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var director: AudioDirector

var _saved_speed := 0.0

func before_each():
	_saved_speed = GameSettings.dialog_chars_per_second      # SettingsStore.apply mexe na velocidade do texto
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	director = street.get_node("AudioDirector")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)

func after_each():
	GameState.start_new_game()
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, false)
	GameSettings.sound_enabled = true
	GameSettings.dialog_chars_per_second = _saved_speed

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func test_os_arquivos_de_musica_e_efeito_existem_e_tem_o_formato_esperado():
	for id in AudioDirector.THEMES:
		var path := "res://assets/audio/bairro/%s.wav" % AudioDirector.THEMES[id]
		assert_true(ResourceLoader.exists(path), path)
		var s := load(path) as AudioStreamWAV
		assert_not_null(s)
		assert_gt(s.data.size(), 100000, "%s tem corpo" % id)
	assert_eq(SfxBank.FILES.size(), 12, "os doze efeitos")
	for id in SfxBank.FILES:
		assert_not_null(SfxBank.file(id), String(id))
		assert_not_null(SfxBank.stream(id))

func test_a_musica_da_rua_toca_ao_comecar():
	assert_eq(director.theme, &"rua")
	assert_not_null(director.live_player())
	assert_true(director.live_player().playing)

func test_cada_ambiente_tem_a_sua_trilha():
	var manager: AreaManager = street.get_node("AreaManager")
	manager.go_to(&"casa")
	await _wait_until(func(): return manager.current == &"casa" and not manager.busy)
	assert_eq(director.theme, &"cozinha")
	manager.switch_room(&"quarto", Vector2(91, 93))
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	assert_eq(director.theme, &"quarto")
	manager.return_to_street()
	await _wait_until(func(): return manager.current == AreaManager.STREET and not manager.busy)
	assert_eq(director.theme, &"rua")
	manager.go_to(&"mercearia")
	await _wait_until(func(): return manager.current == &"mercearia" and not manager.busy)
	assert_eq(director.theme, &"venda")

func test_brincar_troca_para_a_trilha_das_brincadeiras_e_volta():
	EventBus.modal_opened.emit(&"brincar")
	assert_eq(director.theme, &"brincar")
	EventBus.modal_closed.emit(&"brincar")
	assert_eq(director.theme, &"rua")

func test_nunca_duas_musicas_ao_mesmo_tempo_depois_da_transicao():
	EventBus.modal_opened.emit(&"brincar")
	director._process(0.1)
	assert_eq(director.tracks_playing(), 2, "durante a transição uma sobe e a outra desce")
	for i in 20:
		director._process(0.1)
	assert_eq(director.tracks_playing(), 1)
	assert_eq(director.audible_tracks(), 1)
	# trocas rápidas não deixam três tocando
	EventBus.modal_closed.emit(&"brincar")
	EventBus.modal_opened.emit(&"brincar")
	EventBus.modal_closed.emit(&"brincar")
	for i in 30:
		director._process(0.1)
	assert_lte(director.tracks_playing(), 1)
	assert_eq(director.theme, &"rua")

func test_a_transicao_e_suave_sem_pulo_de_volume():
	EventBus.modal_opened.emit(&"brincar")
	var p := director.live_player()
	assert_eq(p.volume_db, AudioDirector.SILENT_DB)
	director._process(0.1)
	var first := p.volume_db
	assert_gt(first, AudioDirector.SILENT_DB)
	assert_lt(first, AudioDirector.MUSIC_DB, "sobe aos poucos")
	for i in 20:
		director._process(0.1)
	assert_almost_eq(p.volume_db, AudioDirector.MUSIC_DB, 0.5)

func test_abertura_fica_quieta_e_volta_depois():
	EventBus.modal_opened.emit(&"title")
	assert_eq(director.theme, &"")
	for i in 20:
		director._process(0.1)
	assert_eq(director.tracks_playing(), 0)
	EventBus.modal_closed.emit(&"title")
	assert_eq(director.theme, &"rua")
	EventBus.modal_opened.emit(&"escolha")
	assert_eq(director.theme, &"")
	EventBus.modal_closed.emit(&"escolha")

func test_o_fundo_abaixa_durante_fala_e_com_o_radio():
	for i in 30:
		director._process(0.1)
	var normal := director.live_player().volume_db
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	for i in 20:
		director._process(0.1)
	assert_lt(director.live_player().volume_db, normal - 5.0, "abaixou na fala")
	EventBus.dialog_finished.emit()
	for i in 20:
		director._process(0.1)
	assert_almost_eq(director.live_player().volume_db, normal, 0.5)
	GameState.house.radio_on = true
	for i in 20:
		director._process(0.1)
	assert_lt(director.live_player().volume_db, normal - 5.0, "e com o rádio ligado")
	GameState.house.radio_on = false

func test_chuva_repete_sobe_com_a_intensidade_e_para_quando_seca():
	var rain := director.rain_player()
	assert_false(rain.playing)
	GameState.weather.start(60.0)
	GameState.weather.intensity = 1.0
	for i in 20:
		director._process(0.1)
	assert_true(rain.playing)
	assert_almost_eq(rain.volume_db, AudioDirector.RAIN_DB, 1.0)
	var loop := rain.stream as AudioStreamWAV
	assert_eq(loop.loop_mode, AudioStreamWAV.LOOP_FORWARD, "a chuva repete")
	GameState.weather.stop()
	GameState.weather.intensity = 0.0
	for i in 40:
		director._process(0.1)
	assert_false(rain.playing)

func test_chuva_fica_mais_baixa_dentro_de_casa():
	GameState.weather.start(60.0)
	GameState.weather.intensity = 1.0
	director.area = &"casa"
	for i in 30:
		director._process(0.1)
	assert_almost_eq(director.rain_player().volume_db, AudioDirector.RAIN_INDOORS_DB, 1.0)
	GameState.weather.stop()
	GameState.weather.intensity = 0.0

func test_musicas_repetem_o_laco_vai_ate_o_fim_do_arquivo():
	var s := SfxBank.looped(load("res://assets/audio/bairro/musica_rua.wav"))
	assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_eq(s.loop_begin, 0)
	assert_eq(s.loop_end, int(s.get_length() * s.mix_rate))
	assert_gt(s.loop_end, 300000, "17 s a 22050 Hz")

func test_efeito_nao_sobrepoe_dois_players_do_mesmo_som():
	var sfx: SfxPlayer = street.get_node("SfxPlayer")
	var before := sfx.played.size()
	var skipped := sfx.skipped_overlaps
	EventBus.sfx_requested.emit(&"sfx_armario")
	EventBus.sfx_requested.emit(&"sfx_armario")
	assert_eq(sfx.played.size(), before + 1, "o segundo foi ignorado enquanto o primeiro toca")
	assert_eq(sfx.skipped_overlaps, skipped + 1)
	EventBus.sfx_requested.emit(&"sfx_panela")
	assert_eq(sfx.played.size(), before + 2, "outro som toca junto")

func test_efeitos_nos_eventos_certos():
	var sfx: SfxPlayer = street.get_node("SfxPlayer")
	# chute do gol e bolhas
	var screen: MinigameScreen = street.get_node("MinigameScreen")
	GameState.energy.value = 80.0
	screen.open()
	screen.play(0)
	sfx.played.clear()
	screen.chinelo.press()
	screen.chinelo.press()
	assert_true(&"sfx_gol" in sfx.played, "chute")
	screen.close()
	screen.open()
	screen.play(9)
	screen.bubbles.cursor = Vector2(200, 150)
	screen.bubbles.bubbles.append({"pos": Vector2(200, 150), "base_x": 200.0, "phase": 0.0, "rise": 0.0, "golden": false})
	sfx.played.clear()
	screen.bubbles.pop()
	assert_true(&"sfx_bolha" in sfx.played)
	screen.close()
	# conclusão de missão = a recompensa
	sfx.played.clear()
	EventBus.reward_requested.emit(RewardData.new())
	assert_true(&"sfx_missao" in sfx.played)

func test_configuracao_de_som_cala_tudo_pela_barra_master():
	var bus := AudioServer.get_bus_index("Master")
	SettingsStore.apply(false, GameSettings.text_speed_index)
	assert_true(AudioServer.is_bus_mute(bus), "músicas, chuva e efeitos passam todos pela Master")
	for p in [director.live_player(), director.rain_player()]:
		if p != null:
			assert_eq(p.bus, &"Master")
	SettingsStore.apply(true, GameSettings.text_speed_index)
	assert_false(AudioServer.is_bus_mute(bus))
