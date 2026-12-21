extends GutTest
## O fim do dia novo (PR #82): título ilustrado, motivo, paciência, bolso paginado, chinelo e o botão por causa.

const STREET := preload("res://src/world/street.tscn")
const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
var street: Street
var screen: DayEndScreen

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	screen = street.get_node("DayEndScreen")
	screen.input_delay_ms = 0
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(3)

func after_each():
	GameState.start_new_game()

func test_fica_acima_do_escurecimento_da_soneca():
	assert_eq(screen.layer, 9)
	var bedroom := street.get_node("BedroomController") as BedroomController
	assert_gt(screen.layer, 8, "a luz da soneca usa a camada 8")
	assert_not_null(bedroom)

func test_as_quatro_causas_trocam_motivo_e_botao():
	var expected := {
		&"sleep": ["só abriu o olho", "Acordar no dia seguinte"],
		&"home": ["Hora do jantar", "Dormir e começar outro dia"],
		&"sunset": ["Escureceu", "Dormir e começar outro dia"],
		&"patience": ["perdeu a paciência", "Entrar e começar outro dia"],
	}
	for why in expected:
		screen._show_summary(why)
		assert_true(screen.visible)
		assert_string_contains(screen.motive, expected[why][0])
		assert_eq(screen.action_text, expected[why][1], String(why))
		for text in [screen.motive, screen.action_text]:
			assert_lte(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 2 * 300.0, "cabe em duas linhas")
	screen.visible = false

func test_titulo_com_o_numero_do_dia_em_algarismos_ilustrados():
	var tex := load("res://assets/ui/recados/ui_dias.png") as Texture2D
	assert_eq(tex.get_size(), Vector2(180, 27), "10 algarismos de 18×27")
	GameState.day = 12
	screen._show_summary(&"home")
	assert_eq(screen.title_text, "Fim do dia 12")
	assert_eq(screen.day_number, 12)
	GameState.day = 1234
	screen._show_summary(&"home")
	assert_gt(str(screen.day_number).length(), DayEndScreen.MAX_DIGITS, "4+ algarismos usam a fonte")

func test_barra_de_paciencia_tem_dez_segmentos():
	GameState.patience.reset(75.0)
	screen._show_summary(&"home")
	assert_eq(screen.lit_segments(), roundi(GameState.patience.ratio() * 10.0))
	GameState.patience.reset(0.0)
	screen._show_summary(&"patience")
	assert_eq(screen.lit_segments(), 0)
	GameState.patience.reset(GameState.patience.max_value)
	screen._show_summary(&"home")
	assert_eq(screen.lit_segments(), 10)

func test_bolso_cheio_pagina_sem_passar_do_cartao():
	for id in [&"sacola_compras", &"lista_vo", &"cartao_telefonico", &"gude", &"figurinha", &"pedra", &"chiclete", &"picole", &"manga", &"pirulito", &"pacoca", &"geladinho"]:
		GameState.inventory.add(id, 3)
	screen._show_summary(&"sunset")
	assert_gt(screen.pocket_pages.size(), 1, "muita coisa: várias páginas")
	for page in screen.pocket_pages:
		assert_lte(FONT.get_string_size(page, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, DayEndScreen.POCKET_WIDTH, page)
	var joined := " ".join(screen.pocket_pages)
	for id in GameState.inventory.items():
		assert_string_contains(joined, ItemDB.find(id).display_name, "todos os itens continuam disponíveis")
	screen.turn_pocket(1)
	assert_eq(screen.pocket_page, 1)
	screen.turn_pocket(screen.pocket_pages.size() - 1)
	assert_eq(screen.pocket_page, 0, "dá a volta")

func test_bolso_vazio_e_chinelo_por_estado():
	screen._show_summary(&"home")
	assert_eq(screen.pocket_pages, ["nada"])
	assert_eq(screen.chinelo_text, "Inteiro")
	GameState.chinelo.state = ChineloQuest.BROKEN
	screen._show_summary(&"home")
	assert_string_contains(screen.chinelo_text, "Arrebentado")
	GameState.chinelo.state = ChineloQuest.FIXED
	screen._show_summary(&"home")
	assert_eq(screen.chinelo_text, "Consertado!")

func test_teclas_viram_a_pagina_e_e_continua_um_dia_so():
	for id in [&"sacola_compras", &"lista_vo", &"cartao_telefonico", &"gude", &"figurinha", &"pedra", &"chiclete", &"picole", &"manga", &"pirulito"]:
		GameState.inventory.add(id, 3)
	screen._show_summary(&"home")
	var day := GameState.day
	var right := InputEventAction.new()
	right.action = "move_right"
	right.pressed = true
	screen._unhandled_input(right)
	assert_eq(screen.pocket_page, 1 % screen.pocket_pages.size())
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	screen._unhandled_input(e)
	await wait_physics_frames(3)
	assert_eq(GameState.day, day + 1)
	assert_false(screen.visible)

func test_mouse_no_botao_continua_e_nas_setas_vira_a_pagina():
	for id in [&"sacola_compras", &"lista_vo", &"cartao_telefonico", &"gude", &"figurinha", &"pedra", &"chiclete", &"picole", &"manga", &"pirulito"]:
		GameState.inventory.add(id, 3)
	screen._show_summary(&"home")
	var canvas: Control = null
	for c in screen.get_children():
		if c is Control:
			canvas = c
	var arrows := screen._pocket_arrows()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = arrows.position + Vector2(20, 4)         # a seta da direita
	canvas.gui_input.emit(click)
	assert_eq(screen.pocket_page, 1 % screen.pocket_pages.size())
	var day := GameState.day
	var on_button := InputEventMouseButton.new()
	on_button.button_index = MOUSE_BUTTON_LEFT
	on_button.pressed = true
	on_button.position = screen.button_rect().get_center()
	canvas.gui_input.emit(on_button)
	assert_eq(GameState.day, day + 1)

func test_resumo_legivel_depois_de_dormir():
	var manager := street.get_node("AreaManager") as AreaManager
	manager.go_to(&"quarto")
	for i in 200:
		if manager.current == &"quarto" and not manager.busy:
			break
		await wait_physics_frames(1)
	var menu := street.get_node("ChoiceMenu") as ChoiceMenu
	EventBus.interaction_performed.emit(&"quarto:cama")
	for i in 100:
		if menu.is_open():
			break
		await wait_physics_frames(1)
	menu.choose(0)
	for i in 800:
		if GameClock.day_over:
			break
		await wait_physics_frames(1)
	assert_true(screen.visible)
	assert_eq(screen.reason, &"sleep")
	assert_eq(screen.action_text, "Acordar no dia seguinte")
	assert_true(GameState.sleeping)
