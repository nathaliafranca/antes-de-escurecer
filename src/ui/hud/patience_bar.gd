class_name PatienceBar
extends Control
## A barra da paciência da mãe, no MESMO padrão da energia (moldura ui_energia 110×18, dez células de
## 5 px): rótulo "Mãe" à esquerda e células que vão de verde a amarelo e vermelho.

const FRAME: Texture2D = preload("res://assets/ui/missoes/ui_energia.png")
const DOT: Texture2D = preload("res://assets/ui/missoes/ui_energia_ponto.png")
const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const NAVY := Color("20334B")
const CREAM := Color("FFF2CE")
const WARN := Color("F6B94F")
const LOW := Color("D35640")

func _ready() -> void:
	size = FRAME.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameState.patience.changed.connect(func(_v, _d, _r): queue_redraw())

func _draw() -> void:
	draw_texture(FRAME, Vector2.ZERO)
	draw_rect(Rect2(3, 3, 53, 11), NAVY)                # apaga o rótulo e o raio da energia
	draw_string(FONT, Vector2(6, 12), "Mãe", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CREAM)
	var p := GameState.patience
	var exact := p.ratio() * 10.0
	var cells := ceili(exact - 0.0001) if p.value > 0.0 else 0
	var part := exact - floorf(exact)
	var color := Color.WHITE
	if p.value <= BALANCE.patience_low_threshold:
		color = LOW
	elif p.value <= BALANCE.patience_warn_threshold:
		color = WARN
	for i in cells:
		if i == cells - 1 and part > 0.0001:
			var w := maxi(1, roundi(DOT.get_width() * part))          # a última célula, parcial
			draw_texture_rect_region(DOT, Rect2(57 + 5 * i, 5, w, DOT.get_height()), Rect2(0, 0, w, DOT.get_height()), color)
		else:
			draw_texture(DOT, Vector2(57 + 5 * i, 5), color)
