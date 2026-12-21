class_name DayEndScreen
extends CanvasLayer
## O fim do dia (arte do PR #82, ui_noite em (57,20)): título ilustrado com o número do dia, o motivo
## de o dia ter acabado, a paciência da mãe (dez segmentos), o que há no bolso (paginado se não
## couber) e o chinelo, e o botão que depende da causa (soneca, jantar, escurecer ou paciência).
## Fica na camada 9, ACIMA do escurecimento da soneca (camada 8), para o resumo continuar legível.
## E continua para o dia seguinte; ←→ (ou o mouse) viram a página do bolso.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_CARD: Texture2D = preload("res://assets/ui/recados/ui_noite.png")
const TEX_TITLE: Texture2D = preload("res://assets/ui/recados/ui_fim_do_dia.png")
const TEX_DIGITS: Texture2D = preload("res://assets/ui/recados/ui_dias.png")
const TEX_SYMBOLS: Texture2D = preload("res://assets/ui/rotinas/ui_simbolos_brincar.png")
const CARD_AT := Vector2(57, 20)
const CENTER_X := 183.0                  # centro do cartão (coordenadas locais)
const TITLE_Y := 13.0
const TITLE_GAP := 12.0
const DIGIT := Vector2(18, 27)
const MAX_DIGITS := 3                    # com 4 ou mais algarismos o título usa a fonte
const MOTIVE_Y := 56.0
const ROW_Y: Array[float] = [89.0, 125.0, 163.0]
const LABEL_X := 58.0
const VALUE_RIGHT := 343.0
const BAR_AT := Vector2(187, 91)
const SEGMENTS := 10
const SEGMENT := Vector2(9, 8)
const SEGMENT_STEP := 11.0
const POCKET_WIDTH := 234.0
const BUTTON_Y := 198.0
const INK := Color("20334B")
const WINE := Color("822F44")
const CREAM := Color("FFF9EA")
const GOLD := Color("FFDA7B")
const SEG_ON := Color("5E8A4A")
const SEG_OFF := Color("D9D2C8")

## Tempo, em ms, em que a tela ignora a tecla (evita pular o resumo sem querer).
@export var input_delay_ms: int = 700

var reason: StringName = &""
var title_text := ""
var motive := ""
var action_text := ""
var patience_ratio := 0.0
var pocket_pages: Array[String] = []
var pocket_page := 0
var chinelo_text := ""
var day_number := 1

var _shown_at := 0
var _canvas: Control

## O texto de todo o cartão, em linhas (para os testes e leitores de tela).
var body_text: String:
	get:
		return "\n".join(PackedStringArray([motive, "Paciência da mãe: %d%%" % roundi(patience_ratio * 100.0),
				"No bolso: %s" % " ".join(pocket_pages), "Chinelo: %s" % chinelo_text]))


func _ready() -> void:
	layer = 9
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)
	EventBus.day_ended.connect(_show_summary)
	EventBus.day_started.connect(func(_day): visible = false)

func _show_summary(why: StringName) -> void:
	var summary := DaySummary.build(why, GameState.day, GameState.patience.ratio(),
			GameState.inventory.items(), GameState.chinelo.state)
	reason = why
	day_number = GameState.day
	title_text = summary.title
	motive = summary.motive
	action_text = summary.action
	patience_ratio = GameState.patience.ratio()
	chinelo_text = summary.chinelo
	pocket_pages = PocketScreens.wrap_text(summary.items, POCKET_WIDTH)
	if pocket_pages.is_empty():
		pocket_pages = ["nada"]
	pocket_page = 0
	_shown_at = Time.get_ticks_msec()
	visible = true
	_canvas.queue_redraw()

func turn_pocket(step: int) -> void:
	pocket_page = posmod(pocket_page + step, pocket_pages.size())
	_canvas.queue_redraw()

## Quantos segmentos da paciência ficam acesos (0 a 10).
func lit_segments() -> int:
	return clampi(roundi(patience_ratio * SEGMENTS), 0, SEGMENTS)

## Onde o botão (E + ação) fica na tela, para o mouse.
func button_rect() -> Rect2:
	return Rect2(CARD_AT + Vector2(CENTER_X - 108.0, BUTTON_Y - 5.0), Vector2(216, 25))

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_pressed() and not event.is_echo() and pocket_pages.size() > 1:
		if event.is_action_pressed("move_left"):
			turn_pocket(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("move_right"):
			turn_pocket(1)
			get_viewport().set_input_as_handled()
			return
	if not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_continue()

func _continue() -> void:
	if Time.get_ticks_msec() - _shown_at >= input_delay_ms:
		GameState.start_new_day()

func _on_gui_input(event: InputEvent) -> void:
	if not visible or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var p: Vector2 = event.position
	if button_rect().has_point(p):
		_continue()
	elif pocket_pages.size() > 1 and _pocket_arrows().has_point(p):
		turn_pocket(-1 if p.x < _pocket_arrows().position.x + _pocket_arrows().size.x / 2.0 else 1)

func _pocket_arrows() -> Rect2:
	return Rect2(CARD_AT + Vector2(LABEL_X + 52.0, ROW_Y[1] + 12.0), Vector2(26, 12))

# --- desenho ---

func _ink(t: String, at: Vector2, color: Color, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_string(FONT, CARD_AT + at + Vector2(0, 10), t, align, width, 12, color)

func _draw_screen() -> void:
	_canvas.draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.78))
	_canvas.draw_texture(TEX_CARD, CARD_AT)
	_draw_title()
	var motive_lines := CallCard.wrap_lines(motive, 300.0)
	var motive_top := MOTIVE_Y - (6.0 if motive_lines.size() > 1 else 0.0)
	for i in motive_lines.size():
		_ink(motive_lines[i], Vector2(0, motive_top + i * 13.0), CREAM, CENTER_X * 2.0, HORIZONTAL_ALIGNMENT_CENTER)
	# paciência da mãe: dez segmentos
	_ink("Paciência da mãe", Vector2(LABEL_X, ROW_Y[0]), INK)
	for i in SEGMENTS:
		_canvas.draw_rect(Rect2(CARD_AT + BAR_AT + Vector2(i * SEGMENT_STEP, 0), SEGMENT), SEG_ON if i < lit_segments() else SEG_OFF)
	_ink("%d%%" % roundi(patience_ratio * 100.0), Vector2(0, ROW_Y[0]), WINE, VALUE_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	# no bolso (paginado quando não cabe)
	_ink("No bolso", Vector2(LABEL_X, ROW_Y[1]), INK)
	_ink(pocket_pages[pocket_page], Vector2(0, ROW_Y[1]), WINE, VALUE_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	if pocket_pages.size() > 1:
		var arrows := _pocket_arrows()
		_canvas.draw_texture_rect_region(TEX_SYMBOLS, Rect2(arrows.position, Vector2(12, 12)), Rect2(12, 0, 12, 12))
		_canvas.draw_texture_rect_region(TEX_SYMBOLS, Rect2(arrows.position + Vector2(14, 0), Vector2(12, 12)), Rect2(24, 0, 12, 12))
		_ink("%d/%d" % [pocket_page + 1, pocket_pages.size()], Vector2(LABEL_X + 82.0, ROW_Y[1] + 13.0), INK)
	_ink("Chinelo", Vector2(LABEL_X, ROW_Y[2]), INK)
	_ink(chinelo_text, Vector2(0, ROW_Y[2]), WINE, VALUE_RIGHT, HORIZONTAL_ALIGNMENT_RIGHT)
	# o botão: tecla E e o texto da causa
	var label_w := FONT.get_string_size(action_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var start := CENTER_X - (label_w + 24.0) / 2.0
	var y := BUTTON_Y
	_canvas.draw_rect(Rect2(CARD_AT + Vector2(start, y), Vector2(16, 15)), GOLD)
	_canvas.draw_rect(Rect2(CARD_AT + Vector2(start, y), Vector2(16, 15)), Color("38212B"), false, 1.0)
	_ink("E", Vector2(start, y + 1), Color("38212B"), 16.0, HORIZONTAL_ALIGNMENT_CENTER)
	_ink(action_text, Vector2(start + 22.0, y + 1), CREAM)

func _draw_title() -> void:
	var digits := str(day_number)
	if digits.length() > MAX_DIGITS:
		_ink("Fim do dia %d" % day_number, Vector2(0, TITLE_Y + 8.0), GOLD, CENTER_X * 2.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var total := TEX_TITLE.get_width() + TITLE_GAP + DIGIT.x * digits.length()
	var x := CENTER_X - total / 2.0
	_canvas.draw_texture(TEX_TITLE, CARD_AT + Vector2(x, TITLE_Y))
	x += TEX_TITLE.get_width() + TITLE_GAP
	for ch in digits:
		var d := int(ch)
		_canvas.draw_texture_rect_region(TEX_DIGITS, Rect2(CARD_AT + Vector2(x, TITLE_Y), DIGIT), Rect2(d * DIGIT.x, 0, DIGIT.x, DIGIT.y))
		x += DIGIT.x
