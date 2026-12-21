class_name TrashSequence
extends Node
## Jogar o lixo fora (missão da mãe). Com a tarefa pedida e o saco na mão, o personagem vira para a
## lixeira, o controle trava e o saco sai da mão num arco curto e some lá dentro (~0,7 s).
##  - O saco só é gasto e a tarefa só é marcada como feita no POUSO (um único ponto de confirmação):
##    se a cena for interrompida antes (cancel), o saco continua no inventário e a tarefa intacta.
##  - Sem tarefa/sem saco/já feita: não joga nada; só comenta a lixeira, sem repetir a mesma fala.
##  - Pede dois efeitos sonoros por EventBus.sfx_requested (saco de plástico e batida na lixeira).

const HOLD := &"trash"
const WINDUP := 0.15
const FLIGHT := 0.4
const DROP := 0.15

## Há uma cena em andamento (bloqueia nova interação com a lixeira).
var active := false
## Etapa atual (testes e depuração): preparar, arremessar, dentro.
var stage: StringName = &""

var _street: Street
var _token := 0
var _tween: Tween
var _flying: Sprite2D
var _look: LinePool

func _ready() -> void:
	_street = get_parent() as Street
	_look = LinePool.new([], GameState.rng)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): cancel())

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
	var item := CarryRegistry.find(ChoreQuest.BAG)
	if can == null or item == null:
		push_error("TrashSequence: lixeira ou aparência do saco não encontrada")
		return
	active = true
	_token += 1
	var token := _token
	stage = &"preparar"
	GameClock.hold(HOLD)
	player.begin_cutscene()
	var dir := _direction_to(player.global_position, can.global_position)
	player.facing = dir
	player.visual.set_pose(false, dir)
	var start := player.global_position + player.visual.position + item.hand_for(dir)
	_flying = Sprite2D.new()
	_flying.texture = item.texture
	_flying.centered = false
	_flying.offset = Vector2(-item.texture.get_width() / 2.0, 0)
	_flying.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flying.z_index = 5
	_flying.global_position = start
	_street.add_child(_flying)
	player.carry.suppress(true)
	EventBus.sfx_requested.emit(&"sfx_saco_plastico")
	# 1) o braço puxa para trás
	await _move(start, start - dir * 2.0, WINDUP, token)
	if token != _token:
		return
	# 2) o saco voa num arco até a boca da lixeira
	stage = &"arremessar"
	var mouth := can.global_position + Vector2(0, -6)
	await _arc(start - dir * 2.0, mouth, token)
	if token != _token:
		return
	# 3) pousa: único ponto de confirmação (gasta o saco e conclui a tarefa)
	stage = &"dentro"
	var done := GameState.chore.throw_bag(GameState.inventory)
	EventBus.sfx_requested.emit(&"sfx_lixeira_impacto")
	await _move(mouth, mouth + Vector2(0, 6), DROP, token)
	if token != _token:
		return
	_finish(player)
	if done:
		EventBus.dialog_requested.emit(PackedStringArray(["Pof! O saco foi pro lugar certo.", "Agora é só contar pra mãe."]))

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

func _move(from: Vector2, to: Vector2, seconds: float, token: int) -> void:
	if token != _token:
		return
	_tween = create_tween()
	_tween.tween_method(func(p: Vector2): _flying.global_position = p, from, to, seconds / _speed())
	await _tween.finished

## Arco: linha reta mais uma parábola para cima (pico de 10 px).
func _arc(from: Vector2, to: Vector2, token: int) -> void:
	if token != _token:
		return
	_tween = create_tween()
	_tween.tween_method(func(t: float):
		_flying.global_position = from.lerp(to, t) + Vector2(0, -10.0 * 4.0 * t * (1.0 - t)),
		0.0, 1.0, FLIGHT / _speed())
	await _tween.finished

func _speed() -> float:
	return maxf(GameSettings.cutscene_time_scale, 0.001)

## Saiu da árvore no meio de uma cena: não deixa o relógio retido para sempre.
func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
