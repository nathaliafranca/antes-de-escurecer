class_name AreaManager
extends Node
## Troca de área (rua ↔ interiores) com fade. O jogador, o HUD, o inventário, o relógio e o resto
## do estado continuam os mesmos: só muda o cenário.
##  - Ao entrar: o chão, as estruturas e os objetos da rua saem da árvore (ficam guardados, com o
##    estado deles), a sala é montada e o jogador passa a morar dentro dela (para o y-sort).
##  - Ao sair: o contrário; o jogador volta para onde estava na rua, perto da porta.

const STREET := &"rua"
## id do objeto-porta na rua → sala.
const DOORS := {&"casa": &"casa", &"mercearia": &"mercearia"}
const INTERIOR_SCENE := preload("res://src/world/interior.tscn")
const SCREEN := Rect2i(0, 0, 480, 270)

@export var fade_seconds: float = 0.25

var current: StringName = STREET
var busy := false
var interior: Interior

var _street: Street
var _player: Player
var _fade_rect: ColorRect
var _street_slots: Array[Dictionary] = []   # {node, index} do chão, estruturas e objetos
var _player_index := 0
var _return_position := Vector2.ZERO
var _street_limits := Rect2i()

func _ready() -> void:
	_street = get_parent() as Street
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade_rect)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(_on_day_started)

func _on_interaction(id: StringName) -> void:
	if current == STREET and DOORS.has(id):
		go_to(DOORS[id])

## Entra numa sala. Só funciona a partir da rua.
func go_to(area_id: StringName) -> void:
	if busy or current != STREET or _street.player.in_cutscene:
		return   # sem trocar de área no meio de uma cena (ex.: jogando o lixo)
	busy = true
	_freeze(true)
	await _fade(1.0)
	_enter_interior(area_id)
	await _fade(0.0)
	_freeze(false)
	busy = false
	EventBus.area_entered.emit(area_id)

## Volta para a rua, perto de onde o jogador estava.
func return_to_street() -> void:
	if busy or current == STREET:
		return
	if (GameState.morning.is_active() or GameState.night.active) and current == &"casa":
		EventBus.exit_blocked.emit()      # de manhã: primeiro a higiene e o café; à noite: não volta mais à rua
		return
	busy = true
	_freeze(true)
	await _fade(1.0)
	_leave_interior()
	await _fade(0.0)
	_freeze(false)
	busy = false
	EventBus.area_entered.emit(STREET)

## Passa de uma sala para outra (ex.: quarto ↔ casa), com fade, sem voltar à rua.
func switch_room(area_id: StringName, spawn: Vector2) -> void:
	if busy or current == STREET or _street.player.in_cutscene:
		return
	busy = true
	_freeze(true)
	await _fade(1.0)
	_player.reparent(_street, false)
	_street.remove_child(interior)
	interior.queue_free()
	var room := InteriorData.for_area(area_id)
	interior = INTERIOR_SCENE.instantiate()
	_street.add_child(interior)
	_street.move_child(interior, 0)
	interior.position = room.offset
	interior.setup(room)
	interior.exit_requested.connect(return_to_street)
	interior.room_exit_requested.connect(switch_room)
	_player.reparent(interior.entities, false)
	_player.position = spawn
	_player.reset_to_idle()
	current = area_id
	EventBus.area_changed.emit(area_id)
	await _fade(0.0)
	_freeze(false)
	busy = false
	EventBus.area_entered.emit(area_id)

func _freeze(on: bool) -> void:
	_player = _street.player
	GameClock.frozen = on
	_player.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT

func _fade(to_alpha: float) -> void:
	if fade_seconds <= 0.0:
		_fade_rect.color.a = to_alpha
		await get_tree().process_frame
		return
	var tween := create_tween()
	tween.tween_property(_fade_rect, "color:a", to_alpha, fade_seconds)
	await tween.finished

func _enter_interior(area_id: StringName) -> void:
	var room := InteriorData.for_area(area_id)
	_return_position = _player.position
	_street_limits = _street.camera_limits
	_player_index = _player.get_index()
	_street_slots.clear()
	for node in _street.detachable_nodes():
		_street_slots.append({"node": node, "index": node.get_index()})
	_street_slots.sort_custom(func(a, b): return a.index < b.index)   # restaura de baixo para cima
	for slot in _street_slots:
		_street.remove_child(slot.node)
	interior = INTERIOR_SCENE.instantiate()
	_street.add_child(interior)
	_street.move_child(interior, 0)
	interior.position = room.offset
	interior.setup(room)
	interior.exit_requested.connect(return_to_street)
	interior.room_exit_requested.connect(switch_room)
	_player.reparent(interior.entities, false)
	_player.position = room.spawn
	_player.facing = Vector2.UP
	_player.reset_to_idle()
	_street.apply_camera_limits(SCREEN)
	current = area_id
	EventBus.area_changed.emit(area_id)

func _leave_interior() -> void:
	_player.reparent(_street, false)
	for slot in _street_slots:
		_street.add_child(slot.node)
		_street.move_child(slot.node, slot.index)
	_street.move_child(_player, _player_index)
	_player.position = _return_position
	_player.facing = Vector2.DOWN
	_player.reset_to_idle()
	_street.apply_camera_limits(_street_limits)
	_street.remove_child(interior)
	interior.queue_free()
	interior = null
	current = STREET
	EventBus.area_changed.emit(STREET)

## Um novo dia sempre começa na rua (o jogador pode ter dormido dentro de casa).
func _on_day_started(day: int) -> void:
	if busy:
		return
	# todo novo dia começa em casa, no quarto (o primeiro dia é da primeira manhã guiada)
	if GameSettings.start_day_at_home and day > 1:
		_wake_at_home()
		return
	if current != STREET and not busy:
		_player = _street.player
		_leave_interior()

## Acorda no quarto: da rua entra pela porta de casa (fade); de dentro, troca de sala.
func _wake_at_home() -> void:
	_player = _street.player
	var spawn := Vector2(91, 93)
	if current == STREET:
		go_to(&"quarto")
	elif current == &"quarto":
		_player.position = spawn
		_player.reset_to_idle()
	else:
		switch_room(&"quarto", spawn)
