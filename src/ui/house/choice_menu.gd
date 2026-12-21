class_name ChoiceMenu
extends CanvasLayer
## Escolha curta (2 a 4 opções) sobre a cena: setas/WASD movem, E/Espaço confirma, Esc cancela.
## `ask()` devolve o índice escolhido (-1 = cancelou). Não deixa o jogador travado: cancela sozinho
## quando o dia muda ou a árvore sai, e o relógio volta ao normal.

signal chosen(index: int)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_PANEL: Texture2D = preload("res://assets/ui/ui_painel_recompensa.png")
const HOLD := &"choice"
const MODAL := &"choice"
const MARGIN := 8
const LINE_HEIGHT := 16

var options: Array[String] = []
var cursor := 0

var _open := false
var _shown_at := 0
var _panel: NinePatchRect
var _label: Label

func _ready() -> void:
	layer = 7
	visible = false
	_panel = NinePatchRect.new()
	_panel.texture = TEX_PANEL
	for side in ["left", "top", "right", "bottom"]:
		_panel.set("patch_margin_" + side, MARGIN)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_panel)
	_label = Label.new()
	_label.position = Vector2(MARGIN + 6, MARGIN + 3)
	_label.add_theme_font_override("font", FONT)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color("FFF9EA"))
	_label.add_theme_constant_override("line_spacing", 2)
	_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.add_child(_label)
	EventBus.day_started.connect(func(_d): cancel())

func is_open() -> bool:
	return _open

## Mostra as opções e espera a escolha.
func ask(new_options: Array[String]) -> int:
	options = new_options
	cursor = 0
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_refresh()
	return await chosen

func choose(index: int) -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	chosen.emit(index)

func cancel() -> void:
	choose(-1)

func move(step: int) -> void:
	cursor = posmod(cursor + step, options.size())
	_refresh()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("move_up"):
		move(-1)
	elif event.is_action_pressed("move_down"):
		move(1)
	elif event.is_action_pressed("interact"):
		if Time.get_ticks_msec() - _shown_at >= 200:    # o E que abriu a escolha não vale aqui
			choose(cursor)
	elif event is InputEventKey and event.keycode == KEY_ESCAPE:
		cancel()

func _refresh() -> void:
	var lines: Array[String] = []
	var widest := 0
	for i in options.size():
		var text := "%s %s" % [">" if i == cursor else " ", options[i]]
		lines.append(text)
		widest = maxi(widest, int(FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x))
	_label.text = "\n".join(lines)
	var size := Vector2(widest + 2 * MARGIN + 14, options.size() * LINE_HEIGHT + 2 * MARGIN)
	_panel.size = size
	_panel.position = Vector2(480 - size.x - 12, 270 - size.y - 70).floor()

## Saiu da árvore com a escolha aberta: não deixa o relógio retido.
func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
