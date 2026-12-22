class_name HandController
extends Node
## O item na mão (teclas 1 a 9 e 0): escolhe o espaço da mochila pela posição, destaca na barra e mostra
## o objeto na mão da criança; a mesma tecla guarda. Não gasta nada (comer é pela mochila, M). Não vale
## com diálogo, telas, minigames, desenho ou cena em andamento. Sai da mão quando o item acaba.

const SLOTS := 10
const HAND_AT := {Vector2.DOWN: Vector2(8, -13), Vector2.UP: Vector2(8, -15), Vector2.LEFT: Vector2(-9, -14), Vector2.RIGHT: Vector2(9, -14)}

var _street: Street
var _icon: Sprite2D
var _blocked := 0

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.dialog_requested.connect(func(_l): _blocked += 1)
	EventBus.dialog_finished.connect(func(): _blocked = maxi(_blocked - 1, 0))
	EventBus.reward_requested.connect(func(_r): _blocked += 1)
	EventBus.reward_closed.connect(func(_i): _blocked = maxi(_blocked - 1, 0))
	EventBus.modal_opened.connect(func(_id): _blocked += 1)
	EventBus.modal_closed.connect(func(_id): _blocked = maxi(_blocked - 1, 0))
	EventBus.day_started.connect(func(_d): _blocked = 0)
	GameState.held_changed.connect(_refresh)
	_icon = Sprite2D.new()
	_icon.name = "NaMao"
	_icon.z_index = 1
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.visible = false
	_attach.call_deferred()

func _attach() -> void:
	if _street.player != null and is_instance_valid(_icon):
		_street.player.add_child(_icon)

## A tecla (physical_keycode) escolhe qual espaço? -1 = não é uma tecla de espaço.
static func slot_for_key(keycode: int) -> int:
	if keycode >= KEY_1 and keycode <= KEY_9:
		return keycode - KEY_1
	if keycode == KEY_0:
		return 9
	return -1

func can_equip() -> bool:
	var player := _street.player
	return _blocked == 0 and not GameClock.day_over and player != null and not player.in_cutscene

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var slot := slot_for_key(event.physical_keycode)
	if slot < 0 or not can_equip():
		return
	GameState.select_slot(slot)
	get_viewport().set_input_as_handled()

func _refresh() -> void:
	if _icon == null:
		return
	var held := GameState.held_item
	var data := ItemDB.find(held) if held != &"" else null
	_icon.visible = data != null and data.icon != null
	if _icon.visible:
		_icon.texture = data.icon

func _process(_delta: float) -> void:
	if _icon == null or not _icon.visible:
		return
	var player := _street.player
	_icon.position = HAND_AT.get(player.facing, HAND_AT[Vector2.DOWN])
	_icon.visible = not player.in_cutscene       # os gestos (comer, desenhar) usam as mãos

func hand_icon() -> Sprite2D:
	return _icon
