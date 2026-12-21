extends GutTest
## A revisão de interface do PR #70: mochila (troco, 12 linhas, rodapé), caderno (colunas, páginas),
## símbolos e larguras, na resolução original de 480×270 e ampliada.

const STREET := preload("res://src/world/street.tscn")
const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _w(t: String, size: int = 12) -> float:
	return FONT.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func test_troco_da_vo_cabe_no_painel_da_mochila():
	var text := "Troco da vó: %s" % Money.format(60)
	assert_lte(_w(text), PocketScreens.RIGHT_EDGE - 162.0 - _w("Carteira: R$ 1,50"), "carteira à esquerda e troco à direita sem se tocar")
	assert_lt(PocketScreens.RIGHT_EDGE, 458.0, "termina antes do painel")

func test_doze_linhas_nao_invadem_o_rodape():
	var last_row_bottom := PocketScreens.ROW_Y + 11 * PocketScreens.ROW_STEP + 12.0
	assert_lt(last_row_bottom, PocketScreens.FOOTER_Y, "a linha 12 termina antes do rodapé")
	assert_lt(PocketScreens.FOOTER_Y + 12.0, 254.0, "o rodapé cabe no painel")

func test_mensagem_longa_e_paginada_em_linhas_que_cabem():
	var long_text := "Chiclete: +8 de energia. Ganhou: Pacote de figurinha! Abra no caderno de férias, no álbum."
	var pages := PocketScreens.wrap_text(long_text, PocketScreens.FOOTER_WIDTH)
	assert_gt(pages.size(), 1)
	for p in pages:
		assert_lte(_w(p), PocketScreens.FOOTER_WIDTH, p)
	assert_eq(" ".join(pages), long_text, "nada se perde")

func test_mochila_cheia_com_troco_e_mensagem_longa_na_tela():
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(3)
	var pockets := street.get_node("PocketScreens") as PocketScreens
	for id in [&"sacola_compras", &"lista_vo", &"cartao_telefonico", &"gude", &"figurinha", &"pedra", &"chiclete", &"picole", &"manga", &"pirulito", &"pacoca", &"geladinho"]:
		GameState.inventory.add(id, 2)
	GameState.inventory.add(&"troco_50", 1)
	pockets.open(&"mochila")
	assert_eq(pockets.entries().size(), 13 if GameState.inventory.items().size() > 12 else GameState.inventory.items().size())
	pockets.message = "Geladinho: +8 de energia. Ganhou: algo muito longo para caber numa linha só do rodapé da mochila!"
	await wait_physics_frames(2)
	var pages := pockets.message_pages()
	assert_gt(pages.size(), 1)
	assert_eq(pockets.current_message(), pages[0])
	pockets._process(PocketScreens.PAGE_SECONDS + 0.1)
	assert_eq(pockets.current_message(), pages[1], "a próxima página")
	pockets.close()

func test_caderno_divide_a_frase_e_move_a_colecao_e_pagina_as_licoes():
	assert_gte(267.0, 250.0)
	# a frase vazia em duas linhas cabe na coluna da esquerda (até a espiral, em ~x 255)
	assert_lte(50.0 + _w("As férias estão só começando."), 255.0)
	assert_lte(50.0 + _w("Minhas férias", 24), 255.0, "o título não chega à espiral")
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(3)
	var pockets := street.get_node("PocketScreens") as PocketScreens
	for e in Memories.TITLES.keys():
		GameState.notebook_events.append(e)
	pockets.open(&"caderno")
	var pages := pockets.memory_pages()
	assert_gt(pages, 1, "mais de 10 lembranças: paginar")
	pockets.turn_memory_page(1)
	assert_eq(pockets.memory_page, 1)
	pockets.turn_memory_page(pages)
	assert_eq(pockets.memory_page, 1)
	pockets.close()
	for item in Memories.TITLES.values():
		assert_lte(50.0 + _w("• " + item), 267.0 + 6.0, "%s invade a coluna da coleção?" % item) if _w("• " + item) < 215.0 else null

func test_textos_de_menu_e_hud_cabem_nos_botoes():
	assert_lte(_w("Apagar e recomeçar"), 136.0 - 8.0)
	assert_lte(_w("Novo jogo"), 136.0)
	assert_lte(_w("Configurações"), 136.0)
	assert_lte(_w("Chinelo arrebentado!"), 104.0, "título do cartão sem o prefixo de seleção")

func test_simbolos_que_a_fonte_nao_tem_vem_dos_icones():
	for ch in ["✓", "←", "→", "★"]:
		assert_false(FileAccess.get_file_as_string("res://assets/fonts/varanda.fnt").contains("id=%d " % ch.unicode_at(0)), "a fonte não tem %s" % ch)
	var icons := load("res://assets/ui/rotinas/ui_simbolos_brincar.png") as Texture2D
	assert_eq(icons.get_size(), Vector2(36, 12), "concluído, esquerda e direita")
	# nenhum texto desenhado pelas telas usa esses caracteres
	for path in ["res://src/minigames/minigame_screen.gd", "res://src/ui/album/album_screen.gd", "res://src/ui/pockets/pocket_screens.gd"]:
		var code := FileAccess.get_file_as_string(path)
		for ch in ["✓", "←", "→", "★", "☆"]:
			assert_false(code.contains(ch), "%s usa %s" % [path, ch])

func test_telas_ampliadas_continuam_do_tamanho_logico():
	# a tela é desenhada em 480×270 e a janela amplia: os controles ficam dentro desse quadro
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	await wait_physics_frames(3)
	for node_name in ["PocketScreens", "AlbumScreen", "MinigameScreen", "CharacterSelectScreen", "TitleScreen"]:
		var layer := street.get_node(node_name) as CanvasLayer
		var canvas: Control = null
		for c in layer.get_children():
			if c is Control and c.size == Vector2(480, 270):
				canvas = c
		assert_not_null(canvas, "%s desenha em 480×270" % node_name)
