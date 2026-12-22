class_name DrawingScreen
extends CanvasLayer
## A folha de desenho da escrivaninha: mouse (ou o dedo) risca, ou o teclado (setas movem o lápis, E/Espaço
## apoiam e levantam). 1–6 escolhem as cores, 7 é a borracha. Tab escolhe a ação e Enter confirma:
## guardar na coleção, dar para a mãe, dar para a vó ou voltar. Esc também volta; o rascunho fica guardado.
## A folha é a do GameState.drawings (208×118, ampliada 2×). O relógio fica parado enquanto aberta.

signal closed(target: StringName)      # "" quando só saiu; senão, para quem foi a folha

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const PAPER_AT := Vector2(32, 8)
const SCALE := 2
const HOLD := &"desenho"
const MODAL := &"desenho"
const ACTIONS: Array[StringName] = [&"colecao", &"mae", &"avo", &"voltar"]
const ACTION_TEXT := {&"colecao": "Guardar", &"mae": "Dar à mãe", &"avo": "Dar à vó", &"voltar": "Voltar"}
const COLOR_NAMES := ["Azul", "Vermelho", "Amarelo", "Verde", "Turquesa", "Vinho", "Borracha"]
const KEY_SPEED := 70.0

var tool := 0
var action := 0
var message := ""
var cursor := Vector2(104, 59)         # em pixels da folha
var pen_down := false

var _open := false
var _shown_at := 0
var _mouse_down := false
var _last: Vector2i = Vector2i(-1, -1)
var _texture: ImageTexture
var _canvas: Control

func _ready() -> void:
	layer = 6
	visible = false
	_canvas = _Canvas.new()
	_canvas.screen = self
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas)
	EventBus.day_started.connect(func(_d): close(&""))

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	_open = true
	_shown_at = Time.get_ticks_msec()
	message = ""
	pen_down = false
	_mouse_down = false
	_last = Vector2i(-1, -1)
	_refresh_texture()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_canvas.queue_redraw()

func close(target: StringName = &"") -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit(target)

func _refresh_texture() -> void:
	var img := GameState.drawings.draft
	if _texture == null:
		_texture = ImageTexture.create_from_image(img)
	else:
		_texture.set_image(img)

func select_tool(index: int) -> void:
	tool = clampi(index, 0, DrawingBook.ERASER)
	_canvas.queue_redraw()

## Riscar entre dois pontos da folha (também usado pelo mouse e pelo teclado).
func stroke(from: Vector2i, to: Vector2i) -> void:
	GameState.drawings.paint(from, to, tool)
	message = ""
	_refresh_texture()
	_canvas.queue_redraw()

func to_sheet(screen_pos: Vector2) -> Vector2i:
	var p := (screen_pos - PAPER_AT) / float(SCALE)
	return Vector2i(clampi(int(p.x), 0, DrawingBook.W - 1), clampi(int(p.y), 0, DrawingBook.H - 1))

func _in_paper(screen_pos: Vector2) -> bool:
	return Rect2(PAPER_AT, Vector2(DrawingBook.W, DrawingBook.H) * SCALE).has_point(screen_pos)

## Confirma a ação escolhida. Devolve o resultado do `keep` (ou {} para "voltar").
func do_action(which: StringName) -> Dictionary:
	if which == &"voltar":
		close(&"")
		return {}
	var result := GameState.drawings.keep(which)
	if result["ok"]:
		_refresh_texture()
		close(which)
	else:
		message = "Faça um desenho primeiro." if result["reason"] == "vazia" else "Esse desenho já foi entregue."
		_canvas.queue_redraw()
	return result

func _process(delta: float) -> void:
	if not _open:
		return
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		var before := Vector2i(cursor)
		cursor += dir * KEY_SPEED * delta
		cursor = cursor.clamp(Vector2.ZERO, Vector2(DrawingBook.W - 1, DrawingBook.H - 1))
		if pen_down:
			stroke(before, Vector2i(cursor))
		_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if event.pressed:
			var pos: Vector2 = event.position
			if _in_paper(pos):
				_mouse_down = true
				_last = to_sheet(pos)
				stroke(_last, _last)
			else:
				_click_toolbar(pos)
		else:
			_mouse_down = false
	elif event is InputEventMouseMotion and _mouse_down:
		get_viewport().set_input_as_handled()
		var cell := to_sheet(event.position)
		stroke(_last, cell)
		_last = cell

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 200:
		return
	if event is InputEventKey:
		var key: int = event.keycode
		if key == KEY_ESCAPE:
			close(&"")
		elif key >= KEY_1 and key <= KEY_7:
			select_tool(key - KEY_1)
		elif key == KEY_TAB:
			action = (action + 1) % ACTIONS.size()
			_canvas.queue_redraw()
		elif key == KEY_ENTER or key == KEY_KP_ENTER:
			do_action(ACTIONS[action])
		elif key == KEY_SPACE:
			_toggle_pen()
	if event.is_action_pressed("interact"):
		_toggle_pen()

func _toggle_pen() -> void:
	pen_down = not pen_down
	if pen_down:
		stroke(Vector2i(cursor), Vector2i(cursor))
	_canvas.queue_redraw()

func _swatch_rect(i: int) -> Rect2:
	return Rect2(32 + i * 17, 251, 14, 14)

func _action_rect(i: int) -> Rect2:
	return Rect2(160 + i * 75, 250, 71, 16)

func _click_toolbar(pos: Vector2) -> void:
	for i in 7:
		if _swatch_rect(i).has_point(pos):
			select_tool(i)
			return
	for i in ACTIONS.size():
		if _action_rect(i).has_point(pos):
			action = i
			do_action(ACTIONS[i])
			return

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)

class _Canvas extends Control:
	var screen: DrawingScreen

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.78))
		draw_rect(Rect2(28, 4, 424, 244), Color("F6B94F"))
		draw_rect(Rect2(32, 8, 416, 236), Color("FFF9EA"))
		if screen._texture != null:
			draw_texture_rect(screen._texture, Rect2(DrawingScreen.PAPER_AT, Vector2(DrawingBook.W, DrawingBook.H) * DrawingScreen.SCALE), false)
		var c := DrawingScreen.PAPER_AT + screen.cursor * DrawingScreen.SCALE
		var ink := Color("20334B")
		draw_rect(Rect2(c.x - 3, c.y - 1, 7, 2), ink if not screen.pen_down else Color("D35640"))
		draw_rect(Rect2(c.x - 1, c.y - 3, 2, 7), ink if not screen.pen_down else Color("D35640"))
		for i in 7:
			var r := screen._swatch_rect(i)
			var col: Color = DrawingBook.PALETTE[i] if i < 6 else Color("FFF9EA")
			draw_rect(r, col)
			if i == 6:
				draw_rect(Rect2(r.position + Vector2(3, 3), Vector2(8, 8)), Color("F2B8B8"))
			draw_rect(r, Color("FFDA7B") if i == screen.tool else Color("2A1F3A"), false, 2.0 if i == screen.tool else 1.0)
		for i in DrawingScreen.ACTIONS.size():
			var r := screen._action_rect(i)
			draw_rect(r, Color("F6B94F") if i == screen.action else Color("24516A"))
			draw_rect(r, Color("FFF9EA"), false, 1.0)
			draw_string(FONT, Vector2(r.position.x, r.position.y + 12), DrawingScreen.ACTION_TEXT[DrawingScreen.ACTIONS[i]],
					HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, Color("20334B") if i == screen.action else Color("FFF9EA"))
		var hint := screen.message if screen.message != "" else "1–7 cores   Tab/Enter ações   Esc volta"
		draw_string(FONT, Vector2(0, 240), hint, HORIZONTAL_ALIGNMENT_CENTER, 480, 12, Color("D35640") if screen.message != "" else Color("A08C70"))
