extends GutTest
## Os diálogos dentro do jogo: quem fala em cada cena e o que fica sem retrato.

const STREET := preload("res://src/world/street.tscn")
var street: Street
var player: Player
var manager: AreaManager
var box: DialogBox

func before_each():
	GameSettings.dialog_chars_per_second = 0.0
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	manager = street.get_node("AreaManager")
	box = street.get_node("DialogBox")
	manager.fade_seconds = 0.0
	GameState.summons_schedule.clear()
	street.get_node("MotherController").roll_provider = func() -> float: return 0.99
	await wait_physics_frames(2)

func after_each():
	GameSettings.dialog_chars_per_second = 0.0      # não vaza a digitação para os outros testes
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_until(cond: Callable, max_frames: int = 150) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _close() -> void:
	var n := 0
	while box.visible and n < 8:
		await _press_interact()
		n += 1

func _enter(door: String, area: StringName) -> void:
	player.position = street.get_node("Objects/%s" % door).position
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return manager.current == area and not manager.busy)
	await wait_physics_frames(3)

func _object(area: String, key: String) -> Interactable:
	return manager.interior.objects.get_node("%s_%s" % [area, key])

func test_mae_pede_o_lixo_com_retrato_e_o_aviso_do_inventario_vem_sem():
	await _enter("casa", &"casa")
	assert_true(box.visible)
	assert_eq(box.current_speaker, &"mae")
	assert_eq(box.name_label.text, "Mãe")
	assert_true(box.portrait.visible)
	assert_string_contains(box.text_flat, "saco de lixo")
	assert_eq(box.counter_label.text, "01 / 02")
	await _press_interact()
	assert_eq(box.text_flat, "Você ganhou um saco de lixo.")
	assert_eq(box.current_speaker, &"")
	assert_false(box.portrait.visible, "mensagem do sistema sem rosto de NPC")
	assert_eq(box.counter_label.text, "02 / 02")

func test_avo_fala_com_o_retrato_dela():
	await _enter("casa", &"casa")
	await _close()
	var avo := _object("casa", "avo")
	player.position = avo.position + Vector2(24, 8)
	await wait_physics_frames(4)
	await _press_interact()
	assert_eq(box.current_speaker, &"avo")
	assert_eq(box.name_label.text, "Vó")
	assert_eq(box.tag_label.text, "Em casa")
	assert_true(box.portrait.visible)

## Seu Zé agora pergunta o que a criança quer: comprar guloseimas ou só bater papo.
func _talk_to_vendor() -> void:
	await _press_interact()
	var menu: ChoiceMenu = street.get_node("ChoiceMenu")
	var n := 0
	while not menu.is_open() and n < 60:
		await wait_physics_frames(1)
		n += 1
	menu.choose(1)
	await wait_physics_frames(3)

func test_vendedor_fala_com_retrato_e_a_narracao_da_venda_fica_sem():
	await _enter("mercearia", &"mercearia")
	var counter := _object("mercearia", "mercearia")
	player.position = counter.position + Vector2(0, 4)
	await wait_physics_frames(4)
	await _talk_to_vendor()
	# 1ª fala do vendedor é narração ("o dono está de olho no troco") e "(Compras: em breve.)"
	assert_eq(box.current_speaker, &"")
	assert_string_contains(box.text_flat, "troco")
	await _close()
	await _talk_to_vendor()      # 2ª conversa: a fala do vendedor, com retrato, depois a narração
	assert_eq(box.current_speaker, &"vendeiro")
	assert_eq(box.name_label.text, "Seu Zé")
	assert_eq(box.tag_label.text, "Venda Sol")
	assert_string_contains(box.text_flat, "caderneta")
	await _press_interact()
	assert_eq(box.current_speaker, &"")
	assert_string_contains(box.text_flat, "Compras: em breve")

func test_objetos_e_a_rua_continuam_narracao_sem_retrato():
	var vizinho: Node2D = street.get_node("Objects/vizinho")
	player.position = vizinho.position
	await wait_physics_frames(3)
	await _press_interact()
	assert_true(box.visible)
	assert_eq(box.current_speaker, &"")
	assert_eq(box.panel.size, Vector2(456, 64))
	assert_string_contains(box.text_flat, "vizinho")

func test_prompt_de_interacao_some_sob_a_caixa_e_volta_ao_fechar():
	var vizinho: Node2D = street.get_node("Objects/vizinho")
	player.position = vizinho.position
	await wait_physics_frames(3)
	var prompt: Label = street.get_node("HUD/Prompt")
	assert_true(prompt.visible)
	await _press_interact()
	assert_false(prompt.visible, "o prompt não fica atrás da caixa")
	await _close()
	assert_true(prompt.visible)

func test_dialogo_prende_o_jogador_e_pausa_o_relogio_com_a_caixa_nova():
	var vizinho: Node2D = street.get_node("Objects/vizinho")
	player.position = vizinho.position
	await wait_physics_frames(3)
	await _press_interact()
	assert_eq(player.get_node("StateMachine").current_state.name, &"Interacting")
	assert_true(GameClock.paused)
	await _close()
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")
	assert_false(GameClock.paused)

func test_digitando_o_primeiro_e_completa_e_o_segundo_avanca_no_jogo():
	GameSettings.dialog_chars_per_second = 8.0
	await _enter("casa", &"casa")
	assert_true(box.is_typing())
	assert_eq(box.counter_label.text, "01 / 02")
	await _press_interact()
	assert_false(box.is_typing())
	assert_eq(box.counter_label.text, "01 / 02")
	await _press_interact()
	assert_eq(box.counter_label.text, "02 / 02")
