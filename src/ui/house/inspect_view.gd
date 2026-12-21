class_name InspectView
extends CanvasLayer
## Inspeção de um objeto ampliado (pote do congelador, foto da estante). O cenário fica ao fundo,
## levemente escurecido; o objeto grande só existe aqui, nunca dentro da cozinha.
## E/Espaço/Esc fecham. Cancela sozinho no fim do dia, e o relógio sempre volta.

signal closed

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const POTE: Texture2D = preload("res://assets/ui/casa/ui_pote_feijao.png")
const FOTO: Texture2D = preload("res://assets/ui/vizinhanca/ui_foto_estante.png")
const POTE_FRAME := Vector2i(64, 56)
const POTE_FRAMES := 5
const POTE_FPS := 7.0
const POTE_SCALE := 3
const HOLD := &"inspect"
const MODAL := &"inspect"

var kind: StringName = &""
var _open := false
var _dialog_open := false
var _shown_at := 0
var _clock := 0.0
var _opening := false
var _dim: ColorRect
var _art: TextureRect
var _atlas: AtlasTexture
var _hint: Label

## Frame atual do pote (0 = fechado ... 4 = aberto com feijão).
var pote_frame := 0

func _ready() -> void:
	layer = 1
	visible = false
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.03, 0.1, 0.6)
	_dim.size = Vector2(480, 270)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_art = TextureRect.new()
	_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.stretch_mode = TextureRect.STRETCH_SCALE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_art)
	_hint = Label.new()
	_hint.position = Vector2(0, 244)
	_hint.size = Vector2(480, 14)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", FONT)
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", Color("97DDD1"))
	add_child(_hint)
	EventBus.day_started.connect(func(_d): close())
	EventBus.dialog_requested.connect(func(_l): _dialog_open = true)
	EventBus.dialog_finished.connect(func(): _dialog_open = false)

func is_open() -> bool:
	return _open

func is_opening() -> bool:
	return _opening

## Mostra o pote fechado, ampliado (a animação só começa em `play_open`).
func show_pote(open_already: bool = false) -> void:
	kind = &"pote"
	_atlas = AtlasTexture.new()
	_atlas.atlas = POTE
	pote_frame = POTE_FRAMES - 1 if open_already else 0
	_set_pote_frame(pote_frame)
	_art.texture = _atlas
	_art.size = Vector2(POTE_FRAME * POTE_SCALE)
	_art.position = ((Vector2(480, 270) - _art.size) / 2.0).floor() - Vector2(0, 8)
	_hint.text = "[E] Guardar"
	_begin()

## Mostra a foto ampliada.
func show_photo() -> void:
	kind = &"foto"
	_art.texture = FOTO
	_art.size = Vector2(FOTO.get_size() * 2)
	_art.position = ((Vector2(480, 270) - _art.size) / 2.0).floor() - Vector2(0, 8)
	_hint.text = "[E] Guardar a foto"
	_begin()

func _begin() -> void:
	_open = true
	_opening = false
	_clock = 0.0
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)

## Anima a tampa abrindo (5 quadros, 7/s) e espera terminar. Devolve false se fechou antes.
func play_open() -> bool:
	_opening = true
	_clock = 0.0
	while _opening and _open:
		await get_tree().process_frame
	return _open

func _process(delta: float) -> void:
	if not _open or not _opening or kind != &"pote":
		return
	_clock += delta * maxf(GameSettings.cutscene_time_scale, 0.001)
	var frame := mini(int(_clock * POTE_FPS), POTE_FRAMES - 1)
	_set_pote_frame(frame)
	if frame >= POTE_FRAMES - 1 and _clock * POTE_FPS >= POTE_FRAMES:
		_opening = false

func _set_pote_frame(frame: int) -> void:
	pote_frame = frame
	_atlas.region = Rect2(frame * POTE_FRAME.x, 0, POTE_FRAME.x, POTE_FRAME.y)

func close() -> void:
	if not _open:
		return
	_open = false
	_opening = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not _open or _dialog_open:
		return      # com uma fala aberta, o E é da caixa de diálogo
	get_viewport().set_input_as_handled()
	if _opening or not event.is_pressed() or event.is_echo():
		return
	if Time.get_ticks_msec() - _shown_at < 200:
		return
	if event.is_action_pressed("interact") or (event is InputEventKey and event.keycode == KEY_ESCAPE):
		close()

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
