extends GutTest
## Escrivaninha e desenhos do PR #89: folha (lógica pura), tela de desenho, entrega à mãe e à vó, galeria e save.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var desk: DeskController

func before_each():
	GameSettings.run_intro = false
	GameSettings.cutscene_time_scale = 40.0
	GameState.start_new_game()
	GameState.rain_start_minute = -1

func after_each():
	GameState.start_new_game()

func _enter_room() -> void:
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	await wait_physics_frames(3)
	GameState.rain_start_minute = -1
	GameState.morning.reset(false)
	manager.go_to(&"quarto")
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	desk = street.get_node("DeskController")

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _sit() -> void:
	EventBus.interaction_performed.emit(&"quarto:escrivaninha")
	await _wait_until(func(): return desk.screen.is_open())

# --- a folha (lógica pura) ---

func test_folha_vazia_nao_e_aceita():
	var book := DrawingBook.new()
	assert_true(book.is_empty())
	assert_eq(book.keep(&"mae")["reason"], "vazia")
	assert_eq(book.count(), 0)

func test_riscar_guardar_e_esvaziar_o_rascunho():
	var book := DrawingBook.new()
	book.paint(Vector2i(10, 10), Vector2i(40, 30), 1)
	assert_false(book.is_empty())
	assert_eq(book.draft.get_pixel(10, 10), DrawingBook.PALETTE[1])
	var r := book.keep(&"avo")
	assert_true(r["ok"])
	assert_eq(book.count(), 1)
	assert_eq(book.pages[0]["target"], &"avo")
	assert_true(book.is_empty(), "o rascunho esvazia depois de entregar")
	assert_eq(book.keep(&"avo")["reason"], "vazia", "sem presente repetido por tecla mantida")

func test_a_mesma_folha_nao_vale_duas_vezes_seguidas():
	var book := DrawingBook.new()
	book.paint(Vector2i(5, 5), Vector2i(20, 5), 2)
	book.keep(&"mae")
	book.draft = book.pages[0]["image"].duplicate()          # alguém "recarrega" a mesma folha
	assert_eq(book.keep(&"mae")["reason"], "repetido")
	assert_eq(book.count(), 1)

func test_borracha_apaga_e_pontos_fora_da_folha_sao_ignorados():
	var book := DrawingBook.new()
	book.paint(Vector2i(10, 10), Vector2i(30, 10), 0)
	book.paint(Vector2i(10, 10), Vector2i(30, 10), DrawingBook.ERASER)
	assert_true(book.is_empty())
	book.paint(Vector2i(-20, -20), Vector2i(500, 400), 0)      # não estoura
	assert_false(book.is_empty())

func test_save_guarda_as_folhas_e_o_rascunho():
	var book := DrawingBook.new()
	book.paint(Vector2i(10, 10), Vector2i(60, 50), 3)
	book.keep(&"colecao")
	book.paint(Vector2i(70, 70), Vector2i(90, 90), 4)       # rascunho em andamento
	var other := DrawingBook.new()
	other.from_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_eq(other.count(), 1)
	assert_eq(other.pages[0]["target"], &"colecao")
	assert_eq(other.pages[0]["image"].get_pixel(10, 10), DrawingBook.PALETTE[3])
	assert_eq(other.draft.get_pixel(70, 70), DrawingBook.PALETTE[4])
	assert_true(other.pages[0]["image"].get_data() == book.pages[0]["image"].get_data())

func test_limite_de_folhas_descarta_as_mais_antigas():
	var book := DrawingBook.new()
	for i in DrawingBook.MAX_PAGES + 3:
		book.paint(Vector2i(i, 0), Vector2i(i, 20), 0)
		book.keep(&"colecao")
	assert_eq(book.count(), DrawingBook.MAX_PAGES)

# --- na cena ---

func test_o_quarto_tem_cadeira_mesa_papel_e_o_acesso_por_cima():
	await _enter_room()
	var e := manager.interior.entities
	assert_not_null(e.get_node_or_null("cadeira_mesa"))
	assert_not_null(e.get_node_or_null("escrivaninha"))
	assert_not_null(e.get_node_or_null("papel_mesa"))
	var node := manager.interior.objects.get_node("quarto_escrivaninha") as Interactable
	assert_lte(node.position.y, 138.0, "acesso por cima da cadeira")

func test_sentar_desenhar_e_dar_para_a_mae_com_retrato_e_sem_mexer_na_mochila():
	await _enter_room()
	var before := GameState.inventory.items()
	await _sit()
	assert_true(desk.screen.is_open())
	assert_true(GameClock.holds.has(&"desenho"))
	var p := street.player
	assert_true(p.in_cutscene)
	desk.screen.select_tool(2)
	desk.screen.stroke(Vector2i(20, 20), Vector2i(80, 60))
	assert_false(GameState.drawings.is_empty())
	var r := desk.screen.do_action(&"mae")
	assert_true(r["ok"])
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	assert_string_contains((street.get_node("DialogBox") as DialogBox).text_flat, "geladeira")
	assert_eq(GameState.drawings.count_for(&"mae"), 1)
	assert_false(GameClock.holds.has(&"desenho"))
	assert_false(p.in_cutscene, "o controle volta")
	assert_eq(GameState.inventory.items(), before)

func test_entregar_sem_desenhar_mostra_aviso_e_nao_cria_presente():
	await _enter_room()
	await _sit()
	var r := desk.screen.do_action(&"avo")
	assert_false(r["ok"])
	assert_true(desk.screen.is_open())
	assert_eq(desk.screen.message, "Faça um desenho primeiro.")
	assert_eq(GameState.drawings.count(), 0)
	desk.screen.stroke(Vector2i(5, 5), Vector2i(30, 30))
	desk.screen.do_action(&"avo")
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	assert_string_contains((street.get_node("DialogBox") as DialogBox).text_flat, "cama")
	assert_eq(GameState.drawings.count(), 1)

func test_sair_com_esc_conserva_o_rascunho_e_devolve_o_controle_em_piso_livre():
	await _enter_room()
	await _sit()
	desk.screen.stroke(Vector2i(10, 10), Vector2i(50, 50))
	desk.screen.do_action(&"voltar")
	await _wait_until(func(): return not street.player.in_cutscene)
	assert_false(street.player.in_cutscene)
	assert_false(GameState.drawings.is_empty(), "rascunho conservado")
	assert_eq(GameState.drawings.count(), 0)
	var pos := manager.interior.entities.to_local(street.player.global_position)
	assert_lt(pos.y, 140.0, "fora do bloco da cadeira")
	await _sit()
	assert_false(GameState.drawings.is_empty(), "o rascunho volta ao sentar de novo")

func test_nao_senta_durante_a_manha_antes_da_rotina():
	await _enter_room()
	GameState.morning.reset(true)
	EventBus.interaction_performed.emit(&"quarto:escrivaninha")
	await wait_physics_frames(3)
	assert_false(desk.screen.is_open())

func test_galeria_no_caderno_mostra_as_folhas_e_navega():
	await _enter_room()
	GameState.drawings.paint(Vector2i(10, 10), Vector2i(50, 50), 0)
	GameState.drawings.keep(&"mae")
	GameState.drawings.paint(Vector2i(30, 10), Vector2i(90, 60), 1)
	GameState.drawings.keep(&"colecao")
	var pockets := street.get_node("PocketScreens") as PocketScreens
	pockets.open(&"caderno")
	pockets.open_gallery()
	assert_eq(pockets.mode, &"desenhos")
	assert_eq(pockets.drawing_page, 1, "começa no mais recente")
	pockets.turn_drawing(1)
	assert_eq(pockets.drawing_page, 0)
	pockets.close()

func test_novo_jogo_zera_os_desenhos():
	GameState.drawings.paint(Vector2i(1, 1), Vector2i(9, 9), 0)
	GameState.drawings.keep(&"mae")
	GameState.start_new_game()
	assert_eq(GameState.drawings.count(), 0)
	assert_true(GameState.drawings.is_empty())
