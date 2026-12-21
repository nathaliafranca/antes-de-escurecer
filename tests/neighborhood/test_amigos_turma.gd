extends GutTest
## Bia e Dudu (PR #66): arte própria, retratos nas falas e convite para brincar.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var nb: NeighborhoodController

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	street = STREET.instantiate()
	add_child_autofree(street)
	nb = street.get_node("NeighborhoodController")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)

func after_each():
	GameState.start_new_game()

func test_os_amigos_usam_a_arte_da_turma_e_nao_o_visual_do_jogador():
	assert_eq(nb._kids.size(), 2)
	for i in 2:
		var tex: Texture2D = nb._kids[i]._sprite.texture
		assert_true(tex.resource_path.contains("npcs/turma/npc_%s_idle" % ["bia", "dudu"][i]), "kid %d: %s" % [i, tex.resource_path])

func test_bia_e_dudu_tem_retrato_e_tres_expressoes():
	for who in [&"bia", &"dudu"]:
		var info := DialogSpeakers.lookup(who)
		assert_false(info.is_empty(), "%s existe" % who)
		assert_eq(String(info["name"]), String(who).capitalize())
		for mood in [&"normal", &"serio", &"alegre"]:
			assert_not_null(DialogSpeakers.portrait(who, mood), "%s %s" % [who, mood])

func test_os_dois_convidam_para_brincar_e_a_lista_abre():
	nb._kids_at = 15 * 60
	GameClock.model.minutes = 15.0 * 60.0
	for i in 60:
		if nb.kids_present:
			break
		await wait_physics_frames(1)
	var heard: Array = []
	EventBus.dialog_requested.connect(func(l): heard.append(l))
	EventBus.interaction_performed.emit(&"amigos")
	await wait_physics_frames(3)
	assert_eq(heard.size(), 1, "primeiro a Bia")
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	assert_eq(heard.size(), 2, "depois o Dudu")
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	var menu := street.get_node("ChoiceMenu") as ChoiceMenu
	assert_true(menu.is_open(), "brincar, trocar figurinhas ou agora não")
	assert_eq(menu.options.size(), 3)
	menu.choose(0)
	await wait_physics_frames(3)
	assert_true(street.get_node("MinigameScreen").is_open())
	street.get_node("MinigameScreen").close()

func test_trocar_figurinhas_com_os_amigos_abre_o_album_e_a_troca():
	GameState.album.receive(3)
	GameState.album.paste(3)
	GameState.album.receive(3)            # a segunda é repetida
	assert_eq(GameState.album.dupes, [3])
	nb._kids_at = 15 * 60
	GameClock.model.minutes = 15.0 * 60.0
	for i in 60:
		if nb.kids_present:
			break
		await wait_physics_frames(1)
	assert_true(GameState.friends_nearby, "os amigos estão no portão")
	EventBus.interaction_performed.emit(&"amigos")
	await wait_physics_frames(3)
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	EventBus.dialog_finished.emit()
	await wait_physics_frames(3)
	var menu := street.get_node("ChoiceMenu") as ChoiceMenu
	menu.choose(1)
	await wait_physics_frames(3)
	var album := street.get_node("AlbumScreen") as AlbumScreen
	assert_true(album.is_open())
	assert_eq(album.mode, &"reveal", "a figurinha trocada aparece")
	assert_true(GameState.album.dupes.is_empty(), "a repetida foi dada")
	album.close()
