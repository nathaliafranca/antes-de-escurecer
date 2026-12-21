class_name ToeTreatmentView
extends CanvasLayer
## O dedão machucado sendo tratado pela vó (fx_dedao, 4 quadros: dor, antisséptico, curativo,
## recuperado) com o ícone do frasco ou do curativo ao lado. Só mostra e esconde: quem manda o
## quadro é o `InteriorTalk`, uma fala por quadro.

const FRAMES := 4
const SIZE := 32
const SCALE := 3
const ICONS := {1: "res://assets/items/item_antisseptico.png", 2: "res://assets/items/item_curativo_dedao.png"}

var frame := 0
var _canvas: Control

func _ready() -> void:
	layer = 8
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_view)
	add_child(_canvas)

func show_frame(index: int) -> void:
	frame = clampi(index, 0, FRAMES - 1)
	_canvas.queue_redraw()

func _draw_view() -> void:
	var box := Rect2(166, 22, 148, 112)
	_canvas.draw_rect(box, Color("20334B"))
	_canvas.draw_rect(box, Color("38212B"), false, 1.0)
	_canvas.draw_rect(box.grow(-2), Color("F6B94F"), false, 1.0)
	var toe: Texture2D = load("res://assets/fx/brincar/fx_dedao.png")
	_canvas.draw_texture_rect_region(toe, Rect2(box.position + Vector2(10, 8), Vector2(SIZE * SCALE, SIZE * SCALE)),
			Rect2(frame * SIZE, 0, SIZE, SIZE))
	if ICONS.has(frame):
		var icon: Texture2D = load(ICONS[frame])
		_canvas.draw_texture_rect(icon, Rect2(box.position + Vector2(112, 10), icon.get_size() * 2.0), false)
