extends GutTest
## O recado da mãe (PR #82): cartão único com retrato, mensagem e segundos; itens voltam no fim.

const STREET := preload("res://src/world/street.tscn")
const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
var street: Street
var hud: Hud

func before_each():
	GameSettings.run_intro = false
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	hud = street.get_node("HUD")
	street.get_node("AreaManager").fade_seconds = 0.0
	GameState.summons_schedule.clear()
	GameState.rain_start_minute = -1
	await wait_physics_frames(3)

func after_each():
	GameState.start_new_game()

func test_os_textos_soltos_antigos_sairam_do_hud():
	assert_null(hud.get_node_or_null("CallBanner"))
	assert_null(hud.get_node_or_null("SummonsLabel"))
	assert_not_null(hud.get_node_or_null("CallCard"))

func test_quebra_pela_largura_real_e_respeita_a_quebra_manual():
	var lines := CallCard.wrap_lines("Vem lavar as mãos\ne comer um pão com mortadela, meu bem!")
	assert_eq(lines, ["Vem lavar as mãos", "e comer um pão com mortadela, meu bem!"], "quebra antes de 'e comer'")
	for l in lines:
		assert_lte(FONT.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, CallCard.TEXT_WIDTH)
	var long := CallCard.wrap_lines("Palavra " .repeat(60))
	assert_eq(long.size(), 2, "no máximo duas linhas")
	for l in long:
		assert_lte(FONT.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x, CallCard.TEXT_WIDTH)
	assert_eq(CallCard.wrap_lines("Oi").size(), 1)

func test_todos_os_motivos_cabem_em_duas_linhas():
	for id in CallReasons.TEXTS:
		var text: String = CallReasons.TEXTS[id]
		var lines := CallCard.wrap_lines(text)
		assert_lte(lines.size(), 2, String(id))
		assert_eq(" ".join(lines).replace("  ", " "), text.replace("\n", " "), "nada se perde em %s" % id)

func test_chamado_com_prazo_mostra_segundos_e_esconde_os_itens_ate_acabar():
	assert_true(hud.inventory_bar.visible)
	GameState.start_summons(&"lixo")
	await wait_physics_frames(2)
	assert_true(hud.call_card.visible)
	assert_gt(hud.call_card.seconds, 0)
	assert_false(hud.inventory_bar.visible)
	GameState.summons.reset()
	EventBus.summons_ended.emit(true)
	assert_false(hud.call_card.visible)
	assert_true(hud.inventory_bar.visible, "a barra de itens volta")

func test_os_segundos_descem_com_o_tempo():
	GameState.start_summons(&"lixo")
	await wait_physics_frames(2)
	var before := hud.call_card.seconds
	GameState.tick_summons(5.0)
	await wait_physics_frames(2)
	assert_lt(hud.call_card.seconds, before)

func test_avisos_sem_prazo_usam_o_mesmo_cartao_e_somem_sozinhos():
	EventBus.mother_called.emit(&"time")
	assert_true(hud.call_card.visible)
	assert_eq(hud.call_card.seconds, -1)
	assert_string_contains(hud.call_card.message, "escurecendo")
	hud.call_card._process(Hud.CALL_HOLD + 0.1)
	assert_false(hud.call_card.visible)
	assert_true(hud.inventory_bar.visible)
	EventBus.mother_called.emit(&"patience")
	assert_eq(hud.call_card.mood, &"serio")
	assert_string_contains(hud.call_card.message, "paciência")

func test_novo_dia_limpa_o_cartao():
	EventBus.mother_called.emit(&"time")
	GameState.start_new_day()
	await wait_physics_frames(3)
	assert_false(hud.call_card.visible)
	assert_true(hud.inventory_bar.visible)

func test_nao_ha_mensagem_duplicada_no_chamado():
	GameState.start_summons(&"lixo")
	await wait_physics_frames(2)
	var texts := 0
	for c in hud.get_children():
		if c is Label and c.visible and c.text.contains("Vem cá"):
			texts += 1
	assert_eq(texts, 0, "só o cartão mostra a fala")

func test_convite_dos_amigos_espera_o_recado_da_mae():
	var nb: NeighborhoodController = street.get_node("NeighborhoodController")
	nb._kids_at = 15 * 60
	GameClock.model.minutes = 15.0 * 60.0
	GameState.start_summons(&"lixo")
	for i in 60:
		if nb.kids_present:
			break
		await wait_physics_frames(1)
	assert_true(nb.kids_present)
	for b in nb._kid_bubbles:
		assert_false(b.is_showing(), "balão escondido durante o chamado")

func test_dormindo_some_a_dica_de_deitar():
	GameState.sleeping = true
	hud._update_prompt()
	assert_false(hud.prompt.visible)
	GameState.sleeping = false

func test_cartao_de_missao_desce_nos_interiores_e_some_nos_dialogos():
	var manager: AreaManager = street.get_node("AreaManager")
	var base := Hud.MISSION_AT
	manager.go_to(&"quarto")
	for i in 200:
		if manager.current == &"quarto" and not manager.busy:
			break
		await wait_physics_frames(1)
	await wait_physics_frames(2)
	assert_eq(hud.mission_card.position, base + Hud.INTERIOR_MISSION_SHIFT)
	assert_eq(hud.mission_card.position.y, 228.0)
	assert_eq(hud.quest_label.position.y, base.y + 1 + 162)
	EventBus.dialog_requested.emit(PackedStringArray(["oi"]))
	await wait_physics_frames(2)
	assert_false(hud.mission_card.visible, "some durante o diálogo")
	EventBus.dialog_finished.emit()
	manager.return_to_street()
	for i in 200:
		if manager.current == AreaManager.STREET and not manager.busy:
			break
		await wait_physics_frames(1)
	assert_eq(hud.mission_card.position, base, "na rua volta ao lugar")
