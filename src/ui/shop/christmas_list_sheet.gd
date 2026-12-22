class_name ChristmasListSheet
extends Control
## A lista da mãe (arte fx_lista_mae, 222×235): produtos, quantas unidades já estão na sacola, riscos nos
## completos e o troco que sobra do orçamento. Desenha o estado de GameState.christmas_shop.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX: Texture2D = preload("res://assets/fx/natal/fx_lista_mae.png")
const NAVY := Color("20334B")
const WINE := Color("813444")
const STRIKE := Color("AC4143")

func _init() -> void:
	size = TEX.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _draw() -> void:
	var shop := GameState.christmas_shop
	draw_texture(TEX, Vector2.ZERO)
	draw_string(FONT, Vector2(30, 20), "Lista da mãe", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, NAVY)
	for i in ChristmasShopping.PRODUCTS.size():
		var y := 56 + i * 20
		draw_string(FONT, Vector2(25, y + 10), shop.product_name(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, NAVY)
		draw_string(FONT, Vector2(0, y + 10), "%d/%d" % [shop.bag[i], ChristmasShopping.qty(i)], HORIZONTAL_ALIGNMENT_RIGHT, 206, 12, NAVY)
		if shop.is_struck(i):
			draw_rect(Rect2(24, y + 6, 144, 1), STRIKE)
	var line := "Troco: %s" % Money.format(shop.change()) if shop.state != ChristmasShopping.DELIVERED else "Troco devolvido"
	draw_string(FONT, Vector2(25, 202), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WINE)
