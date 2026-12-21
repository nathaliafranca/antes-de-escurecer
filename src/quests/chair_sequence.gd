class_name ChairSequence
extends Node
## Sentar na cadeira da calçada (PR #18): o personagem senta de verdade e, se o chinelo está
## arrebentado e há um prego, conserta, comemora e recebe a tela de recompensa.
##
## Só o VISUAL vai até a cadeira (a colisão do jogador fica numa posição segura, sem sobrepor o
## assento). Durante a cena o controle fica travado, o HUD escondido e o relógio retido; ao terminar,
## tudo volta como estava (controle, posição, HUD e direção).
##  - Sucesso (chinelo arrebentado + prego): sentar → consertar → repair() UMA vez → comemorar → recompensa.
##  - Sem prego ou sem avaria: senta e segue as falas, sem consumir nada nem premiar.
## Tempos e ordem dos quadros: ClipSet (gerado da sequencia.json do Codex).

const CHAIR_ID := &"cadeira"
const CHAIR_SYMBOL := "e"
const HOLD := &"cutscene"
const SLIDE_SECONDS := 0.2
const REWARD: RewardData = preload("res://data/rewards/chinelo_consertado.tres")
const CLIPS: ClipSet = preload("res://data/character/player_clips.tres")

## A cena terminou. `repaired` = o chinelo foi consertado nesta cena.
signal finished(repaired: bool)

## Há uma cena em andamento (bloqueia nova interação com a cadeira).
var active := false
## Etapa atual (para os testes e a depuração): entrando, sentar, consertar, comemorar, recompensa, fala, saindo.
var stage: StringName = &""

var _token := 0
var _street: Street
var _saved: Dictionary = {}
var _tween: Tween

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_day): cancel())

func _on_interaction(id: StringName) -> void:
	if id == CHAIR_ID and not active:
		_run()

func _run() -> void:
	var player := _street.player
	var chair := _street.scenery_by_symbol.get(CHAIR_SYMBOL) as Node2D
	if chair == null:
		push_error("ChairSequence: cadeira não encontrada no cenário")
		return
	active = true
	_token += 1
	var token := _token
	var base := chair.global_position          # a base da cadeira (88, 149)
	var repaired := false
	_begin(player)
	stage = &"entrando"
	await _slide(player, base + CLIPS.offset_standing, token)
	if token != _token:
		return
	stage = &"sentar"
	await _play(&"sentar", player, base, token)
	if token != _token:
		return
	var quest := GameState.chinelo
	if quest.state == ChineloQuest.BROKEN and GameState.inventory.has(ChineloQuest.NAIL):
		stage = &"consertar"
		await _play(&"consertar", player, base, token)
		if token != _token:
			return
		repaired = quest.repair(GameState.inventory)      # uma única vez
		if repaired:
			stage = &"comemorar"
			await _play(&"comemorar", player, base, token)
			if token != _token:
				return
			stage = &"recompensa"
			EventBus.reward_requested.emit(REWARD)
			while token == _token:
				var closed: StringName = await EventBus.reward_closed
				if closed == REWARD.id:
					break
			if token != _token:
				return
	else:
		stage = &"fala"
		_say_story(quest)
		await EventBus.dialog_finished
		if token != _token:
			return
	await _finish(player, token, repaired)

## Interrompe a cena (ex.: troca de dia) e devolve tudo como estava.
func cancel() -> void:
	if not active:
		return
	_token += 1
	if _tween != null:
		_tween.kill()
	var player := _street.player
	player.visual.end_clip()
	player.visual.move_to(Vector2.ZERO)
	_restore_hud()
	GameClock.release_hold(HOLD)
	player.in_cutscene = false
	active = false
	stage = &""

# --- passos ---

func _begin(player: Player) -> void:
	var hud := _street.get_node_or_null("HUD") as CanvasLayer
	_saved = {"position": player.position, "facing": player.facing,
			"hud_visible": hud.visible if hud != null else true}
	if hud != null:
		hud.visible = false
	GameClock.hold(HOLD)
	player.begin_cutscene()

func _restore_hud() -> void:
	var hud := _street.get_node_or_null("HUD") as CanvasLayer
	if hud != null and _saved.has("hud_visible"):
		hud.visible = _saved["hud_visible"]

func _finish(player: Player, token: int, repaired: bool) -> void:
	stage = &"saindo"
	player.visual.end_clip()
	await _slide(player, player.global_position, token)     # o visual volta para o corpo
	if token != _token:
		return
	player.position = _saved["position"]
	player.facing = _saved["facing"]
	_restore_hud()
	GameClock.release_hold(HOLD)
	player.end_cutscene()
	active = false
	stage = &""
	finished.emit(repaired)

## Toca um clipe: quadro a quadro, na ordem e no tempo do Codex, com o visual junto da cadeira.
func _play(clip: StringName, player: Player, base: Vector2, token: int) -> void:
	for column in CLIPS.order(clip):
		if token != _token:
			return
		player.visual.move_to(base + CLIPS.offset_for(clip, int(column)) - player.global_position)
		player.visual.play_clip_frame(clip, int(column), CLIPS.row)
		await _wait(CLIPS.frame_seconds(clip))

## Desliza o visual até `target` (posição global), sem mexer no corpo do jogador.
func _slide(player: Player, target: Vector2, token: int) -> void:
	var to := target - player.global_position
	var from := player.visual.position
	if from.distance_to(to) < 1.0:
		player.visual.move_to(to)
		return
	_tween = create_tween()
	_tween.tween_method(player.visual.move_to, from, to, SLIDE_SECONDS / _speed())
	await _tween.finished

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / _speed()).timeout

func _speed() -> float:
	return maxf(GameSettings.cutscene_time_scale, 0.001)

func _say_story(quest: ChineloQuest) -> void:
	var lines := PackedStringArray()
	if quest.state == ChineloQuest.BROKEN:
		lines.append("O chinelo está arrebentado. Falta um prego pra consertar.")
		lines.append("Quem sabe tem algum perdido no mato por aí.")
	else:
		lines.append("Você sentou na cadeira de plástico. Ela range um pouco.")
		lines.append("Dá pra ver a rua inteira daqui.")
	EventBus.dialog_requested.emit(lines)
