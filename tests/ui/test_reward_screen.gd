extends GutTest
## Tela de recompensa reutilizável (PR #18).

const SCREEN := preload("res://src/ui/reward/reward_screen.tscn")
const CHINELO: RewardData = preload("res://data/rewards/chinelo_consertado.tres")
var screen: RewardScreen
var closed: Array = []

func before_each():
	GameClock.holds.clear()
	screen = SCREEN.instantiate()
	screen.input_delay_ms = 0
	add_child_autofree(screen)
	closed = []
	EventBus.reward_closed.connect(_on_closed)
	await get_tree().process_frame

func after_each():
	if EventBus.reward_closed.is_connected(_on_closed):
		EventBus.reward_closed.disconnect(_on_closed)
	EventBus.dialog_finished.emit()
	GameClock.holds.clear()

func _on_closed(id: StringName) -> void:
	closed.append(id)

func _confirm(keycode: Key = KEY_NONE) -> void:
	var ev: InputEvent
	if keycode == KEY_NONE:
		var a := InputEventAction.new()
		a.action = "interact"
		a.pressed = true
		ev = a
	else:
		var k := InputEventKey.new()
		k.physical_keycode = keycode
		k.pressed = true
		ev = k
	screen._unhandled_input(ev)

func _custom(id: String) -> RewardData:
	var r := RewardData.new()
	r.id = StringName(id)
	r.title = "Título %s" % id
	r.message = "Mensagem"
	return r

# --- medidas do painel ---

func test_painel_268x134_centralizado_com_margens_de_8():
	EventBus.reward_requested.emit(CHINELO)
	assert_true(screen.visible)
	assert_eq(screen.panel.size, Vector2(268, 134))
	assert_eq(screen.panel.position, Vector2(106, 68), "centro da tela de 480×270")
	assert_eq(screen.panel.texture, load("res://assets/ui/ui_painel_recompensa.png"))
	assert_eq([screen.panel.patch_margin_left, screen.panel.patch_margin_top,
			screen.panel.patch_margin_right, screen.panel.patch_margin_bottom], [8, 8, 8, 8])
	assert_eq(screen.panel.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)

func test_ilustracao_48x48_no_alto_e_centralizada():
	EventBus.reward_requested.emit(CHINELO)
	assert_eq(screen.icon.size, Vector2(48, 48))
	assert_eq(screen.icon.texture, load("res://assets/ui/ui_chinelo_consertado.png"))
	assert_eq(screen.icon.position.x + 24.0, 134.0, "centro do painel de 268")

func test_textos_da_recompensa_do_chinelo():
	EventBus.reward_requested.emit(CHINELO)
	assert_eq(screen.title_label.text, "Chinelo consertado!")
	assert_eq(screen.message_label.text, "Velocidade restaurada")
	assert_eq(screen.kicker_label.text, "TEC, TEC, TEC!")
	assert_eq(screen.confirm_label.text, "[E] Continuar")

func test_fonte_varanda_12_e_24_e_cores():
	EventBus.reward_requested.emit(CHINELO)
	var varanda := load("res://assets/fonts/varanda.fnt")
	for l in [screen.kicker_label, screen.title_label, screen.message_label, screen.confirm_label]:
		assert_eq(l.get_theme_font("font"), varanda, l.name)
		assert_eq(l.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(screen.title_label.get_theme_font_size("font_size"), 24)
	assert_eq(screen.message_label.get_theme_font_size("font_size"), 12)
	assert_eq(screen.title_label.get_theme_color("font_color"), Color("FFDA7B"))
	assert_eq(screen.title_label.horizontal_alignment, HORIZONTAL_ALIGNMENT_CENTER)

func test_brilhos_de_4_quadros_16x16_animam():
	EventBus.reward_requested.emit(CHINELO)
	var sparkles: Array = screen.panel.get_children().filter(func(c): return String(c.name).begins_with("Sparkle"))
	assert_gte(sparkles.size(), 4)
	var first: Rect2 = sparkles[0].texture.region
	assert_eq(first.size, Vector2(16, 16))
	screen._process(0.2)
	assert_ne(sparkles[0].texture.region.position.x, first.position.x, "mudou de quadro")
	var regions := {}
	for i in 12:
		screen._process(0.13)
		regions[sparkles[0].texture.region.position.x] = true
	assert_eq(regions.size(), 4, "passa pelos 4 quadros (0, 16, 32, 48)")

func test_recompensa_sem_kicker_esconde_a_linha():
	EventBus.reward_requested.emit(_custom("outra"))
	assert_false(screen.kicker_label.visible)

# --- confirmar ---

func test_e_e_espaco_confirmam_e_avisam_com_o_id():
	for key in [KEY_E, KEY_SPACE]:
		EventBus.reward_requested.emit(CHINELO)
		assert_true(screen.visible)
		_confirm(key)
		assert_false(screen.visible, "fecha com %s" % key)
	assert_eq(closed, [&"chinelo_consertado", &"chinelo_consertado"])

func test_outras_teclas_nao_fecham():
	EventBus.reward_requested.emit(CHINELO)
	_confirm(KEY_A)
	assert_true(screen.visible)

func test_ignora_a_tecla_logo_depois_de_aparecer():
	screen.input_delay_ms = 5000
	EventBus.reward_requested.emit(CHINELO)
	_confirm()
	assert_true(screen.visible)
	assert_eq(closed, [])

func test_fechada_ignora_a_tecla():
	_confirm()
	assert_eq(closed, [])

# --- relógio, diálogo e fila ---

func test_relogio_fica_retido_enquanto_aberta_e_solta_ao_fechar():
	EventBus.reward_requested.emit(CHINELO)
	assert_true(GameClock.holds.has(&"reward"))
	assert_true(GameClock.is_stopped())
	var before := GameClock.model.minutes
	GameClock.tick(50.0)
	assert_eq(GameClock.model.minutes, before)
	_confirm()
	assert_false(GameClock.holds.has(&"reward"))

func test_espera_o_dialogo_fechar_antes_de_aparecer():
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	EventBus.reward_requested.emit(CHINELO)
	assert_false(screen.visible, "o diálogo vem primeiro")
	assert_eq(screen.queued(), 1)
	EventBus.dialog_finished.emit()
	assert_true(screen.visible)
	assert_eq(screen.queued(), 0)

func test_varias_recompensas_entram_numa_fila_em_ordem():
	EventBus.reward_requested.emit(_custom("a"))
	EventBus.reward_requested.emit(_custom("b"))
	assert_eq(screen.title_label.text, "Título a")
	assert_eq(screen.queued(), 1)
	_confirm()
	assert_true(screen.visible, "a segunda aparece")
	assert_eq(screen.title_label.text, "Título b")
	_confirm()
	assert_false(screen.visible)
	assert_eq(closed, [&"a", &"b"])

func test_serve_para_outras_missoes_sem_mudar_a_tela():
	var other := _custom("outra_missao")
	other.kicker = "OBRIGADO!"
	other.confirm_text = "[E] Fechar"
	EventBus.reward_requested.emit(other)
	assert_eq(screen.title_label.text, "Título outra_missao")
	assert_eq(screen.confirm_label.text, "[E] Fechar")
	assert_eq(screen.kicker_label.text, "OBRIGADO!")
	_confirm()
	assert_eq(closed, [&"outra_missao"])

func test_nova_recompensa_nula_e_ignorada():
	EventBus.reward_requested.emit(null)
	assert_false(screen.visible)

func test_troca_de_dia_fecha_a_tela_e_limpa_a_fila_sem_avisar_a_missao():
	EventBus.reward_requested.emit(_custom("a"))
	EventBus.reward_requested.emit(_custom("b"))
	EventBus.day_started.emit(2)
	assert_false(screen.visible)
	assert_eq(screen.queued(), 0)
	assert_eq(closed, [])
	assert_false(GameClock.holds.has(&"reward"))
