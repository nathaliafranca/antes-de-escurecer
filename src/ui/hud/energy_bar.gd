class_name EnergyBar
extends Control
## A barra de energia (ui_energia 110×18 + um pontinho por célula, x 57 + 5i, y 5). É viva: o nível
## desce e sobe suavemente, a célula que acabou de ser recuperada pisca em verde-claro, a barra
## pisca quando a energia está baixa e a criança avisa (uma vez por dia) que está cansada.

const FRAME: Texture2D = preload("res://assets/ui/missoes/ui_energia.png")
const DOT: Texture2D = preload("res://assets/ui/missoes/ui_energia_ponto.png")
const SPEED := 60.0                 # pontos de energia por segundo na animação da barra
const FLASH_SECONDS := 0.7

var shown := 100.0                  # o que a barra mostra agora (persegue o valor real)
var flash := 0.0                    # tempo restante do brilho de recuperação
var _last := 100.0
var _warned_today := false
var _clock := 0.0

func _ready() -> void:
	size = FRAME.get_size()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	shown = GameState.energy.value
	_last = shown
	GameState.energy.changed.connect(_on_changed)
	EventBus.day_started.connect(func(_d): _warned_today = false; shown = GameState.energy.value; _last = shown)

func _on_changed() -> void:
	if GameState.energy.value > _last + 0.01:
		flash = FLASH_SECONDS
	_last = GameState.energy.value
	if GameState.energy.is_low() and not _warned_today and not GameState.energy.is_full():
		_warned_today = true
		EventBus.dialog_requested.emit(PackedStringArray(["Tô cansado... Bora comer um lanche ou beber uma água?"]))

func _process(delta: float) -> void:
	_clock += delta
	shown = move_toward(shown, GameState.energy.value, SPEED * delta)
	flash = maxf(0.0, flash - delta)
	queue_redraw()

func _draw() -> void:
	draw_texture(FRAME, Vector2.ZERO)
	var e := GameState.energy
	var exact := clampf(shown / e.max_value, 0.0, 1.0) * EnergyModel.CELLS
	var cells := ceili(exact - 0.0001) if shown > 0.0 else 0
	var part := exact - floorf(exact)                                  # quanto da última célula está cheia
	var blink_off := e.is_low() and int(_clock * 3.0) % 2 == 0        # pisca quando está baixa
	for i in cells:
		var tint := Color.WHITE
		if e.is_low():
			tint = Color("F6B94F") if i < cells - 1 or not blink_off else Color(1, 1, 1, 0.25)
		if flash > 0.0 and i >= cells - 2:
			tint = Color("CAD570") if int(_clock * 12.0) % 2 == 0 else Color.WHITE   # brilho ao recuperar
		if i == cells - 1 and part > 0.0001:
			_draw_partial(i, part, tint)
		else:
			draw_texture(DOT, Vector2(57 + 5 * i, 5), tint)

## A última célula só até a fração que está cheia (preenchimento parcial).
func _draw_partial(i: int, fraction: float, tint: Color) -> void:
	var w := maxi(1, roundi(DOT.get_width() * fraction))
	draw_texture_rect_region(DOT, Rect2(57 + 5 * i, 5, w, DOT.get_height()), Rect2(0, 0, w, DOT.get_height()), tint)
