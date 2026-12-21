class_name SnackAnimator
extends Node
## Toca o gesto de comer, beber ou comemorar (arte do PR #86): a criança fica de frente com o corpo
## "de lanche" (sem braços duplicados) e a roupa dela, o gesto passa uma vez (6 quadros por segundo; o
## chiclete ainda estoura a bola, a 10) e a pose e a direção de antes voltam. Interrompe sem deixar
## nada para trás: fim do dia, troca de ambiente, diálogo novo ou dia novo. O animador só desenha; quem
## chama já gastou o item e deu a energia, e nunca toca duas vezes ao mesmo tempo.

signal finished(completed: bool)

const SECONDS_PER_FRAME := 1.0 / 6.0
const BURST_SECONDS_PER_FRAME := 1.0 / 10.0
## Item (ou ação) → gesto. `lanche` é o pão com mortadela; `pao` o pão com manteiga do café da manhã.
const GESTURES := {
	&"picole": &"picole", &"chiclete": &"chiclete", &"geladinho": &"geladinho", &"pacoca": &"pacoca",
	&"pirulito": &"pirulito", &"salgadinho": &"salgadinho", &"manga": &"manga", &"lanche": &"lanche",
	&"agua": &"agua", &"pao": &"pao", &"achocolatado": &"achocolatado", &"moeda": &"moeda",
}

var playing := false
var current: StringName = &""
var frames_shown := 0
## Os gestos já tocados (para os testes).
var history: Array[StringName] = []
var _street: Street
var _token := 0
var _overlay: Sprite2D

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.day_ended.connect(func(_r): cancel())
	EventBus.day_started.connect(func(_d): cancel())
	EventBus.area_changed.connect(func(_a): cancel())
	EventBus.dialog_requested.connect(func(_l): cancel())

static func gesture_for(item: StringName) -> StringName:
	return GESTURES.get(item, &"")

## Toca o gesto de `item`. Devolve true se terminou inteiro, false se foi interrompido (ou não há gesto).
func play(item: StringName) -> bool:
	var gesture := gesture_for(item)
	if gesture == &"" or playing or not SnackArt.exists(gesture):
		return false
	var player := _street.player
	if GameClock.day_over:
		return false
	playing = true
	current = item
	history.append(item)
	frames_shown = 0
	_token += 1
	var token := _token
	player.begin_cutscene()
	player.visual.visible = false
	player.carry.visible = false
	_overlay = Sprite2D.new()
	_overlay.centered = false
	_overlay.offset = Vector2(-12, -32)
	_overlay.hframes = SnackArt.FRAMES
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	player.add_child(_overlay)
	player.move_child(_overlay, player.visual.get_index() + 1)
	var scale := maxf(GameSettings.cutscene_time_scale, 0.001)
	if item == &"moeda":
		EventBus.sfx_requested.emit(&"sfx_confirma")          # o plim de achar a moeda (som provisório)
	var sequence: Array = [[gesture, SECONDS_PER_FRAME]]
	if item == &"chiclete":
		sequence.append([&"estouro", BURST_SECONDS_PER_FRAME])          # depois da bola, o estouro (uma vez)
	for part in sequence:
		if part[0] == &"estouro":
			EventBus.sfx_requested.emit(&"sfx_bolha")          # o estouro da bola de chiclete
		_overlay.texture = SnackArt.strip(part[0])
		for f in SnackArt.FRAMES:
			if token != _token:
				return false
			_overlay.frame = f
			frames_shown += 1
			await get_tree().create_timer(float(part[1]) / scale).timeout
	if token != _token:
		return false
	_restore()
	finished.emit(true)
	return true

## Interrompe agora: o corpo, a direção e o controle voltam como estavam.
func cancel() -> void:
	if not playing:
		return
	_token += 1
	_restore()
	finished.emit(false)

func _restore() -> void:
	playing = false
	current = &""
	var player := _street.player
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.queue_free()
	_overlay = null
	if player != null and is_instance_valid(player):
		player.visual.visible = true
		player.carry.visible = true
		player.end_cutscene()
