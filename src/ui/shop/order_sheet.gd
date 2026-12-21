class_name OrderSheet
extends Control
## A lista da vó desenhada no papel (184×180): a arte da lista do dia 1 (açúcar, café e margarina) ou,
## nos outros dias, o pedido do dia escrito em linhas "N × Produto". Com uma sacola (`cart`), cada
## linha ganha o visto quando as unidades pedidas já estão nela.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_LISTA: Texture2D = preload("res://assets/ui/compras/ui_lista_vo.png")
const TEX_PAPEL: Texture2D = preload("res://assets/ui/compras/ui_papel.png")
const TEX_VISTO: Texture2D = preload("res://assets/ui/compras/ui_visto.png")
const ROW_TOP := 45.0
const ROW_STEP := 23.0
const MAX_ROWS := 5
const INK := Color("38212B")

var order: ShoppingOrder = ShoppingOrder.default_order()
var cart: ShoppingCart = null

func _init() -> void:
	size = Vector2(184, 180)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func show_order(new_order: ShoppingOrder, new_cart: ShoppingCart = null) -> void:
	order = new_order
	cart = new_cart
	queue_redraw()

## O produto da linha `i` está completo na sacola?
func row_done(i: int) -> bool:
	if cart == null or i >= order.items.size():
		return false
	return cart.count(order.items[i]["id"]) >= int(order.items[i]["qty"])

func _draw() -> void:
	draw_texture(TEX_PAPEL, Vector2.ZERO)
	var lines := order.lines()
	if order.is_default():
		draw_texture(TEX_LISTA, Vector2.ZERO)       # a lista desenhada do dia 1
	else:
		draw_string(FONT, Vector2(24, 36), "Lista da vó", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK)
		for i in mini(lines.size(), MAX_ROWS):
			draw_string(FONT, Vector2(40, ROW_TOP + i * ROW_STEP + 11), lines[i], HORIZONTAL_ALIGNMENT_LEFT, 130.0, 12, INK)
	for i in mini(lines.size(), MAX_ROWS):
		if row_done(i):
			draw_texture(TEX_VISTO, Vector2(24, ROW_TOP + i * ROW_STEP))
