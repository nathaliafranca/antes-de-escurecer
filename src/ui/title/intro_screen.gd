class_name IntroScreen
extends CanvasLayer
## A introdução narrativa do primeiro dia de férias: o protagonista conta, em quatro cartões sobre
## a arte da abertura (PR #34), que passou de ano e escapou da recuperação. Enter/E/Espaço/clique
## avança; Esc (ou o botão Pular) pula tudo. Textos provisórios, aguardando aprovação da autora.

signal finished(skipped: bool)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const BG_STREET: Texture2D = preload("res://assets/ui/manha/ui_manha_bairro.png")
const BG_ROOM: Texture2D = preload("res://assets/ui/manha/ui_quarto_ferias.png")
const HOLD := &"intro"
const MODAL := &"intro"
## Cada cartão: fundo e texto do protagonista.
const CARDS := [
	{"bg": "street", "text": "Dezembro de 2005."},
	{"bg": "street", "text": "Passei de ano! Escapei da recuperação por um triz."},
	{"bg": "room", "text": "Hoje é o primeiro dia das minhas férias."},
	{"bg": "room", "text": "Só falta tomar café e sair pra brincar!"},
]

var page := 0
var skipped := false

var _open := false
var _shown_at := 0
var _canvas: Control
var _clock := 0.0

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
	page = 0
	skipped = false
	_clock = 0.0
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_canvas.queue_redraw()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	finished.emit(skipped)

## Avança o texto: se ainda está aparecendo, completa; senão, passa ao próximo cartão (e fecha no fim).
func advance() -> void:
	if _revealed() < String(CARDS[page]["text"]).length():
		_clock = 100.0
	elif page < CARDS.size() - 1:
		page += 1
		_clock = 0.0
	else:
		close()
	_canvas.queue_redraw()

func skip() -> void:
	skipped = true
	close()

func _revealed() -> int:
	var cps := GameSettings.dialog_chars_per_second
	return String(CARDS[page]["text"]).length() if cps <= 0.0 else int(_clock * cps)

func _process(delta: float) -> void:
	if _open:
		_clock += delta
		_canvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 150:
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		skip()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		advance()

func _on_gui_input(event: InputEvent) -> void:
	if _open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Rect2(400, 6, 74, 18).has_point(event.position):
			skip()
		else:
			advance()

func _draw_screen() -> void:
	var card: Dictionary = CARDS[page]
	_canvas.draw_texture(BG_STREET if card["bg"] == "street" else BG_ROOM, Vector2.ZERO)
	_canvas.draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.35))
	var panel := Rect2(16, 187, 448, 71)
	_canvas.draw_rect(Rect2(panel.position + Vector2(2, 3), panel.size), Color(0.1, 0.07, 0.16, 0.6))
	_canvas.draw_rect(panel, Color("20334B"))
	_canvas.draw_rect(panel, Color("38212B"), false, 1.0)
	_canvas.draw_rect(panel.grow(-2), Color("F6B94F"), false, 1.0)
	var text: String = card["text"]
	_canvas.draw_multiline_string(FONT, Vector2(32, 208), text.substr(0, _revealed()), HORIZONTAL_ALIGNMENT_LEFT, 416.0, 24, 2, Color("FFF9EA"))
	var done := _revealed() >= text.length()
	_canvas.draw_string(FONT, Vector2(32, 252), "[E] Continuar" if done else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("97DDD1"))
	_canvas.draw_string(FONT, Vector2(0, 18), "Pular [Esc]", HORIZONTAL_ALIGNMENT_RIGHT, 474.0, 12, Color("FFF9EA"))
	_canvas.draw_string(FONT, Vector2(32, 252), "%d / %d" % [page + 1, CARDS.size()], HORIZONTAL_ALIGNMENT_RIGHT, 416.0, 12, Color("97DDD1"))
