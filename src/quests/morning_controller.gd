class_name MorningController
extends Node
## A primeira manhã das férias (PR #38): a criança acorda no quarto com controle total (janela e
## brinquedos são só para olhar), vai à cozinha pela porta da direita, lava o rosto na pia, senta e
## escolhe o café (pão com manteiga, pão com mortadela ou leite com achocolatado), levanta, pede
## para brincar e a mãe pede o lixo (a missão existente, uma única vez). A mesa nova (56×36) e as
## quatro cadeiras ficam na cozinha; a mãe vai ao fogão e a vó se senta só nessa manhã.
## Quarto e cozinha na mesma escala; sem duplicar personagens nem móveis. Textos provisórios.

const TEX_TABLE: Texture2D = preload("res://assets/sprites/props/cafe/prop_mesa_xadrez.png")
const TEX_CHAIR: Texture2D = preload("res://assets/sprites/props/cafe/prop_cadeira_cafe.png")
const TEX_CHAIR_LEFT: Texture2D = preload("res://assets/sprites/props/cadeiras/prop_cadeira_cafe_esquerda.png")
const TEX_CHAIR_RIGHT: Texture2D = preload("res://assets/sprites/props/cadeiras/prop_cadeira_cafe_direita.png")
const TEX_SPREAD: Texture2D = preload("res://assets/sprites/props/cafe/prop_cafe_da_mesa.png")
const TEX_WINDOW_OPEN: Texture2D = preload("res://assets/sprites/props/cafe/prop_janela_aberta.png")
const TEX_WINDOW_SHUT: Texture2D = preload("res://assets/sprites/props/cafe/prop_janela_fechada.png")
const TEX_AVO_SITTING: Texture2D = preload("res://assets/sprites/npcs/cafe/npc_avo_cafe_sentada.png")
const TEX_DOOR_BEDROOM: Texture2D = preload("res://assets/placeholder/porta_quarto_casa.png")
const TEX_DOOR_BATH: Texture2D = preload("res://assets/placeholder/porta_banheiro_casa.png")
const CLIPS: ClipSet = preload("res://data/character/player_clips.tres")

const TABLE_BASE := Vector2(278, 134)
## Cadeiras (bases): em cima, à esquerda (a vó), à direita e embaixo (a criança).
const CHAIRS: Array[Vector2] = [Vector2(267, 99), Vector2(241, 131), Vector2(316, 131), Vector2(268, 156)]
const SEAT_BASE := Vector2(268, 156)
const MOTHER_AT_STOVE := Vector2(292, 84)
const AVO_SEATED := Vector2(241, 131)
const KITCHEN_DOOR_SPAWN := Vector2(236, 122)
const HOLD := &"manha"

var _street: Street
var _manager: AreaManager
var _menu: ChoiceMenu
var _inside := &""
var _interior: Interior
var _window: Sprite2D
var _window_open := false
var _spread: Sprite2D
var _token := 0
var _busy := false
var _sitting := false
var _wake_scene := false

func _ready() -> void:
	_street = get_parent() as Street
	_manager = _street.get_node("AreaManager") as AreaManager
	_menu = _street.get_node("ChoiceMenu") as ChoiceMenu
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.exit_blocked.connect(_on_exit_blocked)
	EventBus.day_started.connect(_on_day_started)
	if not GameSettings.title_enabled:
		_start_intro.call_deferred()      # sem menu (testes): começa direto no quarto

## O jogo começa no quarto, a não ser que a manhã já tenha passado (save) ou os testes a desliguem.
func _start_intro() -> void:
	begin(false)

## Dia novo: solta tudo e, a partir do dia 2, acorda no quarto com a manhã de sempre (sem a introdução).
func _on_day_started(day: int) -> void:
	_cancel()
	if GameSettings.start_day_at_home and day > 1:
		_wake_scene = true

## Começa (ou retoma) a manhã: vai para o quarto se ela ainda não terminou. `wake_scene` = a cena de
## acordar (a mãe chama para o café), que a introdução pulada ou o "Continuar" não repetem.
func begin(wake_scene: bool) -> void:
	if GameSettings.run_intro and GameState.morning.is_active() and _manager.current == AreaManager.STREET:
		_wake_scene = wake_scene
		_manager.go_to(&"quarto")

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id
	_interior = _manager.interior if area_id in [&"quarto", &"casa"] else null
	if area_id == &"quarto":
		_build_bedroom()
		if _wake_scene:
			_wake_scene = false
			_wake_up()
	elif area_id == &"casa":
		_build_kitchen()

# --- quarto ---

func _build_bedroom() -> void:
	var e := _interior.entities
	_window = Sprite2D.new()
	_window.centered = false
	_window.position = Vector2(105, 20)
	_window.offset = Vector2(0, -12)
	_window.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	e.add_child(_window)
	_set_window(_window_open)
	_interior.add_interaction(&"janela", Rect2(108, 48, 44, 12), "Abrir a janela")
	_interior.add_interaction(&"estante", Rect2(88, 150, 12, 24), "Olhar a estante")

## Cena de acordar: o pensamento do protagonista e a mãe chamando para o café. Depois, controle livre.
func _wake_up() -> void:
	if GameState.day <= 1:
		EventBus.dialog_requested.emit(PackedStringArray(["Ainda bem que eu não fiquei de recuperação..."]))
	else:
		EventBus.dialog_requested.emit(PackedStringArray(["Mais um dia de férias! Primeiro o banheiro, depois o café."]))
	await EventBus.dialog_finished
	var lines: Array[String] = ["\"O CAFÉ TÁ NA MESA! Mas antes, banheiro!\""]
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"mae", &"alegre"))

func _set_window(open: bool) -> void:
	_window_open = open
	_window.texture = TEX_WINDOW_OPEN if open else TEX_WINDOW_SHUT
	var node := _interior.objects.get_node_or_null("quarto_janela") as Interactable
	if node != null:
		node.data.prompt = "Fechar a janela" if open else "Abrir a janela"

# --- cozinha ---

func _build_kitchen() -> void:
	var e := _interior.entities
	# a mesa nova (56×36) no lugar da antiga, e as quatro cadeiras
	var old := e.get_node_or_null("mesa_cafe")
	if old != null:
		old.queue_free()
	var table := _prop(e, TEX_TABLE, TABLE_BASE, Vector2(56, 36), Rect2(2, 22, 52, 14))
	table.name = "mesa_xadrez"
	for i in CHAIRS.size():
		# cadeiras laterais viradas para a mesa (PR #49): esquerda e direita; em cima e embaixo, a de frente
		var chair := _prop(e, [TEX_CHAIR, TEX_CHAIR_LEFT, TEX_CHAIR_RIGHT, TEX_CHAIR][i], CHAIRS[i], Vector2(18, 27), Rect2(4, 21, 10, 6) if i != 3 else Rect2())
		chair.name = "cadeira_cafe_%d" % i
	var table_talk := _interior.objects.get_node_or_null("casa_mesa_cafe") as Node2D
	if table_talk != null:
		table_talk.position = Vector2(318, 128)
	_interior.add_interaction(&"pia", Rect2(232, 67, 34, 14), "Lavar o rosto")
	_interior.add_interaction(&"cadeira_cafe", Rect2(256, 158, 24, 12), "Sentar pra tomar café")
	_interior.add_interaction(&"porta_quarto", Rect2(4, 106, 14, 34), "Ir para o quarto")
	_interior.add_interaction(&"porta_banheiro", Rect2(4, 146, 14, 34), "Ir ao banheiro")
	_door(TEX_DOOR_BEDROOM, Vector2(-1, 107), "porta_quarto_visual")
	_door(TEX_DOOR_BATH, Vector2(-1, 147), "porta_banheiro_visual")
	if GameState.morning.is_active():
		# só nesta manhã: a mãe ao fogão e a vó sentada à esquerda (os mesmos personagens, sem duplicar)
		var mae := _interior.npc(&"mae")
		if mae != null:
			mae.position = MOTHER_AT_STOVE
		var avo := _interior.npc(&"avo")
		if avo != null:
			avo.position = AVO_SEATED
			avo.set_static_pose(TEX_AVO_SITTING)
			var talk := _interior.objects.get_node_or_null("casa_avo") as Node2D
			if talk != null:
				talk.position = AVO_SEATED + Vector2(0, -14)
		var mom_talk := _interior.objects.get_node_or_null("casa_mae") as Node2D
		if mom_talk != null:
			mom_talk.position = MOTHER_AT_STOVE + Vector2(0, -14)

## A porta desenhada na parede da esquerda (placeholder da engenharia; a arte final é pedido ao Codex). Ordena logo
## depois do fundo, então nada que anda ou fica no chão é coberto por ela.
func _door(texture: Texture2D, top_left: Vector2, node_name: String) -> void:
	var old := _interior.entities.get_node_or_null(node_name)
	if old != null:
		old.free()
	var door := Sprite2D.new()
	door.name = node_name
	door.texture = texture
	door.centered = false
	door.position = Vector2(top_left.x, 0.0)
	door.offset = Vector2(0, top_left.y)
	door.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_interior.entities.add_child(door)

func _prop(parent: Node2D, texture: Texture2D, base: Vector2, canvas: Vector2, footprint: Rect2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.offset = Vector2(-canvas.x / 2.0, -canvas.y)
	s.position = base
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(s)
	if footprint.size != Vector2.ZERO:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = footprint.size
		shape.shape = box
		shape.position = footprint.get_center() - Vector2(canvas.x / 2.0, canvas.y)
		body.add_child(shape)
		s.add_child(body)
	return s

# --- interações ---

func _on_interaction(id: StringName) -> void:
	if _busy or _interior == null:
		return
	match id:
		&"quarto:janela":
			_set_window(not _window_open)
			_narrate(["Entrou um ventinho gostoso. Dá pra ouvir a rua acordando."] if _window_open \
					else ["Fechei a janela. A luz passa só pela cortina."])
		&"quarto:estante":
			_narrate(["Gibis, um dicionário e o livro de contos que a vó empresta."])
		&"casa:porta_quarto":
			_manager.switch_room(&"quarto", Vector2(236, 123))
		&"casa:porta_banheiro":
			_manager.switch_room(&"banheiro", Vector2(96, 112))
		&"casa:pia":
			_wash()
		&"casa:cadeira_cafe":
			_sit_down()

func _narrate(lines: Array) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))

func _say_mother(lines: Array, mood: StringName = &"normal") -> void:
	var typed: Array[String] = []
	typed.assign(lines)
	EventBus.dialog_requested.emit(DialogLine.speech_lines(typed, &"mae", mood))

func _wash() -> void:
	if GameState.garden.stage in [GardenMission.HAS_CAN, GardenMission.FILLED]:
		return        # a pia é do regador agora (GardenController)
	# a higiene (mãos, rosto, dentes, cabelo) é só no banheiro; a pia da cozinha é para a louça e o regador
	if GameState.morning.is_active() or GameState.night.active:
		_narrate(["A pia da cozinha é da louça. A higiene é no banheiro, meu bem."])
	else:
		_narrate(["A pia da cozinha, pingando de leve."])

func _on_exit_blocked() -> void:
	if GameState.night.active:
		_say_mother(["\"Já é noite, meu bem! Hoje não sai mais.\""], &"serio")
	else:
		var next := GameState.morning.next_hygiene()
		if next != &"":
			_say_mother(["\"Antes de sair: %s no banheiro, meu bem!\"" % MorningState.HYGIENE_NAMES[next]], &"serio")
		else:
			_say_mother(["\"Ei, primeiro o café da manhã, meu bem!\""], &"serio")
	var player := _street.player
	player.position.y -= 16.0

func _sit_down() -> void:
	if GameState.night.active:
		_have_dinner()
		return
	var m := GameState.morning
	match m.stage:
		MorningState.WOKE:
			_say_mother(["\"Antes de sentar: %s no banheiro, meu bem!\"" % MorningState.HYGIENE_NAMES[m.next_hygiene()]], &"serio")
		MorningState.WASHED:
			_choose_meal()
		MorningState.ATE:
			pass
		_:
			_narrate(["Já tomei café. Barriga cheia!"])

## O jantar da noite: um prato feito, a energia volta e o passo está cumprido.
func _have_dinner() -> void:
	var night := GameState.night
	if night.next_step() != &"jantar":
		_narrate(["Já jantei. Barriga cheia!"])
		return
	_busy = true
	_narrate(["Arroz, feijão e um bifinho. A mãe serve, a vó conta causo.", "Hmm! Delícia."])
	await EventBus.dialog_finished
	if GameSettings.snack_animations:
		await (_street.get_node("SnackAnimator") as SnackAnimator).play(&"lanche")
	GameState.energy.recover(GameState.BALANCE.energy_food)
	night.do_step(&"jantar")
	GameState.save_progress()
	_busy = false
	_narrate(["Agora: tomar banho no banheiro."])

func _choose_meal() -> void:
	_busy = true
	var token := _token
	var options: Array[String] = []
	for meal in MorningState.MEALS:
		options.append(MorningState.MEAL_NAMES[meal])
	var choice := await _menu.ask(options)
	if token != _token:
		return
	if choice < 0:
		_busy = false
		return
	GameState.morning.eat(MorningState.MEALS[choice])
	await _have_breakfast(token)

## Senta na cadeira de baixo, toma o café e levanta; depois pede para brincar e recebe a tarefa do lixo.
func _have_breakfast(token: int) -> void:
	var player := _street.player
	_sitting = true
	player.begin_cutscene()
	GameClock.hold(HOLD)
	var from := player.global_position
	for column in CLIPS.order(&"sentar"):
		if token != _token:
			return
		player.visual.move_to(_interior.entities.to_global(SEAT_BASE + CLIPS.offset_for(&"sentar", int(column))) - from)
		player.visual.play_clip_frame(&"sentar", int(column), CLIPS.row)
		await get_tree().create_timer(CLIPS.frame_seconds(&"sentar") / _speed()).timeout
	_spread = _prop(_interior.entities, TEX_SPREAD, TABLE_BASE + Vector2(0, 0.5), Vector2(56, 35), Rect2())
	await get_tree().create_timer(1.6 / _speed()).timeout
	if token != _token:
		return
	GameState.energy.recover(GameState.BALANCE.energy_food)        # o café da manhã: +20 (72 → 92)
	var name: String = MorningState.MEAL_NAMES[GameState.morning.meal]
	_narrate(["%s, com a vó contando causo e a mãe mexendo a panela." % name, "Hmm! Delícia."])
	await EventBus.dialog_finished
	if token != _token:
		return
	_stand_up()
	if GameSettings.snack_animations:
		# o último gole, em pé: pão com manteiga, pão com mortadela ou achocolatado
		var gesture: StringName = {&"manteiga": &"pao", &"mortadela": &"lanche", &"achocolatado": &"achocolatado"}.get(GameState.morning.meal, &"")
		await (_street.get_node("SnackAnimator") as SnackAnimator).play(gesture)
		if token != _token:
			return
	_narrate(["Posso ir brincar?"])
	await EventBus.dialog_finished
	if token != _token:
		return
	_ask_for_trash()

func _stand_up() -> void:
	var player := _street.player
	if _spread != null and is_instance_valid(_spread):
		_spread.queue_free()
	_spread = null
	player.visual.end_clip()
	player.visual.move_to(Vector2.ZERO)
	player.end_cutscene()
	GameClock.release_hold(HOLD)
	_sitting = false

func _ask_for_trash() -> void:
	var asked := false
	if GameState.chore.state == ChoreQuest.NOT_ASKED:
		asked = GameState.chore.ask(GameState.inventory)     # a missão existente, uma única vez
	GameState.morning.finish()
	GameState.note_event(&"primeira_manha")                   # para o caderno (uma vez; sem spoiler)
	_busy = false
	if asked:
		_say_mother(["\"Pode, mas antes leva esse saco de lixo pra lixeira da rua, por favor.\"",
				"\"E volta antes de escurecer, hein!\"", "Você ganhou um saco de lixo."])
	else:
		_say_mother(["\"Pode brincar! Qualquer coisa eu te chamo.\""])

func _speed() -> float:
	return maxf(GameSettings.cutscene_time_scale, 0.001)

## Novo dia: solta tudo.
func _cancel() -> void:
	_token += 1
	_busy = false
	if _sitting:
		_stand_up()
	GameClock.release_hold(HOLD)
	_menu.cancel()

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
