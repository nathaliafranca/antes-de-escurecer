class_name TrashSequence
extends Node
## Jogar o lixo fora (missão da mãe). Com a tarefa pedida e o saco na mão, o personagem vira para a
## lixeira, o controle trava e o saco sai da mão num arco curto e some lá dentro (~0,7 s).
##  - O saco só é gasto e a tarefa só é marcada como feita no POUSO (um único ponto de confirmação):
##    se a cena for interrompida antes (cancel), o saco continua no inventário e a tarefa intacta.
##  - Sem tarefa/sem saco/já feita: não joga nada; só comenta a lixeira, sem repetir a mesma fala.
##  - Pede dois efeitos sonoros por EventBus.sfx_requested (saco de plástico e batida na lixeira).

const HOLD := &"trash"
## Duração do arremesso (s) e pontos da animação do protótipo do Codex (art_source/lixo): o braço
## faz 4 quadros em 0–0,8 da cena, o saco sobe na mão até 0,32 e voa em arco até 0,96.
const DURATION := 0.86
const LIFT_UNTIL := 0.32
const LANDS_AT := 0.96
const ARC_HEIGHT := 55.0
const MOUTH_OFFSET := Vector2(0, -21)     # da base da lixeira até a boca (interação em y 232 → 211)
const CAN_EMPTY: Texture2D = preload("res://assets/sprites/props/lixo/prop_lixeira_vazia.png")
const CAN_FULL: Texture2D = preload("res://assets/sprites/props/lixo/prop_lixeira_cheia.png")
const CAN_SYMBOL := "l"

## Há uma cena em andamento (bloqueia nova interação com a lixeira).
var active := false
## Etapa atual (testes e depuração): preparar, arremessar, dentro.
var stage: StringName = &""

var _street: Street
var _token := 0
var _tween: Tween
var _flying: Sprite2D
var _look: LinePool
var _item: CarryItem
var _dir := Vector2.DOWN
var _start := Vector2.ZERO
var _mouth := Vector2.ZERO

func _ready() -> void:
	_street = get_parent() as Street
	_look = LinePool.new([], GameState.rng)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): cancel())
	GameState.chore.state_changed.connect(func(_s): refresh_can())
	refresh_can.call_deferred()      # o cenário é montado depois dos filhos da rua

## A lixeira mostra o saco dentro depois de jogar o lixo (e volta a ficar vazia no dia seguinte).
func refresh_can() -> void:
	var can := _street.scenery_by_symbol.get(CAN_SYMBOL) as Sprite2D
	if can != null:
		can.texture = CAN_FULL if can_is_full() else CAN_EMPTY

func can_is_full() -> bool:
	return GameState.chore.state == ChoreQuest.DONE or GameState.chore.state == ChoreQuest.REWARDED

func _on_interaction(id: StringName) -> void:
	if id != InteractionRules.TRASH_ID or active:
		return
	if InteractionRules.can_throw_trash(GameState.chore, GameState.inventory):
		_run()
	else:
		_look.lines = InteractionRules.trash_look_pool(GameState.chore)
		EventBus.dialog_requested.emit(PackedStringArray([_look.next()]))

func _run() -> void:
	var player := _street.player
	var can := _street.objects.get_node_or_null("lixeira") as Node2D
	_item = CarryRegistry.find(ChoreQuest.BAG)
	if can == null or _item == null or _item.flight_sheet == null:
		push_error("TrashSequence: lixeira ou aparência do saco não encontrada")
		return
	active = true
	_token += 1
	var token := _token
	stage = &"preparar"
	GameClock.hold(HOLD)
	player.begin_cutscene()
	_dir = _direction_to(player.global_position, can.global_position)
	player.facing = _dir
	player.visual.set_pose(false, _dir)
	_start = player.global_position + player.visual.position + Vector2(6.0 if _dir == Vector2.RIGHT else -6.0, -13.0)
	_mouth = can.global_position + MOUTH_OFFSET
	# o saco da mão (camada de sobreposição) sai; só o saco em voo e o braço ficam na tela
	player.carry.suppress(true)
	_flying = Sprite2D.new()
	_flying.texture = _item.flight_sheet
	_flying.hframes = 4
	_flying.centered = false
	_flying.offset = Vector2(-5, 0)
	_flying.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flying.z_index = 5
	_street.add_child(_flying)
	_apply(0.0, player)
	EventBus.sfx_requested.emit(&"sfx_saco_plastico")
	stage = &"arremessar"
	await _play(0.0, LANDS_AT, player, token)
	if token != _token:
		return
	# pousou: único ponto de confirmação (gasta o saco e conclui a tarefa); o saco some dentro
	stage = &"dentro"
	var done := GameState.chore.throw_bag(GameState.inventory)
	EventBus.sfx_requested.emit(&"sfx_lixeira_impacto")
	_flying.visible = false
	await _play(LANDS_AT, 1.0, player, token)
	if token != _token:
		return
	_finish(player)
	if done:
		EventBus.dialog_requested.emit(PackedStringArray(["Pof! O saco foi pro lugar certo.", "Agora é só contar pra mãe."]))

## Um pedaço da animação (u de 0 a 1 = a cena toda).
func _play(from_u: float, to_u: float, player: Player, token: int) -> void:
	if token != _token:
		return
	_tween = create_tween()
	_tween.tween_method(func(u: float): _apply(u, player), from_u, to_u, DURATION * (to_u - from_u) / _speed())
	await _tween.finished

## Desenha o quadro da cena em `u`: braço (4 quadros) e saco (sobe na mão, depois voa girando em arco).
func _apply(u: float, player: Player) -> void:
	player.carry.show_arm(mini(3, int(u * 5.0)))
	if _flying == null or not _flying.visible:
		return
	var p := maxf(0.0, (u - LIFT_UNTIL) / (1.0 - LIFT_UNTIL))
	var lift := -10.0 * minf(1.0, u / LIFT_UNTIL)
	var from := Vector2(_start.x, _start.y + lift)
	_flying.frame = mini(3, int(p * 4.0))
	_flying.global_position = from.lerp(_mouth, p) + Vector2(0, -ARC_HEIGHT * p * (1.0 - p))

## Interrompe a cena (ex.: novo dia) sem perder o saco nem a tarefa, se ainda não pousou.
func cancel() -> void:
	if not active:
		return
	_token += 1
	_finish(_street.player)

func _finish(player: Player) -> void:
	if _tween != null:
		_tween.kill()
	if _flying != null:
		_flying.queue_free()
		_flying = null
	player.carry.show_arm(-1)
	player.carry.suppress(false)
	GameClock.release_hold(HOLD)
	player.end_cutscene()
	active = false
	stage = &""

static func _direction_to(from: Vector2, to: Vector2) -> Vector2:
	var d := to - from
	if absf(d.x) > absf(d.y):
		return Vector2.RIGHT if d.x > 0.0 else Vector2.LEFT
	return Vector2.DOWN if d.y >= 0.0 else Vector2.UP

func _speed() -> float:
	return maxf(GameSettings.cutscene_time_scale, 0.001)

## Saiu da árvore no meio de uma cena: não deixa o relógio retido para sempre.
func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
