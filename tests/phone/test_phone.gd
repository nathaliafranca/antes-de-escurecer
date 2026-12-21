extends GutTest
## Orelhão e cartões: regras, interface, coleta única, save e recarga.

const STREET := preload("res://src/world/street.tscn")
var cards: PhoneCards
var booth: PhoneBooth

func before_each():
	GameState.start_new_game()
	cards = PhoneCards.new()
	booth = PhoneBooth.new(cards)

func after_each():
	GameSettings.persist_progress = false
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func _dial(text: String) -> void:
	for ch in text:
		booth.type(ch)

# --- cartões ---

func test_unidades_iniciais_e_coleta_unica():
	assert_eq(cards.units, [3, 0, 2, 1, 0, 1])
	assert_true(cards.collect(1))
	assert_false(cards.collect(1), "cada cartão só uma vez")
	assert_eq(cards.selected, 1, "o primeiro achado já vira o cartão em uso")
	assert_eq(cards.count_discovered(), 1)

func test_so_seleciona_cartao_descoberto():
	cards.collect(0)
	assert_false(cards.select(3))
	cards.collect(3)
	assert_true(cards.select(3))
	assert_eq(cards.active_units(), 1)

# --- discagem ---

func test_sem_cartao_so_a_cobrar():
	_dial("2315")
	assert_false(booth.call_number())
	assert_eq(booth.error, "Use 9090 antes")
	assert_eq(booth.status(), "Zerou")

func test_numero_vazio_e_inexistente_nao_gastam_nada():
	cards.collect(0)
	assert_false(booth.call_number())
	assert_eq(booth.error, "Digite o número")
	_dial("1234")
	assert_false(booth.call_number())
	assert_eq(booth.error, "Confira o número")
	assert_eq(cards.units[0], 3)

func test_ligacao_comum_gasta_uma_unidade_so_quando_atendem():
	cards.collect(0)
	_dial("2315")
	assert_true(booth.call_number())
	assert_eq(booth.mode, PhoneBooth.MODE_CALLING)
	assert_eq(cards.units[0], 3, "chamando ainda não gastou")
	booth.advance()                         # atendem
	assert_eq(booth.mode, PhoneBooth.MODE_TALK)
	assert_eq(cards.units[0], 2)
	booth.advance()
	booth.advance()
	booth.advance()
	assert_eq(booth.mode, PhoneBooth.MODE_END)
	assert_eq(cards.units[0], 2, "nunca cobra duas vezes")

func test_cancelar_chamando_nao_gasta():
	cards.collect(0)
	_dial("4862")
	booth.call_number()
	booth.back()
	assert_eq(booth.mode, PhoneBooth.MODE_DIAL)
	assert_eq(booth.number, "")
	assert_eq(cards.units[0], 3)

func test_a_cobrar_funciona_com_saldo_zero_e_nao_gasta():
	cards.collect(1)                        # Campinho: zero unidades
	_dial("90902315")
	assert_true(booth.call_number())
	booth.advance()
	assert_eq(booth.mode, PhoneBooth.MODE_TALK)
	assert_eq(cards.units[1], 0)
	assert_eq(booth.status(), "Linha")

func test_a_cobrar_primeira_aceita_segunda_recusada_sem_gastar():
	cards.collect(0)
	_dial("90907053")
	booth.call_number()
	booth.advance()
	assert_eq(booth.mode, PhoneBooth.MODE_TALK)
	for i in 3:
		booth.advance()
	booth.advance()                         # volta ao teclado
	_dial("90907053")
	booth.call_number()
	booth.advance()
	assert_eq(booth.mode, PhoneBooth.MODE_REFUSED)
	assert_eq(cards.units[0], 3)

func test_fala_do_seu_ze_na_venda_sol_e_os_trotes_em_sequencia():
	cards.collect(0)
	_dial("7053")
	booth.call_number()
	booth.advance()
	assert_eq(booth.prank[2], "Já olhou debaixo da xícara?")
	booth.advance()
	assert_eq(booth.speaker(), "Seu Zé", "quem responde na Venda Sol")
	_dial("")
	var all_text := " ".join(PackedStringArray(Array(booth.prank, TYPE_STRING, "", null)))
	assert_false(all_text.to_lower().contains("geladeira"))

func test_trotes_da_padaria_alternam_e_o_primeiro_gera_evento_uma_vez():
	cards.collect(0)
	var finished: Array = []
	booth.prank_finished.connect(func(s): finished.append(s))
	_dial("2315")
	booth.call_number()
	booth.advance()
	assert_eq(booth.prank[0], "Aí tem pão dormido?")
	for i in 3:
		booth.advance()
	booth.advance()
	_dial("2315")
	booth.call_number()
	booth.advance()
	assert_eq(booth.prank[0], "Alô, quem tá na linha?", "o segundo trote")
	assert_eq(finished, [0])

func test_apagar_maximo_de_digitos_e_modo():
	_dial("123456789")
	assert_eq(booth.number.length(), 8)
	assert_eq(booth.error, "Máx. 8 dígitos")
	booth.erase()
	assert_eq(booth.number.length(), 7)

func test_trocar_de_cartao_pela_colecao():
	cards.collect(0)
	cards.collect(2)
	booth.open_cards()
	booth.choose_card(2)
	assert_eq(booth.mode, PhoneBooth.MODE_DIAL)
	assert_eq(cards.selected, 2)
	booth.open_cards()
	booth.choose_card(5)                    # não descoberto: nada muda
	assert_eq(booth.mode, PhoneBooth.MODE_CARDS)
	assert_eq(cards.selected, 2)

func test_sair_do_teclado_fecha_e_exit_now_fecha_de_qualquer_etapa():
	var closed := [0]
	booth.closed.connect(func(): closed[0] += 1)
	booth.back()
	assert_eq(closed[0], 1)
	cards.collect(0)
	_dial("2315")
	booth.call_number()
	booth.exit_now()
	assert_eq(closed[0], 2)
	assert_eq(booth.mode, PhoneBooth.MODE_DIAL)

# --- save e recarga ---

func test_save_e_recarga_guardam_colecao_selecao_e_saldos():
	cards.collect(0)
	cards.collect(3)
	cards.select(3)
	cards.spend()
	cards.charge_requests[1] = 1
	var other := PhoneCards.new()
	other.from_dict(cards.to_dict())
	assert_eq(other.discovered, cards.discovered)
	assert_eq(other.selected, 3)
	assert_eq(other.units, cards.units)
	assert_eq(other.charge_requests, [0, 1, 0])

func test_arquivo_de_save_e_recarga_pelo_gamestate():
	SaveStore.path = "user://teste_save.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	GameState.phone.collect(2)
	GameState.phone.select(2)
	GameState.phone.units[2] = 7
	GameState.note_event(&"primeira_descoberta_cartao")
	GameState.save_progress()
	GameSettings.persist_progress = false
	GameState.start_new_game()
	assert_false(GameState.phone.has_any())
	assert_true(GameState.load_progress())
	assert_true(GameState.phone.discovered[2])
	assert_eq(GameState.phone.units[2], 7)
	assert_true(&"primeira_descoberta_cartao" in GameState.notebook_events)
	SaveStore.delete()

func test_comecar_o_jogo_nao_apaga_o_save_antes_de_recarregar():
	SaveStore.path = "user://teste_save2.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	GameState.phone.collect(4)
	GameState.save_progress()
	GameState.start_new_game()
	GameState.load_progress()
	assert_true(GameState.phone.discovered[4])
	SaveStore.delete()

func test_eventos_do_caderno_sem_duplicar():
	assert_true(GameState.note_event(&"primeiro_trote"))
	assert_false(GameState.note_event(&"primeiro_trote"))
	assert_eq(GameState.notebook_events.size(), 1)

func test_save_corrompido_ou_ausente_nao_quebra():
	SaveStore.path = "user://teste_save3.json"
	SaveStore.delete()
	assert_eq(SaveStore.read(), {})
	var f := FileAccess.open(SaveStore.path, FileAccess.WRITE)
	f.store_string("{isso nao e json")
	f = null
	assert_eq(SaveStore.read(), {})
	SaveStore.delete()

func test_unidades_de_cartao_nao_misturam_com_dinheiro():
	cards.collect(0)
	cards.spend()
	assert_eq(Money.wallet_value(GameState.inventory), 0)
	assert_eq(GameState.inventory.count(&"nota_cinco"), 0)

# --- no jogo ---

func _street() -> Street:
	var street: Street = STREET.instantiate()
	add_child_autofree(street)
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(4)
	return street

func test_seis_cartoes_no_mapa_acessiveis_e_sem_duplicar():
	var street := await _street()
	var ctl: PhoneController = street.get_node("PhoneController")
	assert_eq(ctl.pickups.size(), 6)
	for spot in PhoneController.SPOTS:
		var cell := Vector2i(int(spot.x) / 16, int(spot.y) / 16)
		assert_false(street.structures.get_cell_source_id(cell) != -1, "ponto livre de construção em %s" % spot)

func test_pegar_cartao_poe_na_mochila_na_colecao_e_some_do_mapa_so_uma_vez():
	var street := await _street()
	var ctl: PhoneController = street.get_node("PhoneController")
	EventBus.interaction_performed.emit(&"cartao_0")
	assert_eq(GameState.inventory.count(&"cartao_telefonico"), 1)
	assert_true(GameState.phone.discovered[0])
	assert_false(ctl.pickups.has(0))
	EventBus.interaction_performed.emit(&"cartao_0")
	assert_eq(GameState.inventory.count(&"cartao_telefonico"), 1, "sem duplicar")
	assert_true(&"primeira_descoberta_cartao" in GameState.notebook_events)
	EventBus.interaction_performed.emit(&"cartao_3")
	assert_eq(GameState.inventory.count(&"cartao_telefonico"), 2)
	assert_eq(GameState.notebook_events.size(), 1, "a primeira descoberta só registra uma vez")

func test_mochila_cheia_nao_pega_o_cartao():
	var street := await _street()
	for i in GameState.inventory.capacity:
		GameState.inventory.add(StringName("x%d" % i))
	EventBus.interaction_performed.emit(&"cartao_0")
	assert_false(GameState.phone.discovered[0])

func test_cartao_ja_achado_nao_reaparece_depois_de_recarregar():
	SaveStore.path = "user://teste_save4.json"
	SaveStore.delete()
	GameSettings.persist_progress = true
	GameState.phone.collect(1)
	GameState.save_progress()
	var street := await _street()          # a rua recarrega o save ao montar
	var ctl: PhoneController = street.get_node("PhoneController")
	assert_true(GameState.phone.discovered[1])
	assert_false(ctl.pickups.has(1))
	assert_eq(ctl.pickups.size(), 5)
	SaveStore.delete()

func test_orelhao_abre_a_interface_e_o_controle_volta_ao_sair():
	var street := await _street()
	var screen: PhoneScreen = street.get_node("PhoneScreen")
	var player: Player = street.get_node("Player")
	EventBus.interaction_performed.emit(&"orelhao")
	await wait_physics_frames(2)
	assert_true(screen.is_open())
	assert_true(GameClock.is_stopped())
	screen.booth.back()
	await wait_physics_frames(3)
	assert_false(screen.is_open())
	assert_false(GameClock.is_stopped(), "o relógio voltou")
	assert_eq(player._state_machine.current_state.name, &"Idle")

func test_sair_em_qualquer_etapa_e_novo_dia_fecham_sem_prender():
	var street := await _street()
	var screen: PhoneScreen = street.get_node("PhoneScreen")
	GameState.phone.collect(0)
	EventBus.interaction_performed.emit(&"orelhao")
	for ch in "2315":
		screen.press(ch)
	screen.booth.call_number()
	screen.booth.advance()
	screen.booth.exit_now()
	await wait_physics_frames(2)
	assert_false(screen.is_open())
	EventBus.interaction_performed.emit(&"orelhao")
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(screen.is_open())
	assert_false(GameClock.is_stopped())

func test_primeiro_trote_concluido_registra_evento_para_o_caderno():
	var street := await _street()
	var screen: PhoneScreen = street.get_node("PhoneScreen")
	GameState.phone.collect(0)
	EventBus.interaction_performed.emit(&"orelhao")
	for ch in "2315":
		screen.press(ch)
	screen.booth.call_number()
	for i in 5:
		screen.booth.advance()
	assert_true(&"primeiro_trote" in GameState.notebook_events)
	assert_eq(GameState.phone.units[0], 2)
	screen.booth.exit_now()

func test_orelhao_nao_diz_mais_ligacoes_em_breve():
	var data: InteractableData = load("res://data/interactables/orelhao.tres")
	assert_eq(data.lines.size(), 0)
