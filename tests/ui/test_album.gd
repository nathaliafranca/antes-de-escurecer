extends GutTest
## Álbum de figurinhas (PR #68): sorteio, repetidas, troca, selos, caderno e save.

const STREET := preload("res://src/world/street.tscn")

func before_each():
	SaveStore.path = "user://teste_album.json"
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameSettings.album_auto_open = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameSettings.album_auto_open = false
	GameState.start_new_game()

# --- lógica pura ---

func test_a_arte_tem_vinte_e_quatro_figurinhas_em_tres_paginas():
	assert_eq(StickerAlbum.NAMES.size(), StickerAlbum.COUNT)
	assert_eq(StickerAlbum.COUNT, StickerAlbum.PER_PAGE * StickerAlbum.PAGES)
	assert_eq(StickerAlbum.page_of(0), 0)
	assert_eq(StickerAlbum.page_of(8), 1)
	assert_eq(StickerAlbum.page_of(23), 2)
	assert_eq(load("res://assets/ui/album/ui_figurinhas.png").get_size(), Vector2(48 * 24, 56))
	var names: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/ui/album/ui_figurinhas.json"))["order"]
	assert_eq(names, StickerAlbum.NAMES, "a ordem da arte é a do álbum")

func test_nova_espera_colar_e_repetida_vai_para_a_troca():
	var a := StickerAlbum.new()
	assert_true(a.receive(5))
	assert_eq(a.pending, [5])
	assert_false(a.receive(5), "repetida (já está esperando)")
	assert_eq(a.dupes, [5])
	a.paste(5)
	assert_true(a.pasted.has(5))
	assert_false(a.receive(5), "repetida de uma colada")
	assert_eq(a.dupes, [5, 5])

func test_colar_so_vale_para_o_que_estava_esperando():
	var a := StickerAlbum.new()
	assert_false(a.paste(7)["ok"])
	assert_eq(a.total_pasted(), 0)

func test_selo_da_pagina_uma_vez_e_album_completo_uma_vez():
	var a := StickerAlbum.new()
	var pages_done: Array = []
	var album_done: Array = []
	a.page_completed.connect(func(p): pages_done.append(p))
	a.album_completed.connect(func(): album_done.append(true))
	for id in StickerAlbum.COUNT:
		a.receive(id)
		a.paste(id)
	assert_eq(pages_done, [0, 1, 2])
	assert_eq(album_done.size(), 1)
	assert_true(a.is_complete())
	# receber e "colar" de novo não repete recompensa
	a.receive(3)
	assert_false(a.paste(3)["ok"])
	assert_eq(pages_done.size(), 3)

func test_troca_da_a_repetida_e_traz_uma_que_falta():
	var a := StickerAlbum.new()
	a.receive(1)
	a.paste(1)
	a.receive(1)                       # repetida
	assert_true(a.can_trade())
	var res := a.trade(1)              # procurando a partir da página 2
	assert_eq(res["gave"], 1)
	assert_eq(StickerAlbum.page_of(res["got"]), 1)
	assert_true(a.dupes.is_empty())
	assert_true(res["got"] in a.pending)
	assert_false(a.can_trade(), "sem repetida não troca")

func test_save_do_album_ida_e_volta():
	var a := StickerAlbum.new()
	for id in [0, 1, 9]:
		a.receive(id)
		a.paste(id)
	a.receive(4)
	a.receive(0)
	var b := StickerAlbum.new()
	b.from_dict(JSON.parse_string(JSON.stringify(a.to_dict())))
	assert_eq(b.pasted.keys(), a.pasted.keys())
	assert_eq(b.pending, [4])
	assert_eq(b.dupes, [0])

# --- jogo ---

func test_pacote_da_mochila_vira_uma_figurinha_so_e_nao_sorteia_de_novo_ao_recarregar():
	GameState.rng.seed = 42
	GameState.inventory.add(&"figurinha", 2)            # save antigo: 2 unidades = 2 pacotes
	var r1 := GameState.open_sticker_pack()
	assert_true(r1["ok"])
	assert_eq(GameState.inventory.count(&"figurinha"), 1, "gasta um pacote só")
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	var before := GameState.album.to_dict()
	GameState.start_new_game()
	GameState.import_progress(data)
	assert_eq(GameState.album.to_dict(), before, "recarregar não sorteia nem duplica")
	assert_eq(GameState.inventory.count(&"figurinha"), 1)

func test_sem_pacote_nao_abre():
	assert_false(GameState.open_sticker_pack()["ok"])

func test_colar_pelo_jogo_registra_selo_e_lembranca_uma_vez():
	for id in range(0, 8):
		GameState.album.receive(id)
	for id in range(0, 8):
		GameState.paste_sticker(id)
	assert_true(GameState.album.seals.has(0))
	assert_true(&"album_pagina_1" in GameState.notebook_events)
	var count := GameState.notebook_events.count(&"album_pagina_1")
	GameState.paste_sticker(3)
	assert_eq(GameState.notebook_events.count(&"album_pagina_1"), count)
	for id in range(8, 24):
		GameState.album.receive(id)
		GameState.paste_sticker(id)
	assert_true(&"album_completo" in GameState.notebook_events)
	assert_true("O álbum de férias completo!" in Memories.unlocked(GameState.notebook_events))

func _album() -> AlbumScreen:
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	return street.get_node("AlbumScreen")

func test_tela_abre_pacote_revela_e_cola_com_animacao():
	var album := await _album()
	GameState.inventory.add(&"figurinha", 1)
	GameState.rng.seed = 7
	album.open(0)
	assert_eq(album.mode, &"page")
	album.confirm()                              # abre o pacote
	assert_eq(album.mode, &"opening")
	assert_eq(GameState.inventory.count(&"figurinha"), 0)
	album.advance(AlbumScreen.OPEN_SECONDS + 0.01)
	assert_eq(album.mode, &"reveal")
	assert_true(album.pick_new)
	var id := album.pick_id
	album.confirm()
	assert_eq(album.mode, &"glue")
	album.advance(AlbumScreen.GLUE_SECONDS + 0.01)
	assert_eq(album.mode, &"page")
	assert_true(GameState.album.pasted.has(id))
	assert_eq(album.page, StickerAlbum.page_of(id))
	album.close()

func test_tela_repetida_guarda_para_troca():
	var album := await _album()
	GameState.album.receive(2)
	GameState.album.paste(2)
	GameState.inventory.add(&"figurinha", 1)
	GameState.rng.seed = 1
	var rolled := StickerAlbum.pick(_seed_like(1))
	# força o sorteio da repetida
	GameState.rng.seed = 1
	album.open(0)
	GameState.album.receive(2)                   # simula: a figurinha sorteada já era conhecida
	album.pick_id = 2
	album.pick_new = false
	album._reveal(2, false, false)
	album.confirm()
	assert_eq(album.mode, &"page")
	assert_string_contains(album.message, "repetida")
	assert_gt(GameState.album.dupes.size(), 0)
	album.close()

func _seed_like(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r

func test_troca_so_com_os_amigos_por_perto():
	var album := await _album()
	GameState.album.receive(6)
	GameState.album.paste(6)
	GameState.album.receive(6)                 # repetida
	album.open(0)
	GameState.friends_nearby = false
	album.trade()
	assert_string_contains(album.message, "precisam estar aqui")
	assert_eq(GameState.album.dupes.size(), 1)
	GameState.friends_nearby = true
	album.trade()
	assert_eq(album.mode, &"reveal")
	assert_eq(GameState.album.dupes.size(), 0)
	album.close()

func test_fechar_no_meio_da_revelacao_guarda_a_figurinha_para_colar_depois():
	var album := await _album()
	GameState.album.receive(11)
	album.open()
	assert_eq(album.mode, &"reveal", "a que sobrou volta à tela")
	assert_eq(album.pick_id, 11)
	album.close()
	assert_true(11 in GameState.album.pending, "continua esperando")

func test_mastigar_chiclete_abre_o_pacote_no_album_so_uma_vez():
	GameSettings.album_auto_open = true
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	GameState.inventory.add(&"chiclete", 1)
	GameState.energy.value = 10.0
	var pockets := street.get_node("PocketScreens") as PocketScreens
	pockets.open(&"mochila")
	pockets.cursor = pockets.entries().find(&"chiclete")
	pockets.use_selected()
	var album := street.get_node("AlbumScreen") as AlbumScreen
	assert_true(album.is_open())
	assert_eq(album.mode, &"opening")
	assert_eq(GameState.inventory.count(&"figurinha"), 0, "o pacote abriu na hora")
	assert_eq(GameState.album.pending.size() + GameState.album.dupes.size(), 1, "uma figurinha só")
	album.close()

func test_caderno_mostra_o_album_e_abre_com_E():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(4)
	var pockets := street.get_node("PocketScreens") as PocketScreens
	pockets.open(&"caderno")
	pockets._open_album()
	assert_false(pockets.is_open())
	assert_true((street.get_node("AlbumScreen") as AlbumScreen).is_open())
	(street.get_node("AlbumScreen") as AlbumScreen).close()
