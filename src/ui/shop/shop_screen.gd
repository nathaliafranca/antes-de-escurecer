class_name ShopScreen
extends CanvasLayer
## Balcão da Venda Sol (Compras da Vó). Duas telas: o BALCÃO (escolher produtos, ver preço e o
## quanto cabe nos R$ 5) e o CAIXA (recibo: decidir a bala, rever a sacola e pagar).
## Teclado: setas/WASD movem, E/Espaço confirma, Esc/Q volta/sai. A conta mora em ShoppingCart.
## Arte de assets/ui/compras (PR #22); fonte Varanda 12 px.

signal closed(paid: bool)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_BALCAO: Texture2D = preload("res://assets/ui/compras/ui_balcao.png")
const TEX_ETIQUETA: Texture2D = preload("res://assets/ui/compras/ui_etiqueta.png")
const TEX_LISTA: Texture2D = preload("res://assets/ui/compras/ui_lista_vo.png")
const TEX_PAPEL: Texture2D = preload("res://assets/ui/compras/ui_papel.png")
const TEX_VISTO: Texture2D = preload("res://assets/ui/compras/ui_visto.png")
const TEX_NOTA: Texture2D = preload("res://assets/ui/compras/ui_nota_cinco.png")
const HOLD := &"shop"
const MODAL := &"shop"
const CARD := Vector2(89, 76)
const GRID_ORIGIN := Vector2(8, 49)
const GRID_STEP := Vector2(93, 78)
const COLS := 3
## Células da grade: os 5 produtos + "Ir ao caixa".
const CELL_CHECKOUT := 5
const COLOR_TEXT := Color("FFF9EA")
const COLOR_DARK := Color("38212B")
const COLOR_GOLD := Color("FFDA7B")
const COLOR_WARN := Color("FA9470")
const COLOR_HINT := Color("97DDD1")
## Posição (no papel da lista) do visto de cada item da lista da vó.
const CHECK_POS := [Vector2(24, 45), Vector2(24, 68), Vector2(24, 91)]

## O pedido de hoje (quem abre o balcão passa o da missão); a sacola começa vazia.
var order: ShoppingOrder = ShoppingOrder.default_order()
var cart := ShoppingCart.new()
## "balcao" ou "caixa".
var stage: StringName = &"balcao"
var cursor := 0
var message := ""

var _open := false
var _shown_at := 0
var _root: Control
var _cells: Array[Control] = []
var _marks: Array[TextureRect] = []
var _counts: Array[Label] = []         # a quantidade de cada produto na sacola (aparece com 2 ou mais)
var _sheet: OrderSheet
var _focus: Panel
var _status: Label
var _message: Label
var _hint: Label
var _grid: Control
var _receipt: Control
var _receipt_body: Label
var _receipt_options: Label
var _caption: Label

func _ready() -> void:
	layer = 6
	visible = false
	_build()
	EventBus.day_started.connect(func(_d): if _open: close(false))

func is_open() -> bool:
	return _open

## Abre o balcão com a sacola vazia. `caption` é a fala do Seu Zé no alto da tela.
func open(caption: String = "\"Ô, freguesia! O que vai levar hoje?\"") -> void:
	order = GameState.shopping.order
	cart = ShoppingCart.new(order)
	stage = &"balcao"
	cursor = 0
	message = ""
	_caption.text = caption
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_refresh()

func close(paid: bool) -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit(paid)

# --- entrada ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("move_left"):
		move(Vector2i(-1, 0))
	elif event.is_action_pressed("move_right"):
		move(Vector2i(1, 0))
	elif event.is_action_pressed("move_up"):
		move(Vector2i(0, -1))
	elif event.is_action_pressed("move_down"):
		move(Vector2i(0, 1))
	elif event.is_action_pressed("interact"):
		if Time.get_ticks_msec() - _shown_at >= 200:   # o E que abriu a tela não vale aqui
			confirm()
	elif event is InputEventKey and (event.keycode == KEY_X or event.keycode == KEY_BACKSPACE):
		remove_one()
	elif event is InputEventKey and (event.keycode == KEY_ESCAPE or event.keycode == KEY_Q):
		back()

func move(dir: Vector2i) -> void:
	if stage == &"balcao":
		var col := cursor % COLS + dir.x
		var row := cursor / COLS + dir.y
		if col < 0 or col >= COLS or row < 0 or row > 1:
			return
		cursor = row * COLS + col
	else:
		cursor = clampi(cursor + dir.y, 0, 2)
	message = ""
	_refresh()

## X ou Backspace: tira uma unidade do produto sob o cursor (só no balcão).
func remove_one() -> void:
	if stage == &"balcao" and cursor < CELL_CHECKOUT:
		message = "" if cart.remove(ShoppingCart.PRODUCTS.keys()[cursor]) else "Esse não está na sacola."
		_refresh()

func confirm() -> void:
	if stage == &"balcao":
		if cursor == CELL_CHECKOUT:
			_go_to_checkout()
		else:
			message = cart.add(ShoppingCart.PRODUCTS.keys()[cursor])
	else:
		match cursor:
			0:
				message = cart.toggle_bala()
			1:
				_back_to_counter()
			2:
				close(true)
				return
	_refresh()

## Esc: no caixa volta para o balcão; no balcão sai sem comprar.
func back() -> void:
	if stage == &"caixa":
		_back_to_counter()
		_refresh()
	else:
		close(false)

## (testes) vai direto ao caixa.
func confirm_for_test_checkout() -> void:
	cursor = CELL_CHECKOUT
	confirm()

func _go_to_checkout() -> void:
	var error := cart.checkout_error()
	if error != "":
		message = error
		return
	stage = &"caixa"
	cursor = 2
	message = ""
	_caption.text = "\"Vai querer uma balinha também?\""

func _back_to_counter() -> void:
	stage = &"balcao"
	cursor = CELL_CHECKOUT
	message = ""
	_caption.text = "\"Deixa eu ver essa listinha.\""

# --- tela ---

func _refresh() -> void:
	_grid.visible = stage == &"balcao"
	_receipt.visible = stage == &"caixa"
	for i in 5:
		var id: StringName = ShoppingCart.PRODUCTS.keys()[i]
		_marks[i].visible = cart.has(id)
		_counts[i].text = "×%d" % cart.count(id)
		_counts[i].visible = cart.count(id) > 1
	_sheet.show_order(order, cart)
	_status.visible = stage == &"balcao"
	_status.text = "Na sacola %s   Da vó %s   Troco %s" % [Money.format(cart.total()),
			Money.format(cart.order.budget), Money.format(cart.change())]
	if stage == &"balcao":
		_focus.position = _cell_position(cursor) - Vector2(2, 2)
		_focus.size = CARD + Vector2(4, 4)
		_focus.visible = true
		_hint.text = "[Setas] Escolher   [E] Pôr 1   [X] Tirar 1   [Esc] Sair"
	else:
		_focus.visible = false
		_receipt_body.text = _receipt_text()
		_receipt_options.text = _options_text()
		_hint.text = "[Setas] Escolher   [E] Confirmar   [Esc] Voltar"
	_message.text = message
	_caption.visible = true

func _receipt_text() -> String:
	var lines: Array[String] = []
	for id in ShoppingCart.PRODUCTS:
		if cart.count(id) > 0:
			lines.append("%s%s  %s" % [ShoppingCart.product_name(id), " ×%d" % cart.count(id) if cart.count(id) > 1 else "",
					Money.format(ShoppingCart.price(id) * cart.count(id))])
	if cart.bala:
		lines.append("Bala  %s" % Money.format(ShoppingCart.BALA_PRICE))
	lines.append("Total  %s" % Money.format(cart.total()))
	lines.append("Troco  %s" % Money.format(cart.change()))
	return "\n".join(lines)

func _options_text() -> String:
	var options: Array[String] = ["Tirar bala" if cart.bala else "Bala + %s" % Money.format(ShoppingCart.BALA_PRICE),
			"Rever sacola", "Pagar com R$ 5"]
	var lines: Array[String] = []
	for i in options.size():
		lines.append("%s %s" % [">" if i == cursor else " ", options[i]])
	return "\n".join(lines)

func _cell_position(i: int) -> Vector2:
	return GRID_ORIGIN + Vector2(i % COLS, i / COLS) * GRID_STEP

# --- construção ---

func _build() -> void:
	_root = Control.new()
	_root.size = Vector2(480, 270)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var bg := TextureRect.new()
	bg.texture = TEX_BALCAO
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	_caption = _label(Vector2(8, 34), Vector2(280, 14), COLOR_GOLD)
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_grid)
	var ids := ShoppingCart.PRODUCTS.keys()
	for i in 6:
		var card := TextureRect.new()
		card.texture = TEX_ETIQUETA
		card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card.position = _cell_position(i)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_grid.add_child(card)
		_cells.append(card)
		if i < 5:
			var p: Dictionary = ShoppingCart.PRODUCTS[ids[i]]
			var icon := TextureRect.new()
			icon.texture = load(p["icon"])
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.size = Vector2(32, 32)
			icon.stretch_mode = TextureRect.STRETCH_SCALE
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.position = Vector2((CARD.x - 32) / 2.0, 6)
			card.add_child(icon)
			_card_label(card, p["name"], 40)
			_card_label(card, Money.format(int(p["price"])), 54)
			var mark := TextureRect.new()
			mark.texture = TEX_VISTO
			mark.position = Vector2(CARD.x - 16, 6)
			mark.visible = false
			card.add_child(mark)
			_marks.append(mark)
			var qty := Label.new()
			qty.position = Vector2(2, 6)
			qty.size = Vector2(30, 14)
			qty.mouse_filter = Control.MOUSE_FILTER_IGNORE
			qty.add_theme_font_override("font", FONT)
			qty.add_theme_font_size_override("font_size", 12)
			qty.add_theme_color_override("font_color", COLOR_DARK)
			qty.visible = false
			card.add_child(qty)
			_counts.append(qty)
		else:
			_card_label(card, "Ir ao caixa", 30)
	_focus = Panel.new()
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(2)
	style.border_color = COLOR_GOLD
	_focus.add_theme_stylebox_override("panel", style)
	_focus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.add_child(_focus)
	# a lista da vó (sempre à vista): a do dia 1 desenhada ou o pedido do dia escrito, com os vistos
	_sheet = OrderSheet.new()
	_sheet.position = Vector2(292, 36)
	_root.add_child(_sheet)
	var note := TextureRect.new()
	note.texture = TEX_NOTA
	note.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	note.position = Vector2(392, 220)
	_root.add_child(note)
	# recibo (caixa)
	_receipt = Control.new()
	_receipt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receipt.visible = false
	_root.add_child(_receipt)
	var paper := TextureRect.new()
	paper.texture = TEX_PAPEL
	paper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	paper.position = Vector2(48, 50)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_receipt.add_child(paper)
	_receipt_body = _label(Vector2(66, 68), Vector2(150, 90), COLOR_DARK, _receipt)
	_receipt_options = _label(Vector2(66, 164), Vector2(150, 50), COLOR_DARK, _receipt)
	_status = _label(Vector2(8, 206), Vector2(380, 14), COLOR_TEXT)
	_message = _label(Vector2(8, 226), Vector2(380, 14), COLOR_WARN)
	_hint = _label(Vector2(8, 252), Vector2(470, 14), COLOR_HINT)

func _label(pos: Vector2, size: Vector2, color: Color, parent: Control = null) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_constant_override("line_spacing", -2)
	label.add_theme_color_override("font_color", color)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	(parent if parent != null else _root).add_child(label)
	return label

func _card_label(card: Control, text: String, y: float) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0, y)
	label.size = Vector2(CARD.x, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", COLOR_DARK)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.add_child(label)

## Saiu da árvore no meio de uma cena: não deixa o relógio retido para sempre.
func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
