class_name ChristmasShopScreen
extends CanvasLayer
## O balcão da Venda Sol para as compras da ceia da mãe (PR #90): a lista da mãe à esquerda e a "caixa do Seu Zé"
## à direita. Cima/baixo escolhem, E pega uma unidade (ou troca a gelatina, ou paga), Esc sai guardando o que já
## está na sacola. Com o orçamento da mãe (R$ 10,00), que não mistura com as moedas da criança.

signal closed(paid: bool)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_GOODS: Texture2D = preload("res://assets/fx/natal/fx_produtos_ceia.png")      # 12 quadros de 16×16
const HOLD := &"compras_natal"
const MODAL := &"compras_natal"
const GOLD := Color("FFDA7B")
const NAVY := Color("20334B")
const PAPER := Color("FFF2CE")
const MINT := Color("97DDD1")
const ROW_SWAP := 7
const ROW_PAY := 8
const ROWS := 9

var cursor := 0
var message := ""

var _open := false
var _shown_at := 0
var _canvas: Control
var _sheet: ChristmasListSheet

func _ready() -> void:
	layer = 6
	visible = false
	_canvas = _Canvas.new()
	_canvas.screen = self
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas)
	_sheet = ChristmasListSheet.new()
	_sheet.position = Vector2(10, 16)
	add_child(_sheet)
	GameState.christmas_shop.changed.connect(_redraw)
	EventBus.day_started.connect(func(_d): close(false))

func _redraw() -> void:
	if _canvas != null:
		_canvas.queue_redraw()
		_sheet.queue_redraw()

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	_open = true
	_shown_at = Time.get_ticks_msec()
	cursor = 0
	message = "Pegue as unidades que a mãe pediu."
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_redraw()

func close(paid: bool = false) -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit(paid)

func row_rect(i: int) -> Rect2:
	return Rect2(250, 38 + i * 20, 206, 18)

## Confirma a linha `i`: pega o produto, troca a gelatina ou paga. Devolve true se pagou.
func activate(i: int) -> bool:
	var shop := GameState.christmas_shop
	if i < ChristmasShopping.PRODUCTS.size():
		match shop.take(i):
			"ok":
				message = "Peguei: %s." % shop.product_name(i).to_lower()
				EventBus.sfx_requested.emit(&"sfx_figurinha")
			"cheio":
				message = "Já tem a quantidade que a mãe pediu."
			_:
				message = "Agora não."
	elif i == ROW_SWAP:
		if shop.swap_gelatin():
			message = "Separei a gelatina de %s. Pegue as duas." % ("uva" if shop.grape else "morango")
	else:
		if not shop.can_pay():
			var falta := shop.missing()
			message = "Ainda falta: %s." % ", ".join(falta.slice(0, 2)) + ("…" if falta.size() > 2 else "")
		elif GameState.christmas_shop.pay(GameState.inventory):
			EventBus.sfx_requested.emit(&"sfx_missao")
			close(true)
			return true
		else:
			message = "O bolso está cheio. Guarde algo e volte."
	_redraw()
	return false

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 200:
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		close(false)
	elif event.is_action_pressed("move_up"):
		cursor = posmod(cursor - 1, ROWS)
		_redraw()
	elif event.is_action_pressed("move_down"):
		cursor = posmod(cursor + 1, ROWS)
		_redraw()
	elif event.is_action_pressed("interact"):
		activate(cursor)

func _input(event: InputEvent) -> void:
	if _open and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		get_viewport().set_input_as_handled()
		for i in ROWS:
			if row_rect(i).has_point(event.position):
				cursor = i
				activate(i)
				return

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)

class _Canvas extends Control:
	var screen: ChristmasShopScreen

	func _draw() -> void:
		var shop := GameState.christmas_shop
		draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.85))
		draw_rect(Rect2(244, 18, 223, 235), Color("38212B"))
		draw_rect(Rect2(242, 16, 223, 235), ChristmasShopScreen.GOLD)
		draw_rect(Rect2(243, 17, 221, 233), ChristmasShopScreen.NAVY)
		draw_string(ChristmasShopScreen.FONT, Vector2(242, 27), "Caixa do Seu Zé", HORIZONTAL_ALIGNMENT_CENTER, 223, 12, ChristmasShopScreen.GOLD)
		for i in ChristmasShopScreen.ROWS:
			var r := screen.row_rect(i)
			var on := i == screen.cursor
			var struck := i < ChristmasShopping.PRODUCTS.size() and shop.is_struck(i)
			draw_rect(r, Color("355544") if struck else Color("24516A"))
			if on:
				draw_rect(r, ChristmasShopScreen.GOLD, false, 2.0)
			if i < ChristmasShopping.PRODUCTS.size():
				draw_texture_rect_region(ChristmasShopScreen.TEX_GOODS, Rect2(r.position + Vector2(3, 1), Vector2(16, 16)), Rect2(16 * shop.frame_for(i), 0, 16, 16))
				draw_string(ChristmasShopScreen.FONT, Vector2(r.position.x + 24, r.position.y + 12), shop.product_name(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ChristmasShopScreen.PAPER)
				draw_string(ChristmasShopScreen.FONT, Vector2(r.position.x + 118, r.position.y + 12), Money.format(int(ChristmasShopping.PRODUCTS[i]["price"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ChristmasShopScreen.MINT)
				var tag := "Na sacola" if struck else "+ Pegar"
				draw_string(ChristmasShopScreen.FONT, Vector2(r.position.x, r.position.y + 12), tag, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 4, 12, ChristmasShopScreen.GOLD)
			elif i == ChristmasShopScreen.ROW_SWAP:
				draw_string(ChristmasShopScreen.FONT, Vector2(r.position.x, r.position.y + 12), "Trocar por gelatina de %s" % ("morango" if shop.grape else "uva"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, ChristmasShopScreen.MINT)
			else:
				var ok := shop.can_pay()
				draw_string(ChristmasShopScreen.FONT, Vector2(r.position.x, r.position.y + 12), "Pagar %s e levar a sacola" % Money.format(shop.cost()), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 12, ChristmasShopScreen.GOLD if ok else Color("8C93A0"))
		draw_string(ChristmasShopScreen.FONT, Vector2(242, 228), screen.message, HORIZONTAL_ALIGNMENT_CENTER, 223, 12, ChristmasShopScreen.PAPER)
		draw_string(ChristmasShopScreen.FONT, Vector2(10, 262), "Dinheiro da mãe: %s   Total: %s" % [Money.format(ChristmasShopping.BUDGET), Money.format(shop.cost())], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ChristmasShopScreen.MINT)
