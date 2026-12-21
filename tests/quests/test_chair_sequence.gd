extends GutTest
## Sentar na cadeira, consertar o chinelo, comemorar e receber a recompensa (PR #18).

const STREET := preload("res://src/world/street.tscn")
const CLIPS := preload("res://data/character/player_clips.tres")
const SAFE_SPOT := Vector2(88, 158)           # em frente à cadeira, fora do assento
const CHAIR_BASE := Vector2(88, 149)

var street: Street
var player: Player
var seq: ChairSequence
var reward: RewardScreen
var box: DialogBox
var hud: CanvasLayer
var frames: Array[Dictionary] = []
var rewards_requested := 0
var fixed_count := 0

func before_each():
	GameSettings.cutscene_time_scale = 40.0
	GameSettings.dialog_chars_per_second = 0.0
	street = STREET.instantiate()
	add_child_autofree(street)
	player = street.get_node("Player")
	seq = street.get_node("ChairSequence")
	reward = street.get_node("RewardScreen")
	reward.input_delay_ms = 0
	box = street.get_node("DialogBox")
	hud = street.get_node("HUD")
	GameState.summons_schedule.clear()
	frames = []
	rewards_requested = 0
	fixed_count = 0
	player.visual.clip_frame_shown.connect(_record)
	EventBus.reward_requested.connect(_on_reward)
	GameState.chinelo.state_changed.connect(_on_state)
	await wait_physics_frames(2)

func after_each():
	GameSettings.cutscene_time_scale = 40.0
	if EventBus.reward_requested.is_connected(_on_reward):
		EventBus.reward_requested.disconnect(_on_reward)
	if GameState.chinelo.state_changed.is_connected(_on_state):
		GameState.chinelo.state_changed.disconnect(_on_state)
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(a)

func _on_reward(_r) -> void:
	rewards_requested += 1

func _on_state(state: StringName) -> void:
	if state == ChineloQuest.FIXED:
		fixed_count += 1

func _record(clip: StringName, column: int) -> void:
	var footwear := player.visual.get_layer(&"footwear")
	var acc := player.visual.get_layer(&"accessory")
	frames.append({"clip": clip, "col": column, "t": Time.get_ticks_msec(),
			"visual": player.visual.position, "body": player.position,
			"accessory": acc.visible, "shoe": footwear.texture, "hud": hud.visible,
			"holds": GameClock.holds.duplicate(), "state": player.get_node("StateMachine").current_state.name})

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func _wait_until(cond: Callable, max_frames: int = 400) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func _prepare(state: StringName, nails: int) -> void:
	if state == ChineloQuest.BROKEN:
		GameState.chinelo.on_walked(1000.0)
	elif state == ChineloQuest.FIXED:
		GameState.chinelo.on_walked(1000.0)
		GameState.inventory.add(&"prego")
		GameState.chinelo.repair(GameState.inventory)
		fixed_count = 0
	await _close_dialog()
	if nails > 0:
		GameState.inventory.add(&"prego", nails)

func _close_dialog() -> void:
	var n := 0
	while box.visible and n < 8:
		await _press_interact()
		n += 1

func _sit() -> void:
	player.position = SAFE_SPOT
	await wait_physics_frames(3)
	await _press_interact()

func _clip_columns(clip: StringName) -> Array:
	return frames.filter(func(f): return f.clip == clip).map(func(f): return f.col)

func _shoe(state: StringName, kind: StringName) -> Texture2D:
	var footwear: CharacterLayer = street.get_node("Player").visual.appearance.layers[1]
	return footwear.variants[state][kind]

func _free_at(feet: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	var box_shape := RectangleShape2D.new()
	box_shape.size = Vector2(12, 6)
	query.shape = box_shape
	query.transform = Transform2D(0.0, feet + Vector2(0, -3))
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	return street.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()

func _run_success() -> void:
	await _prepare(ChineloQuest.BROKEN, 2)
	await _sit()
	await _wait_until(func(): return reward.visible)
	await _press_interact()                                   # confirma a recompensa
	await _wait_until(func(): return not seq.active)

# --- sucesso ---

func test_sucesso_toca_sentar_consertar_comemorar_na_ordem_do_codex():
	await _run_success()
	assert_eq(_clip_columns(&"sentar"), [0, 1, 2, 3])
	assert_eq(_clip_columns(&"consertar"), [0, 1, 2, 1, 2, 3])
	assert_eq(_clip_columns(&"comemorar"), [0, 1, 2, 3])
	var order: Array = []
	for f in frames:
		if order.is_empty() or order[-1] != f.clip:
			order.append(f.clip)
	assert_eq(order, [&"sentar", &"consertar", &"comemorar"])

func test_o_conserto_acontece_uma_unica_vez_e_consome_um_prego():
	await _prepare(ChineloQuest.BROKEN, 2)
	await _sit()
	for i in 6:
		await _press_interact()          # tecla repetida durante a cena
	await _wait_until(func(): return reward.visible)
	assert_eq(fixed_count, 1, "repair executou uma vez")
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	assert_eq(fixed_count, 1)
	assert_eq(GameState.inventory.count(&"prego"), 1, "gastou só um prego dos dois")
	assert_eq(rewards_requested, 1, "uma recompensa só")

func test_repair_vem_depois_do_consertar_e_antes_de_comemorar():
	await _prepare(ChineloQuest.BROKEN, 1)
	var states_at: Dictionary = {}
	player.visual.clip_frame_shown.connect(func(clip, col):
		if not states_at.has(clip):
			states_at[clip] = GameState.chinelo.state)
	await _sit()
	await _wait_until(func(): return reward.visible)
	assert_eq(states_at[&"sentar"], ChineloQuest.BROKEN)
	assert_eq(states_at[&"consertar"], ChineloQuest.BROKEN, "ainda arrebentado ao começar a consertar")
	assert_eq(states_at[&"comemorar"], ChineloQuest.FIXED, "consertado na hora de comemorar")

func test_recompensa_abre_depois_de_comemorar_com_o_chinelo_consertado():
	await _prepare(ChineloQuest.BROKEN, 1)
	await _sit()
	await _wait_until(func(): return reward.visible)
	assert_eq(seq.stage, &"recompensa")
	assert_eq(reward.current.id, &"chinelo_consertado")
	assert_eq(reward.title_label.text, "Chinelo consertado!")
	assert_eq(_clip_columns(&"comemorar"), [0, 1, 2, 3], "comemorou antes")
	await _press_interact()
	await _wait_until(func(): return not seq.active)

# --- posições e camadas ---

func test_visual_fica_em_pe_na_frente_da_cadeira_depois_sentado_e_comemora_em_pe():
	await _run_success()
	assert_gt(frames.size(), 10)
	for f in frames:
		var global_visual: Vector2 = f.body + f.visual
		var expected: Vector2 = CHAIR_BASE + CLIPS.offset_for(f.clip, f.col)
		assert_eq(global_visual, expected, "%s %d" % [f.clip, f.col])
	var by := func(clip, col): return frames.filter(func(f): return f.clip == clip and f.col == col)[0]
	assert_eq(by.call(&"sentar", 0).body + by.call(&"sentar", 0).visual, Vector2(88, 155), "em pé: +6")
	assert_eq(by.call(&"sentar", 2).body + by.call(&"sentar", 2).visual, Vector2(88, 152), "sentado: +3")
	assert_eq(by.call(&"consertar", 1).body + by.call(&"consertar", 1).visual, Vector2(88, 152))
	assert_eq(by.call(&"comemorar", 0).body + by.call(&"comemorar", 0).visual, Vector2(88, 152))
	assert_eq(by.call(&"comemorar", 2).body + by.call(&"comemorar", 2).visual, Vector2(88, 155))

func test_so_o_visual_vai_para_a_cadeira_o_corpo_fica_numa_posicao_segura():
	assert_true(_free_at(SAFE_SPOT), "a posição de partida não toca o assento")
	await _run_success()
	for f in frames:
		assert_eq(f.body, SAFE_SPOT, "o corpo nunca saiu do lugar (%s %d)" % [f.clip, f.col])
	assert_eq(player.position, SAFE_SPOT)

func test_acessorio_so_em_consertar_e_comemorar_e_calcado_certo_em_cada_clipe():
	await _run_success()
	for f in frames:
		assert_eq(f.accessory, f.clip != &"sentar", "acessório em %s" % f.clip)
		var footwear: CharacterLayer = player.visual.appearance.layers[1]
		if f.clip == &"sentar":
			assert_eq(f.shoe, _shoe(ChineloQuest.BROKEN, &"sentar"), "sentar com o chinelo quebrado")
		else:
			assert_eq(f.shoe, footwear.clips[f.clip], "folha própria em %s" % f.clip)

# --- travas e restauração ---

func test_controle_travado_hud_escondido_e_relogio_retido_durante_a_cena():
	await _prepare(ChineloQuest.BROKEN, 1)
	await _sit()
	await _wait_until(func(): return frames.size() >= 6)
	assert_true(seq.active)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Cutscene")
	assert_false(hud.visible, "HUD escondido")
	assert_true(GameClock.holds.has(&"cutscene"))
	var before := GameClock.model.minutes
	GameClock.tick(100.0)
	assert_eq(GameClock.model.minutes, before, "o tempo não passa")
	Input.action_press("move_right")
	await wait_physics_frames(6)
	Input.action_release("move_right")
	assert_eq(player.position, SAFE_SPOT, "andar não funciona na cena")
	await _wait_until(func(): return reward.visible)
	await _press_interact()
	await _wait_until(func(): return not seq.active)

func test_nova_interacao_e_bloqueada_enquanto_a_cena_roda():
	await _prepare(ChineloQuest.BROKEN, 1)
	var finished_count := [0]
	seq.finished.connect(func(_r): finished_count[0] += 1)
	await _sit()
	street.interactables["e"].interact(player)      # tenta de novo
	street.interactables["e"].interact(player)
	await _wait_until(func(): return reward.visible)
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	assert_eq(finished_count[0], 1, "uma cena só")
	assert_eq(_clip_columns(&"sentar"), [0, 1, 2, 3], "sentou uma vez")

func test_ao_terminar_devolve_controle_posicao_hud_e_direcao():
	await _prepare(ChineloQuest.BROKEN, 1)
	player.facing = Vector2.RIGHT
	await _sit()
	player.facing = Vector2.UP                        # a direção que valia ao começar a cena…
	await _wait_until(func(): return reward.visible)
	player.facing = Vector2.UP
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")
	assert_false(player.in_cutscene)
	assert_true(hud.visible)
	assert_eq(player.position, SAFE_SPOT)
	assert_eq(player.visual.position, Vector2.ZERO)
	assert_false(player.visual.clip_active)
	assert_false(player.visual.get_layer(&"accessory").visible)
	assert_true(GameClock.holds.is_empty())
	assert_eq(player.get_node("Shadow").position, Vector2.ZERO, "a sombra volta ao corpo")

func test_direcao_original_e_restaurada():
	await _prepare(ChineloQuest.BROKEN, 1)
	player.facing = Vector2.LEFT
	await wait_physics_frames(2)
	player.position = SAFE_SPOT
	await wait_physics_frames(3)
	await _press_interact()
	await _wait_until(func(): return reward.visible)
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	assert_eq(player.facing, Vector2.LEFT)

func test_chinelo_fica_visualmente_consertado_com_o_prego_e_a_velocidade_volta():
	await _run_success()
	assert_eq(GameState.chinelo.state, ChineloQuest.FIXED)
	assert_eq(player.visual.get_layer(&"footwear").texture, _shoe(ChineloQuest.FIXED, &"idle"))
	assert_eq(GameState.chinelo.speed_multiplier(), 1.0)
	player.move(Vector2.RIGHT)
	assert_almost_eq(player.velocity.length(), player.speed, 0.01)
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_eq(GameState.chinelo.state, ChineloQuest.FIXED, "o reset existente de novo dia não desfaz a missão")
	assert_eq(player.visual.get_layer(&"footwear").texture, _shoe(ChineloQuest.FIXED, &"idle"))

func test_retorno_a_caminhada_com_o_chinelo_consertado():
	await _run_success()
	var start := player.position.x
	Input.action_press("move_right")
	await wait_physics_frames(12)
	Input.action_release("move_right")
	assert_gt(player.position.x, start, "voltou a andar")
	assert_true(player.visual.is_walking())
	assert_eq(player.visual.get_layer(&"footwear").texture, _shoe(ChineloQuest.FIXED, &"walk"))

# --- sem conserto ---

func test_sem_prego_senta_mostra_a_dica_e_nao_conserta_nem_premia():
	await _prepare(ChineloQuest.BROKEN, 0)
	await _sit()
	await _wait_until(func(): return box.visible)
	assert_eq(seq.stage, &"fala")
	assert_string_contains(box.text_flat, "Falta um prego")
	assert_eq(_clip_columns(&"sentar"), [0, 1, 2, 3])
	assert_eq(_clip_columns(&"consertar"), [], "não consertou")
	assert_eq(frames[0].shoe, _shoe(ChineloQuest.BROKEN, &"sentar"), "sentou com o chinelo quebrado")
	assert_true(player.visual.clip_active, "continua sentado durante a fala")
	await _close_dialog()
	await _wait_until(func(): return not seq.active)
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN)
	assert_eq(GameState.inventory.count(&"prego"), 0)
	assert_eq(rewards_requested, 0)
	assert_eq(fixed_count, 0)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")
	assert_true(hud.visible)

func test_sem_avaria_com_prego_senta_conta_uma_historia_e_nao_consome_nada():
	await _prepare(ChineloQuest.IDLE, 1)
	await _sit()
	await _wait_until(func(): return box.visible)
	assert_string_contains(box.text_flat, "cadeira de plástico")
	assert_eq(frames[0].shoe, _shoe(ChineloQuest.IDLE, &"sentar"), "sentou com o chinelo inteiro")
	await _close_dialog()
	await _wait_until(func(): return not seq.active)
	assert_eq(GameState.inventory.count(&"prego"), 1, "o prego fica")
	assert_eq(GameState.chinelo.state, ChineloQuest.IDLE)
	assert_eq(rewards_requested, 0)
	assert_eq(_clip_columns(&"consertar"), [])

func test_chinelo_ja_consertado_senta_com_o_calcado_consertado_sem_premiar_de_novo():
	await _prepare(ChineloQuest.FIXED, 1)
	await _sit()
	await _wait_until(func(): return box.visible)
	assert_eq(frames[0].shoe, _shoe(ChineloQuest.FIXED, &"sentar"))
	await _close_dialog()
	await _wait_until(func(): return not seq.active)
	assert_eq(rewards_requested, 0)
	assert_eq(GameState.inventory.count(&"prego"), 1)
	assert_eq(fixed_count, 0)

# --- chamada da mãe e troca de dia ---

func test_chamada_da_mae_espera_a_cena_terminar():
	await _prepare(ChineloQuest.BROKEN, 1)
	GameState.start_summons()
	var patience := GameState.patience.value
	await _sit()
	await _wait_until(func(): return frames.size() >= 4)
	var remaining := GameState.summons.remaining
	GameState.tick_summons(1000.0)                    # o tempo "passa", mas a cena segura o relógio
	GameClock.tick(1000.0)
	assert_eq(GameState.summons.remaining, remaining, "o chamado não esgota durante a cena")
	assert_eq(GameState.patience.value, patience)
	await _wait_until(func(): return reward.visible)
	GameState.tick_summons(1000.0)
	assert_eq(GameState.summons.remaining, remaining, "nem durante a recompensa")
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	GameState.tick_summons(1000.0)
	assert_lt(GameState.patience.value, patience, "depois da cena o chamado volta a contar")

func test_nenhum_chamado_novo_comeca_durante_a_cena():
	await _prepare(ChineloQuest.BROKEN, 1)
	GameState.summons_schedule = [GameClock.model.whole_minutes() + 1] as Array[int]
	await _sit()
	await _wait_until(func(): return frames.size() >= 3)
	GameClock.tick(100.0)
	assert_false(GameState.summons.active, "o relógio parado não dispara o chamado")
	await _wait_until(func(): return reward.visible)
	await _press_interact()
	await _wait_until(func(): return not seq.active)

func test_troca_de_dia_no_meio_do_conserto_cancela_e_devolve_tudo():
	GameSettings.cutscene_time_scale = 2.0       # consertar dura ~0,5 s: dá uma janela confiável
	await _prepare(ChineloQuest.BROKEN, 1)
	await _sit()
	await _wait_until(func(): return seq.stage == &"consertar")
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(seq.active)
	assert_eq(seq.stage, &"")
	assert_false(player.in_cutscene)
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")
	assert_true(hud.visible)
	assert_eq(player.visual.position, Vector2.ZERO)
	assert_false(player.visual.clip_active)
	assert_true(GameClock.holds.is_empty())
	assert_eq(GameState.inventory.count(&"prego"), 1, "o prego não foi gasto")
	assert_eq(GameState.chinelo.state, ChineloQuest.BROKEN, "o chinelo segue arrebentado")
	assert_false(reward.visible)
	await wait_physics_frames(10)
	assert_eq(fixed_count, 0, "a cena cancelada não conserta depois")
	assert_eq(rewards_requested, 0)

func test_troca_de_dia_durante_a_recompensa_fecha_a_tela_e_o_chinelo_continua_consertado():
	await _prepare(ChineloQuest.BROKEN, 1)
	await _sit()
	await _wait_until(func(): return reward.visible)
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(reward.visible)
	assert_false(seq.active)
	assert_true(hud.visible)
	assert_eq(GameState.chinelo.state, ChineloQuest.FIXED)
	assert_eq(player.visual.get_layer(&"footwear").texture, _shoe(ChineloQuest.FIXED, &"idle"))
	assert_eq(player.get_node("StateMachine").current_state.name, &"Idle")

func test_hud_e_prompt_ficam_fora_durante_a_recompensa():
	await _prepare(ChineloQuest.BROKEN, 1)
	await _sit()
	await _wait_until(func(): return reward.visible)
	assert_false(hud.visible)
	assert_false(street.get_node("HUD/Prompt").visible)
	assert_true(GameClock.holds.has(&"reward"))
	assert_true(GameClock.holds.has(&"cutscene"))
	await _press_interact()
	await _wait_until(func(): return not seq.active)
	assert_true(GameClock.holds.is_empty())

# --- tempos reais ---

func test_tempos_reais_dos_quadros_batem_com_o_codex():
	GameSettings.cutscene_time_scale = 1.0
	await _prepare(ChineloQuest.BROKEN, 1)
	await _sit()
	await _wait_until(func(): return reward.visible, 1200)
	await _press_interact()
	await _wait_until(func(): return not seq.active, 600)
	for clip in [&"sentar", &"consertar", &"comemorar"]:
		var times: Array = frames.filter(func(f): return f.clip == clip).map(func(f): return f.t)
		assert_gt(times.size(), 3)
		var span: float = float(times[-1] - times[0]) / (times.size() - 1)
		var expected := CLIPS.frame_seconds(clip) * 1000.0
		assert_between(span, expected * 0.75, expected * 1.4, "%s: %.0f ms por quadro (esperado %.0f)" % [clip, span, expected])
