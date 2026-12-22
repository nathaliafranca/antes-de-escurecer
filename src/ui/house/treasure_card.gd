class_name TreasureCard
extends CanvasLayer
## O cartão "Meus tesouros" do baú: a mola (animada), a pipa e o pião ampliados sobre o quarto escurecido
## (layout do protótipo do Codex: painel em (37,25) 406×147, brinquedos 2× em x 79+128·i, y 63).
## E/Espaço/Esc fecham. Só para olhar: nada vai para a mochila. O relógio fica parado enquanto aberto.

signal closed

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEXTURES := [
	preload("res://assets/fx/pracinha/fx_mola.png"),
	preload("res://assets/fx/pracinha/fx_pipa.png"),
	preload("res://assets/fx/pracinha/fx_piao.png"),
]
const FRAMES := [4, 1, 1]
const NAMES := ["Mola", "Pipa", "Pião"]
const SPRING_FPS := 5.0
const HOLD := &"tesouros"
const MODAL := &"tesouros"

var _open := false
var _shown_at := 0
var _clock := 0.0
var _canvas: Control

func _ready() -> void:
	layer = 2
	visible = false
	_canvas = _Canvas.new()
	_canvas.card = self
	_canvas.size = Vector2(480, 270)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)

func is_open() -> bool:
	return _open

func open() -> void:
	_open = true
	_clock = 0.0
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit()

func spring_frame() -> int:
	return int(_clock * SPRING_FPS) % 4

func _process(delta: float) -> void:
	if _open:
		_clock += delta
		_canvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 200:
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.keycode == KEY_ESCAPE):
		close()

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)

class _Canvas extends Control:
	var card: TreasureCard

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.6))
		draw_rect(Rect2(37, 25, 406, 147), Color("2A1F3A"))
		draw_rect(Rect2(40, 28, 400, 141), Color("FFF2CE"))
		var ink := Color("20334B")
		draw_string(FONT, Vector2(0, 51), "Meus tesouros", HORIZONTAL_ALIGNMENT_CENTER, 480, 15, ink)
		for i in 3:
			var tex: Texture2D = TEXTURES[i]
			var frames: int = FRAMES[i]
			var frame := card.spring_frame() if i == 0 else 0
			var fw := tex.get_width() / frames
			draw_texture_rect_region(tex, Rect2(79 + 128 * i, 63, fw * 2, tex.get_height() * 2),
					Rect2(frame * fw, 0, fw, tex.get_height()))
			draw_string(FONT, Vector2(111 + 128 * i - 60, 148), NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, 120, 13, ink)
		draw_string(FONT, Vector2(0, 163), "[E] Guardar os brinquedos", HORIZONTAL_ALIGNMENT_CENTER, 480, 12, Color("7A5C3A"))
