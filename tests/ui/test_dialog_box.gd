extends GutTest
## A caixa de diálogo (PR #12): medidas, fonte, retrato, rodapé, digitação, paginação e teclas.

const DIALOG := preload("res://src/ui/dialogs/dialog_box.tscn")
var box: DialogBox
var finished := 0

func before_each():
	GameSettings.dialog_chars_per_second = 0.0
	box = DIALOG.instantiate()
	add_child_autofree(box)
	finished = 0
	EventBus.dialog_finished.connect(_on_finished)
	await get_tree().process_frame

func after_each():
	if EventBus.dialog_finished.is_connected(_on_finished):
		EventBus.dialog_finished.disconnect(_on_finished)
	GameSettings.dialog_chars_per_second = 0.0
	EventBus.dialog_finished.emit()     # destrava o relógio se o teste deixou algo aberto

func _on_finished() -> void:
	finished += 1

func _press(keycode: Key = KEY_NONE) -> void:
	var ev: InputEvent
	if keycode == KEY_NONE:
		var action := InputEventAction.new()
		action.action = "interact"
		action.pressed = true
		ev = action
	else:
		var key := InputEventKey.new()
		key.physical_keycode = keycode
		key.pressed = true
		ev = key
	box._unhandled_input(ev)

func _say(lines: Variant) -> void:
	EventBus.dialog_requested.emit(lines)

# --- medidas do painel com retrato ---

func test_painel_com_retrato_segue_as_medidas_do_codex():
	_say([DialogLine.say(&"mae", "Oi, meu bem!")])
	assert_true(box.visible)
	assert_eq(box.panel.position, Vector2(12, 173))
	assert_eq(box.panel.size, Vector2(456, 88))
	assert_eq(box.panel.position.y + box.panel.size.y, 261.0, "9 px de folga no rodapé de 270")
	assert_eq(box.portrait_frame.position, Vector2(12, 16))
	assert_eq(box.portrait.position, Vector2(16, 20))
	assert_eq(box.name_label.position, Vector2(80, 3))
	assert_eq(box.pipa.position, Vector2(425, 8))
	assert_eq(box.separator.position, Vector2(80, 28))
	assert_eq(box.separator.size.x, 358.0)
	assert_eq(box.label.position, Vector2(80, 34))
	for n in [box.portrait_frame, box.portrait, box.name_label, box.separator, box.pipa]:
		assert_true(n.visible)

func test_nome_identificacao_e_retrato_da_mae():
	_say([DialogLine.say(&"mae", "Oi, meu bem!")])
	assert_eq(box.name_label.text, "Mãe")
	assert_eq(box.tag_label.text, "Em casa")
	assert_eq(box.current_speaker, &"mae")
	assert_eq(box.portrait.texture, DialogSpeakers.portrait(&"mae"))
	assert_eq(box.name_label.get_theme_color("font_color"), Color("FFDA7B"))
	assert_gt(box.tag_label.position.x, box.name_label.position.x + 20.0, "a identificação vem depois do nome")

func test_avo_e_vendedor_tem_nome_tag_e_retrato_proprios():
	_say([DialogLine.say(&"avo", "Oi")])
	assert_eq([box.name_label.text, box.tag_label.text], ["Vó", "Em casa"])
	assert_eq(box.portrait.texture, DialogSpeakers.portrait(&"avo"))
	_say([DialogLine.say(&"vendeiro", "Bom dia")])
	assert_eq([box.name_label.text, box.tag_label.text], ["Vendedor", "Venda Sol"])
	assert_eq(box.portrait.texture, DialogSpeakers.portrait(&"vendeiro"))

# --- painel simples (mensagens do sistema) ---

func test_mensagem_do_sistema_usa_o_painel_sem_retrato():
	_say(PackedStringArray(["Você ganhou um saco de lixo."]))
	assert_eq(box.panel.position, Vector2(12, 197))
	assert_eq(box.panel.size, Vector2(456, 64))
	assert_eq(box.panel.position.y + box.panel.size.y, 261.0)
	assert_eq(box.label.position, Vector2(18, 12))
	for n in [box.portrait_frame, box.portrait, box.name_label, box.tag_label, box.separator, box.pipa]:
		assert_false(n.visible)
	assert_eq(box.current_speaker, &"")

func test_personagem_desconhecido_cai_no_painel_sem_retrato():
	_say([DialogLine.say(&"fantasma", "Buu")])
	assert_eq(box.panel.size, Vector2(456, 64))
	assert_false(box.portrait.visible)

# --- fonte ---

func test_usa_a_fonte_varanda_em_12_e_24_com_filtro_nearest():
	_say([DialogLine.say(&"mae", "Oi")])
	var varanda := load("res://assets/fonts/varanda.fnt")
	assert_eq(box.label.get_theme_font("font"), varanda)
	assert_eq(box.label.get_theme_font_size("font_size"), 12)
	assert_eq(box.name_label.get_theme_font("font"), varanda)
	assert_eq(box.name_label.get_theme_font_size("font_size"), 24)
	assert_eq(box.label.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)
	assert_eq(box.panel.texture_filter, CanvasItem.TEXTURE_FILTER_NEAREST)

func test_painel_e_nine_patch_com_margens_de_8():
	assert_eq(box.panel.texture, load("res://assets/ui/ui_dialog_box.png"))
	assert_eq([box.panel.patch_margin_left, box.panel.patch_margin_top,
			box.panel.patch_margin_right, box.panel.patch_margin_bottom], [8, 8, 8, 8])

# --- rodapé ---

func test_rodape_contador_tecla_e_seta():
	_say([DialogLine.say(&"mae", "Primeira."), DialogLine.say(&"mae", "Segunda.")])
	var footer_y := 88.0 - 21.0
	assert_eq(box.counter_label.text, "01 / 02")
	assert_eq(box.counter_label.position, Vector2(80, footer_y))
	assert_eq(box.keycap.position.x, 354.0)
	assert_eq(box.key_label.text, "E")
	assert_eq(box.arrow.position.x, 433.0)
	assert_eq(box.arrow.texture.region.size, Vector2(8, 8), "dois quadros de 8×8")
	assert_eq(box.action_label.text, "Continuar")
	_press()
	assert_eq(box.counter_label.text, "02 / 02")
	assert_eq(box.action_label.text, "Fechar", "última fala")

func test_rodape_do_painel_simples_fica_21_px_acima_da_base():
	_say(PackedStringArray(["Um aviso."]))
	assert_eq(box.counter_label.position, Vector2(18, 64.0 - 21.0))
	assert_eq(box.counter_label.text, "01 / 01")
	assert_eq(box.action_label.text, "Fechar")

# --- sequência mista (exemplo do M7) ---

func test_a_mae_fala_com_retrato_e_depois_a_mensagem_do_inventario_sem():
	_say(DialogLine.speech_lines(["\"Oi, meu bem! Leva esse saco de lixo.\"", "Você ganhou um saco de lixo."], &"mae"))
	assert_eq(box.panel.size, Vector2(456, 88))
	assert_true(box.portrait.visible)
	assert_eq(box.counter_label.text, "01 / 02")
	_press()
	assert_eq(box.panel.size, Vector2(456, 64), "a narração troca para o painel simples")
	assert_false(box.portrait.visible)
	assert_eq(box.text_flat, "Você ganhou um saco de lixo.")
	assert_eq(box.counter_label.text, "02 / 02")
	assert_eq(finished, 0)
	_press()
	assert_false(box.visible)
	assert_eq(finished, 1, "fecha uma vez só")

# --- digitação gradual e teclas ---

func test_digitacao_gradual_e_primeiro_toque_completa():
	GameSettings.dialog_chars_per_second = 5.0
	_say(DialogLine.speech_lines(["\"Uma frase um pouco comprida para ver o efeito.\"", "\"Segunda.\""], &"mae"))
	await get_tree().create_timer(0.2).timeout
	assert_true(box.is_typing())
	var total := box.label.text.length()
	assert_true(box.label.visible_characters >= 0 and box.label.visible_characters < total, "texto ainda aparecendo")
	assert_false(box.arrow.visible, "sem seta enquanto digita")
	_press()
	assert_false(box.is_typing())
	assert_eq(box.label.visible_characters, -1, "texto inteiro")
	assert_eq(box.counter_label.text, "01 / 02", "o primeiro toque só completa")
	_press()
	assert_eq(box.counter_label.text, "02 / 02", "o segundo avança")

func test_com_velocidade_zero_o_texto_aparece_inteiro():
	_say(PackedStringArray(["Tudo de uma vez."]))
	assert_false(box.is_typing())
	assert_eq(box.label.visible_characters, -1)

func test_e_e_espaco_completam_e_avancam():
	for key in [KEY_E, KEY_SPACE]:
		GameSettings.dialog_chars_per_second = 5.0
		_say(DialogLine.speech_lines(["\"Primeira fala um pouquinho maior.\"", "\"Segunda.\""], &"mae"))
		assert_true(box.is_typing())
		_press(key)
		assert_false(box.is_typing(), "toque 1 completa (%s)" % key)
		_press(key)
		assert_eq(box.counter_label.text, "02 / 02", "toque 2 avança (%s)" % key)
		assert_true(box.is_typing(), "a segunda fala também digita")
		_press(key)
		assert_false(box.is_typing(), "toque 3 completa a segunda (%s)" % key)
		_press(key)
		assert_false(box.visible, "toque 4 fecha (%s)" % key)

func test_outras_teclas_nao_fazem_nada():
	_say(PackedStringArray(["Um", "Dois"]))
	_press(KEY_A)
	assert_eq(box.counter_label.text, "01 / 02")

func test_fechada_ignora_as_teclas():
	_press()
	assert_false(box.visible)
	assert_eq(finished, 0)

# --- paginação ---

func test_fala_longa_vira_paginas_sem_avancar_o_contador():
	var long_text := " ".join(PackedStringArray(["Este é um texto bem comprido que precisa de várias páginas na caixa de diálogo."]).duplicate())
	long_text = long_text + " " + long_text + " " + long_text
	_say([DialogLine.say(&"avo", long_text)])
	assert_gt(box.page_count(), 1, "mais de uma página")
	assert_eq(box.counter_label.text, "01 / 01")
	assert_eq(box.action_label.text, "Continuar")
	assert_lte(box.label.text.split("\n").size(), 2, "no máximo duas linhas por página")
	var pages := box.page_count()
	for i in range(pages - 1):
		assert_eq(box.page_number(), i + 1)
		_press()
		assert_eq(box.counter_label.text, "01 / 01", "virar página não avança a fala")
		assert_eq(finished, 0)
	assert_eq(box.action_label.text, "Fechar", "última página")
	_press()
	assert_eq(finished, 1)

func test_pagina_interna_nao_pula_a_proxima_fala():
	var long_text := "palavra ".repeat(80)
	_say([DialogLine.say(&"mae", long_text), DialogLine.say(&"mae", "Fim.")])
	var pages := box.page_count()
	assert_gt(pages, 1)
	for i in range(pages - 1):
		_press()
	assert_eq(box.line_number(), 1, "ainda na primeira fala")
	_press()
	assert_eq(box.line_number(), 2)
	assert_eq(box.text_flat, "Fim.")

func test_texto_nunca_passa_da_largura_util():
	var font := load("res://assets/fonts/varanda.fnt") as Font
	_say([DialogLine.say(&"mae", "Esta é uma frase com várias palavras para testar a quebra de linha na largura útil de trezentos e cinquenta e oito pixels.")])
	for line in box.label.text.split("\n"):
		assert_lte(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, 358.0)

# --- compatibilidade e estado ---

func test_dialogos_antigos_so_com_texto_continuam_funcionando():
	_say(PackedStringArray(["Primeira.", "Segunda."]))
	assert_eq(box.line_count(), 2)
	assert_eq(box.text_flat, "Primeira.")
	_press()
	assert_eq(box.text_flat, "Segunda.")
	_press()
	assert_false(box.visible)
	assert_eq(finished, 1)

func test_abrir_de_novo_substitui_a_conversa():
	_say(PackedStringArray(["Antiga 1", "Antiga 2"]))
	_say(PackedStringArray(["Nova"]))
	assert_eq(box.text_flat, "Nova")
	assert_eq(box.line_count(), 1)

func test_conversa_vazia_nao_abre():
	_say(PackedStringArray())
	assert_false(box.visible)

func test_relogio_pausa_enquanto_aberta_e_solta_ao_fechar():
	_say(PackedStringArray(["Oi"]))
	assert_true(GameClock.paused)
	_press()
	assert_false(GameClock.paused)

func test_seta_pisca_com_dois_quadros_quando_o_texto_esta_pronto():
	_say(PackedStringArray(["Oi"]))
	assert_true(box.arrow.visible)
	var first: Rect2 = box.arrow.texture.region
	box._process(0.45)
	assert_ne(box.arrow.texture.region, first)
	assert_eq(box.arrow.texture.region.size, Vector2(8, 8))

func test_pipa_so_aparece_com_retrato():
	_say([DialogLine.say(&"mae", "Oi")])
	assert_true(box.pipa.visible)
	_say(PackedStringArray(["Sem retrato"]))
	assert_false(box.pipa.visible)
