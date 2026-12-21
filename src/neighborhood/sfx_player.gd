class_name SfxPlayer
extends Node
## Toca os efeitos provisórios do SfxBank quando alguém pede por EventBus.sfx_requested.
## Pedidos sem som ainda (ex.: saco de plástico) são ignorados sem erro.

const POOL := 4

var played: Array[StringName] = []       # para os testes
var skipped_overlaps := 0                # pedidos ignorados porque o mesmo som ainda tocava
var _players: Array[AudioStreamPlayer] = []
var _playing_id: Dictionary = {}         # player → id que ele toca
var _next := 0

func _ready() -> void:
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = -12.0
		add_child(p)
		_players.append(p)
	EventBus.sfx_requested.connect(_on_sfx)

func _on_sfx(sfx_id: StringName) -> void:
	var stream := SfxBank.stream(sfx_id)
	if stream == null:
		return
	# não sobrepõe dois players para o mesmo efeito: se ele ainda toca, o novo pedido é ignorado
	for pl in _players:
		if pl.playing and _playing_id.get(pl, &"") == sfx_id:
			skipped_overlaps += 1
			return
	played.append(sfx_id)
	var p := _players[_next % POOL]
	_playing_id[p] = sfx_id
	_next += 1
	p.stream = stream
	p.play()
