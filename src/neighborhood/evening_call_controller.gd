class_name EveningCallController
extends Node
## O chamado da mãe no fim da tarde (aprovado pela autora): às 18h um balão "Vem pra casa!" sai da
## casa (com uma indicação discreta da direção se a criança está longe); chamados extras até 18h30;
## às 18h30, se a criança ainda está na rua, a mãe sai pelo portão, olha para a rua e chama de
## novo, e dá para falar com ela. Dentro de casa nada disso acontece, e a mãe nunca aparece dentro
## e fora ao mesmo tempo (ao entrar em casa a mãe do portão some). Regras em EveningCall.
## Sem efeito de regra (paciência, fim do dia): isso depende da autora.

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const TEX_CALLING: Texture2D = preload("res://assets/sprites/npcs/vizinhanca/npc_mae_chamando.png")
const DOOR_FEET := Vector2(136, 150)
const GATE_FEET := Vector2(180, 151)
const WALK_SPEED := 40.0
const BUBBLE_AT := Vector2(150, 116)
const FAR_PIXELS := 200.0

var schedule := EveningCall.new()
var bubble: SpeechBubble
var mother: NpcActor
var mother_at_gate := false
var indicator: Label

var _street: Street
var _outside := true
var _talk: Interactable
var _gate_turn := 0
var _tween: Tween
var _stale: Array[Node] = []

func _ready() -> void:
	_street = get_parent() as Street
	schedule = EveningCall.new(GameState.rng)
	_apply_config()
	EventBus.time_changed.connect(_on_time)
	EventBus.area_changed.connect(_on_area_changed)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.day_started.connect(func(_d): _reset())
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.mother_call_reason.connect(func(_id, text): if _outside and bubble != null: bubble.say(text, 4.0))
	_populate.call_deferred()

func _apply_config() -> void:
	schedule.first_minute = BALANCE.evening_first_call_minute
	schedule.gate_minute = BALANCE.evening_gate_minute
	schedule.interval = BALANCE.evening_call_interval_minutes

func _populate() -> void:
	bubble = SpeechBubble.new()
	bubble.position = BUBBLE_AT
	_street.add_child(bubble)
	_street.scenery_nodes.append(bubble)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	indicator = Label.new()
	indicator.add_theme_font_override("font", preload("res://assets/fonts/varanda.fnt"))
	indicator.add_theme_font_size_override("font_size", 12)
	indicator.add_theme_color_override("font_color", Color("FFDA7B"))
	indicator.add_theme_constant_override("outline_size", 3)
	indicator.add_theme_color_override("font_outline_color", Color("2A1F3A"))
	indicator.position = Vector2(0, 96)
	indicator.size = Vector2(480, 14)
	indicator.visible = false
	indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(indicator)

func _reset() -> void:
	schedule.reset()
	_dismiss()
	if bubble != null:
		bubble.hide_now()
	if indicator != null:
		indicator.visible = false

func _on_area_changed(area_id: StringName) -> void:
	_outside = area_id == AreaManager.STREET
	if not _outside:
		_dismiss()                   # a criança entrou: a mãe do portão some (a de dentro está em casa)
		if indicator != null:
			indicator.visible = false

func _on_area_entered(area_id: StringName) -> void:
	if area_id == AreaManager.STREET:
		_free_stale()
		_check_gate(int(GameClock.model.minutes))

# --- chamados ---

func _on_time(minutes: int) -> void:
	for text in schedule.due_messages(minutes):
		GameState.evening_called = true       # a partir do primeiro chamado, voltar para casa encerra o dia
		if _outside:
			_call_out(text)
	_check_gate(minutes)

func _call_out(text: String) -> void:
	if bubble == null:
		return
	bubble.say(text, 4.0)
	EventBus.sfx_requested.emit(&"sfx_vem_pra_casa")
	var dx := _street.player.global_position.x - BUBBLE_AT.x
	if absf(dx) > FAR_PIXELS and indicator != null:
		indicator.text = "< Mãe: \"%s\"" % text if dx > 0.0 else "Mãe: \"%s\" >" % text
		indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if dx > 0.0 else HORIZONTAL_ALIGNMENT_RIGHT
		indicator.visible = true
		get_tree().create_timer(4.0).timeout.connect(func(): if indicator != null: indicator.visible = false)

func _check_gate(minutes: int) -> void:
	if mother != null or not schedule.should_go_to_gate(minutes, _outside) or bubble == null:
		return
	schedule.gate_done = true
	mother_at_gate = true
	mother = NpcActor.new()
	mother.position = DOOR_FEET
	_street.add_child(mother)
	_street.scenery_nodes.append(mother)
	mother.setup(NpcCatalog.idle(&"mae"), NpcCatalog.FRAME, SpriteDirection.RIGHT)
	mother.set_animation(NpcCatalog.breathe(&"mae"), NpcCatalog.walk(&"mae"))
	mother.face_toward(GATE_FEET)
	mother.set_walking(true)
	var seconds := DOOR_FEET.distance_to(GATE_FEET) / WALK_SPEED / maxf(GameSettings.cutscene_time_scale, 0.001)
	_tween = create_tween()
	_tween.tween_property(mother, "position", GATE_FEET, seconds)
	_tween.tween_callback(_arrived)

func _arrived() -> void:
	if mother == null:
		return
	mother.set_walking(false)
	mother.face_toward(mother.global_position + Vector2(0, 40))      # olha para a rua
	mother.set_one_row(TEX_CALLING)                                  # e chama (arte do PR #44)
	bubble.position = GATE_FEET + Vector2(0, -42)
	bubble.say("Vem pra casa agora!", 6.0)
	EventBus.sfx_requested.emit(&"sfx_vem_pra_casa")
	_talk = Street.INTERACTABLE_SCENE.instantiate()
	var data := InteractableData.new()
	data.id = &"mae_portao"
	data.prompt = "Falar com a mãe"
	data.visual_rect = Rect2()
	data.area_size = Vector2(30, 24)
	_talk.position = GATE_FEET + Vector2(0, 6)
	_street.add_child(_talk)
	_street.scenery_nodes.append(_talk)
	_talk.setup(data)

func _on_interaction(id: StringName) -> void:
	if id != &"mae_portao":
		return
	var pool := [["\"Já escureceu, meu bem! Entra agora.\"", "\"O jantar tá na mesa.\""],
			["\"Eu já chamei, hein! Vamos pra dentro.\""]]
	var lines: Array[String] = []
	lines.assign(pool[_gate_turn % pool.size()])
	_gate_turn += 1
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"mae", &"serio"))

## A mãe do portão some (criança entrou em casa, novo dia). Se a rua está guardada (a criança está
## dentro), os nós só se escondem e são liberados na volta: o AreaManager ainda os tem na lista.
func _dismiss() -> void:
	if _tween != null:
		_tween.kill()
	for node in [_talk, mother]:
		if node == null or not is_instance_valid(node):
			continue
		node.visible = false
		if node is Interactable:
			node.monitorable = false
		_stale.append(node)
	_talk = null
	mother = null
	mother_at_gate = false
	if bubble != null:
		bubble.position = BUBBLE_AT
	_free_stale()

func _free_stale() -> void:
	if not _outside:
		return
	for node in _stale:
		if is_instance_valid(node):
			_street.scenery_nodes.erase(node)
			node.queue_free()
	_stale.clear()
