class_name DeskController
extends Node
## A escrivaninha do quarto (PR #89): a criança chega por cima da cadeira, aperta E, senta e desenha numa
## folha (DrawingScreen). Ao terminar, guarda na coleção ou entrega à mãe ou à vó (cada uma reage com a sua
## fala). Sair deixa o rascunho guardado e devolve o controle em piso livre. Nada de folha vazia.

const ROOM := &"quarto"
const TEX_CHAIR: Texture2D = preload("res://assets/fx/pracinha/fx_cadeira.png")          # 28×26
const TEX_DESK: Texture2D = preload("res://assets/fx/pracinha/fx_escrivaninha_frente.png") # 60×26
const TEX_PAPER: Texture2D = preload("res://assets/fx/pracinha/fx_papel.png")            # 48×15
const CLIPS: ClipSet = preload("res://data/character/player_clips.tres")
const CHAIR_AT := Vector2(39, 132)
const DESK_AT := Vector2(24, 152)
const PAPER_AT := Vector2(30, 141)
const SEAT_BASE := Vector2(53, 158)            # pés da criança sentada (a base da cadeira)
const STAND_AT := Vector2(54, 130)             # piso livre acima da cadeira, onde ela levanta
const REACTIONS := {
	&"mae": ["\"Que lindo, meu bem! Vou pôr na geladeira com o ímã.\""],
	&"avo": ["\"Esse vai ficar do ladinho da minha cama, viu?\""],
	&"colecao": ["Guardei na minha coleção de desenhos. Dá pra ver no caderno."],
}

var _street: Street
var _inside := false
var _busy := false
var _sitting := false
var _token := 0
var screen: DrawingScreen
var _interior: Interior

func _ready() -> void:
	_street = get_parent() as Street
	screen = DrawingScreen.new()
	screen.name = "DrawingScreen"
	_street.add_child.call_deferred(screen)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.area_changed.connect(_on_area_changed)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): _cancel())

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id == ROOM
	if not _inside:
		return
	_interior = (_street.get_node("AreaManager") as AreaManager).interior
	var e := _interior.entities
	var chair := _sprite(e, TEX_CHAIR, CHAIR_AT, Vector2(CHAIR_AT.x, CHAIR_AT.y + 26.0))
	chair.name = "cadeira_mesa"
	var desk := _sprite(e, TEX_DESK, DESK_AT, Vector2(DESK_AT.x, DESK_AT.y + 26.0))
	desk.name = "escrivaninha"
	# o papel fica por cima da mesa e da criança: ordena junto da frente da mesa, mas desenha no tampo (y 141)
	var paper := _sprite(e, TEX_PAPER, PAPER_AT, Vector2(PAPER_AT.x, DESK_AT.y + 27.0))
	paper.offset = Vector2(0, PAPER_AT.y - (DESK_AT.y + 27.0))
	paper.name = "papel_mesa"
	_interior.add_interaction(&"escrivaninha", Rect2(44, 126, 22, 12), "Sentar e desenhar")

## Desenha `texture` com o canto superior esquerdo em `top_left`, ordenando pelos pés (`feet`).
func _sprite(parent: Node2D, texture: Texture2D, top_left: Vector2, feet: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.centered = false
	s.position = feet
	s.offset = top_left - feet
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(s)
	return s

func _on_area_changed(_area: StringName) -> void:
	if _sitting and _street != null and (_street.get_node("AreaManager") as AreaManager).current != ROOM:
		_cancel()

func _on_interaction(id: StringName) -> void:
	if id != &"quarto:escrivaninha" or not _inside or _busy:
		return
	if GameState.morning.is_active():
		EventBus.dialog_requested.emit(PackedStringArray(["Agora não: primeiro a higiene e o café da manhã."]))
		return
	if GameState.night.active and GameState.night.next_step() != &"reza":
		EventBus.dialog_requested.emit(PackedStringArray(["Hora de dormir está chegando. Antes: %s." % NightState.STEP_NAMES[GameState.night.next_step()]]))
		return
	_sit_and_draw()

func _speed() -> float:
	return maxf(GameSettings.cutscene_time_scale, 0.001)

func _sit_and_draw() -> void:
	_busy = true
	_sitting = true
	var token := _token
	var player := _street.player
	player.begin_cutscene()
	# o corpo vai para a cadeira: assim a criança sentada ordena na frente da cadeira e atrás do tampo
	player.global_position = _interior.entities.to_global(SEAT_BASE + Vector2(0, 1))
	var from := player.global_position
	for column in CLIPS.order(&"sentar"):
		if token != _token:
			return
		player.visual.move_to(_interior.entities.to_global(SEAT_BASE + Vector2(0, 1) + CLIPS.offset_for(&"sentar", int(column))) - from)
		player.visual.play_clip_frame(&"sentar", int(column), CLIPS.row)
		await get_tree().create_timer(CLIPS.frame_seconds(&"sentar") / _speed()).timeout
	if token != _token:
		return
	screen.open()
	var target: StringName = await screen.closed
	if token != _token:
		return
	_stand_up()
	if target != &"":
		GameState.save_progress()
		var lines: Array = REACTIONS[target]
		if target == &"colecao":
			EventBus.dialog_requested.emit(PackedStringArray(lines))
		else:
			EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, target, &"alegre"))
		await EventBus.dialog_finished
	else:
		GameState.save_progress()       # o rascunho fica guardado
	_busy = false

func _stand_up() -> void:
	var player := _street.player
	player.visual.end_clip()
	player.visual.move_to(Vector2.ZERO)
	player.global_position = _interior.entities.to_global(STAND_AT)
	player.end_cutscene()
	_sitting = false

## Novo dia, ou saiu do quarto no meio: solta tudo.
func _cancel() -> void:
	_token += 1
	if screen != null and screen.is_open():
		screen.close(&"")
	if _sitting and _street != null and _street.player != null:
		_street.player.visual.end_clip()
		_street.player.visual.move_to(Vector2.ZERO)
		_street.player.end_cutscene()
	_sitting = false
	_busy = false
