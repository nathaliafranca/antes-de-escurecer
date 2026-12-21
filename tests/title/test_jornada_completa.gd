extends GutTest
## A jornada inteira, em lógica: Menu → Novo jogo → Personalização → Introdução → Quarto → Guarda-roupa →
## Álbum → Dormir → Novo dia → Salvar e Continuar (a escolha, o dia e o álbum voltam; nada se repete).

const STREET := preload("res://src/world/street.tscn")
var street: Street

func before_each():
	SaveStore.path = "user://teste_jornada.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	GameSettings.title_enabled = true
	GameSettings.choose_character = true
	GameSettings.run_intro = true
	GameSettings.start_day_at_home = true
	GameSettings.album_auto_open = false

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameSettings.persist_progress = false
	GameSettings.title_enabled = false
	GameSettings.choose_character = false
	GameSettings.run_intro = false
	GameSettings.start_day_at_home = false
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 400) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _open_game() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	var manager := street.get_node("AreaManager") as AreaManager
	manager.fade_seconds = 0.0
	await wait_physics_frames(6)

func test_jornada_do_menu_ate_continuar():
	await _open_game()
	var title := street.get_node("TitleScreen") as TitleScreen
	var select := street.get_node("CharacterSelectScreen") as CharacterSelectScreen
	var intro := street.get_node("IntroScreen") as IntroScreen
	var manager := street.get_node("AreaManager") as AreaManager
	# 1. menu → novo jogo → escolha de personagem (antes da introdução)
	assert_true(title.is_open())
	title.close(TitleScreen.ACTION_NEW)
	await wait_physics_frames(3)
	assert_true(select.is_open())
	assert_false(intro.is_open())
	# 2. personalização: menino, Tom 4, franja, mel, camiseta Mar
	var l := select.look
	while not (not l.girl and l.skin == 3 and l.hair_style == 2 and l.hair_color == 2 and l.outfit == 2):
		if l.girl:
			select.change(0, 1)
		if l.skin != 3:
			select.change(1, 1)
		if l.hair_style != 2:
			select.change(2, 1)
		if l.hair_color != 2:
			select.change(3, 1)
		if l.outfit != 2:
			select.change(4, 1)
	select.close(CharacterSelectScreen.ACTION_START)
	await wait_physics_frames(3)
	# 3. introdução → quarto
	assert_true(intro.is_open())
	intro.finished.emit(true)                     # pula a introdução
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	assert_eq(manager.current, &"quarto")
	assert_eq(street.player.visual.appearance.skin_ramp[1], GameState.look.skin_ramp()[1], "o jogador tem a escolha")
	# 4. guarda-roupa: de Mar para Sol
	var menu := street.get_node("ChoiceMenu") as ChoiceMenu
	EventBus.interaction_performed.emit(&"quarto:armario")
	await _wait_until(func(): return menu.is_open())
	menu.choose(0)
	await wait_physics_frames(3)
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	assert_eq(GameState.look.outfit, 0)
	# 5. álbum: um pacote vira figurinha e é colada
	GameState.inventory.add(&"figurinha", 1)
	var album := street.get_node("AlbumScreen") as AlbumScreen
	album.open(0)
	album.confirm()
	album.advance(AlbumScreen.OPEN_SECONDS + 0.1)
	var sticker := album.pick_id
	var was_new := album.pick_new
	album.confirm()
	if was_new:
		album.advance(AlbumScreen.GLUE_SECONDS + 0.1)
	album.close()
	# 6. dormir → fim do dia → novo dia
	GameState.summons_schedule.clear()
	var day := GameState.day
	EventBus.interaction_performed.emit(&"quarto:cama")
	await _wait_until(func(): return menu.is_open())
	menu.choose(0)
	await _wait_until(func(): return GameClock.day_over, 800)
	GameState.start_new_day()
	await wait_physics_frames(6)
	assert_eq(GameState.day, day + 1, "um dia só")
	# 7. salvar e continuar
	var saved := SaveStore.read()
	assert_eq(int(saved["day_state"]["day"]), day + 1)
	assert_eq(saved["look"]["skin"], 3)
	street.queue_free()
	await wait_physics_frames(3)
	await _open_game()
	var title2 := street.get_node("TitleScreen") as TitleScreen
	assert_true(title2.is_open())
	assert_true(title2.has_save)
	title2.close(TitleScreen.ACTION_CONTINUE)
	await wait_physics_frames(4)
	assert_false((street.get_node("CharacterSelectScreen") as CharacterSelectScreen).is_open(), "não repete a escolha")
	assert_false((street.get_node("IntroScreen") as IntroScreen).is_open(), "nem a introdução")
	assert_eq(GameState.day, day + 1, "o dia voltou")
	assert_eq(GameState.look.skin, 3)
	assert_eq(GameState.look.hair_style, 2)
	assert_eq(GameState.look.outfit, 0, "a camiseta que ela trocou no guarda-roupa")
	assert_true(GameState.album.has(sticker), "a figurinha continua no álbum")
