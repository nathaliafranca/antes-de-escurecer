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

## A área do botão "Esc Pular" (a mesma do cartão ui_pular, em (394,5)).
const SKIP_RECT := Rect2(394, 5, 76, 23)
const BOX_AT := Vector2(40, 203)
const TEXT_AT := Vector2(68, 212)
const TEXT_WIDTH := 357.0
const CONTINUE_AT := Vector2(54, 235)
const DOTS_AT := Vector2(385, 240)
const TEX_BOX: Texture2D = preload("res://assets/ui/recados/ui_abertura.png")
const TEX_SKIP: Texture2D = preload("res://assets/ui/recados/ui_pular.png")

func _on_gui_input(event: InputEvent) -> void:
	if _open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if SKIP_RECT.has_point(event.position):
			skip()
		else:
			advance()

func _keycap(label: String, at: Vector2) -> float:
	var w := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0
	_canvas.draw_rect(Rect2(at, Vector2(w, 15)), Color("FFDA7B"))
	_canvas.draw_rect(Rect2(at, Vector2(w, 15)), Color("38212B"), false, 1.0)
	_canvas.draw_string(FONT, at + Vector2(4, 11), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("38212B"))
	return w

func _draw_screen() -> void:
	var card: Dictionary = CARDS[page]
	_canvas.draw_texture(BG_STREET if card["bg"] == "street" else BG_ROOM, Vector2.ZERO)
	# a caixa de narrativa nova (400×54): o texto em Varanda 12, até 357 px, sem escurecer a cena
	_canvas.draw_texture(TEX_BOX, BOX_AT)
	var text: String = card["text"]
	_canvas.draw_multiline_string(FONT, TEXT_AT + Vector2(0, 10), text.substr(0, _revealed()), HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, 12, 2, Color("FFF9EA"))
	var done := _revealed() >= text.length()
	if done:
		var w := _keycap("E", CONTINUE_AT)
		_canvas.draw_string(FONT, CONTINUE_AT + Vector2(w + 6, 11), "Continuar", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("FFF9EA"))
	# os quatro indicadores de 6 px: o da página fica dourado
	for i in CARDS.size():
		_canvas.draw_rect(Rect2(DOTS_AT + Vector2(i * 11, 0), Vector2(6, 6)), Color("FFDA7B") if i == page else Color("36ADAC"))
	# o botão "Esc Pular"
	_canvas.draw_texture(TEX_SKIP, SKIP_RECT.position)
	var kw := _keycap("Esc", SKIP_RECT.position + Vector2(6, 4))
	_canvas.draw_string(FONT, SKIP_RECT.position + Vector2(6 + kw + 5, 15), "Pular", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("FFF9EA"))
