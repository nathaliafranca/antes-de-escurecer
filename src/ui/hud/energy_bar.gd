class_name EnergyBar
extends Control
## A barra de energia (ui_energia 110×18 + um pontinho por célula acesa, x 57 + 5i, y 5).

const FRAME: Texture2D = preload("res://assets/ui/missoes/ui_energia.png")
const DOT: Texture2D = preload("res://assets/ui/missoes/ui_energia_ponto.png")

func _ready() -> void:
	size = FRAME.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.energy.changed.connect(queue_redraw)

func _draw() -> void:
	draw_texture(FRAME, Vector2.ZERO)
	for i in GameState.energy.cells():
		draw_texture(DOT, Vector2(57 + 5 * i, 5))
