class_name CharacterSelectScreen
extends CanvasLayer
## "Quem vai brincar?": a escolha de personagem do Novo jogo, antes da introdução (arte do PR #66).
## Menina ou menino, pele, cabelo, cor do cabelo e camiseta, com prévia animada que dá para girar.
## Teclado: ↑↓ escolhem a linha, ←→ mudam, Enter/E confirma, R ou Tab gira, Esc volta ao menu.
## Mouse: setas das caixas, "Começar as férias" e a prévia (gira). A escolha vai para `GameState.look`.

signal finished(action: StringName)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const BG: Texture2D = preload("res://assets/ui/telas/ui_escolha_sem_legenda.png")     # sem o "Girar" desenhado
const TEX_FOCUS: Texture2D = preload("res://assets/ui/telas/ui_foco_escolha.png")     # 148×28 em (282, 63 + linha × 30)
const FOCUS_AT := Vector2(282, 63)
const TURN_RECT := Rect2(86, 216, 96, 22)               # a área do "[R] Girar" (clique)
const LABEL_COLOR := Color("38212B")
const GOLD := Color("FFDA7B")
const START_ROW := 5
const ROW_X := 294.0
const ROW_W := 134.0
const ROW_Y := 65.0
const ROW_STEP := 30.0
const ROW_H := 24.0
const PREVIEW := Rect2(86, 62, 96, 128)
const HOLD := &"escolha"
const MODAL := &"escolha"

const ACTION_START := &"start"
const ACTION_BACK := &"back"

var look := PlayerLook.starter()
var row := 0
var facing := 0
var _open := false
var _shown_at := 0
var _canvas: Control
var _sheet: Texture2D

func _ready() -> void:
	layer = 11
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	look = PlayerLook.starter()
	row = 0
	facing = 0
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_rebuild_sheet()

func close(action: StringName) -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	if action == ACTION_START:
		GameState.set_look(look.copy())
	finished.emit(action)

func _rebuild_sheet() -> void:
	var a := PlayerLooks.appearance_for(look)
	_sheet = KidSprites.sheet(a, look.skin_ramp(), look.hair_ramp(), &"walk")
	_canvas.queue_redraw()

## Muda a linha `r` para o lado `delta` (a prévia acompanha).
func change(r: int, delta: int) -> void:
	if r < 0 or r >= PlayerLook.ROWS:
		return
	look.step(r, delta)
	_rebuild_sheet()

func rotate_preview() -> void:
	facing = (facing + 1) % 4
	_canvas.queue_redraw()

func _process(_delta: float) -> void:
	if _open:
		_canvas.queue_redraw()      # a prévia anda

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 150:
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		close(ACTION_BACK)
	elif event.is_action_pressed("move_up"):
		row = posmod(row - 1, START_ROW + 1)
	elif event.is_action_pressed("move_down"):
		row = posmod(row + 1, START_ROW + 1)
	elif event.is_action_pressed("move_left"):
		change(row, -1)
	elif event.is_action_pressed("move_right"):
		change(row, 1)
	elif event is InputEventKey and (event.keycode == KEY_R or event.keycode == KEY_TAB):
		rotate_preview()
	elif event.is_action_pressed("interact"):
		if row == START_ROW:
			close(ACTION_START)
		else:
			change(row, 1)
	_canvas.queue_redraw()

func _on_gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = event.position
	for r in PlayerLook.ROWS:
		var box := Rect2(ROW_X, ROW_Y + r * ROW_STEP, ROW_W, ROW_H)
		if box.has_point(p):
			row = r
			change(r, -1 if p.x < box.position.x + box.size.x / 2.0 else 1)
			return
	if Rect2(ROW_X, 217, ROW_W, 23).has_point(p):
		row = START_ROW
		close(ACTION_START)
	elif PREVIEW.grow(8).has_point(p) or TURN_RECT.has_point(p):
		rotate_preview()

func _text(t: String, at: Vector2, width: float, color: Color) -> void:
	_canvas.draw_string(FONT, at + Vector2(0, 10), t, HORIZONTAL_ALIGNMENT_CENTER, width, 12, color)

func _draw_screen() -> void:
	_canvas.draw_texture(BG, Vector2.ZERO)
	if _sheet != null:
		var frame := int(Time.get_ticks_msec() / 143) % 4
		_canvas.draw_texture_rect_region(_sheet, Rect2(PREVIEW.position, Vector2(96, 128)),
				Rect2(frame * 24, facing * 32, 24, 32))
	for r in PlayerLook.ROWS:
		var y := ROW_Y + r * ROW_STEP
		_text(look.option_name(r), Vector2(ROW_X, y + 6), ROW_W, LABEL_COLOR)
	# a faixa de foco da linha escolhida (inclusive "Começar as férias", linha 5)
	_canvas.draw_texture(TEX_FOCUS, FOCUS_AT + Vector2(0, row * ROW_STEP))
	_canvas.draw_string(FONT, Vector2(TURN_RECT.position.x, TURN_RECT.position.y + 11), "[R] Girar", HORIZONTAL_ALIGNMENT_CENTER, TURN_RECT.size.x, 12, Color("822F44"))
