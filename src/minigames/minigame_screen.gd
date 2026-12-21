class_name MinigameScreen
extends CanvasLayer
## As dez brincadeiras em cenas próprias (arte do #36): primeiro a lista ("Hora de brincar"), depois a
## brincadeira com o seu cenário. Entrada e saída seguras: a posição da criança não muda, o relógio do
## jogo segue (cada brincadeira gasta uns minutos e energia) e Esc sai de qualquer etapa. Terminou:
## vitória registra uma lembrança no caderno (uma vez). Brincar cansa e alguns jogos sujam o pé.
## Controles: setas/WASD e E. Textos provisórios.

signal closed

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const BACKDROPS := ["res://assets/ui/recreio/ui_campinho.png", "res://assets/ui/recreio/ui_calcada.png",
		"res://assets/ui/recreio/ui_calcada.png", "res://assets/ui/recreio/ui_calcada.png", "res://assets/ui/recreio/ui_campinho.png",
		"res://assets/ui/recreio/ui_campinho.png", "res://assets/ui/recreio/ui_calcada.png", "res://assets/ui/recreio/ui_bolhas.png",
		"res://assets/ui/recreio/ui_sofa.png", "res://assets/ui/recreio/ui_bolhas.png"]
const TEX_CHINELO: Texture2D = preload("res://assets/items/item_chinelo_gol.png")
const TEX_BUBBLE: Texture2D = preload("res://assets/fx/recreio/fx_bolha_sabao.png")
const TEX_PLANE: Texture2D = preload("res://assets/fx/recreio/fx_aviao_papel.png")
const APPEARANCE: PlayerAppearance = preload("res://data/character/player_default.tres")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const HOLD := &"brincar"
const MODAL := &"brincar"
## Cada brincadeira gasta isto de energia e passa este tanto de minutos do jogo (PROPOSTAS).
const ENERGY_COST := 6.0
const MINUTES_PER_GAME := 15
const MIN_ENERGY := 10.0

var model := MinigameModel.new()
## "hub" (lista), "play" ou "result".
var mode: StringName = &"hub"
var hub_cursor := 0
var last_ok := false
var _open := false
var _shown_at := 0
var _canvas: Control
var _kid: Texture2D
var _backdrops: Dictionary = {}

func _ready() -> void:
	layer = 6
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	model.finished.connect(_on_finished)
	EventBus.day_started.connect(func(_d): close())

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	_kid = KidSprites.sheet(APPEARANCE, APPEARANCE.skin_ramp, APPEARANCE.hair_ramp, &"walk")
	mode = &"hub"
	hub_cursor = 0
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	EventBus.modal_opened.emit(MODAL)
	_canvas.queue_redraw()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	model.running = false
	EventBus.modal_closed.emit(MODAL)
	closed.emit()

## Começa a brincadeira `index` (precisa de energia).
func play(index: int) -> void:
	if GameState.energy.value < MIN_ENERGY:
		model.message = "Tô cansado demais pra brincar. Bora comer algo ou beber uma água?"
		_canvas.queue_redraw()
		return
	GameState.energy.spend(ENERGY_COST)
	model.start(index)
	mode = &"play"
	_canvas.queue_redraw()

func _on_finished(ok: bool) -> void:
	last_ok = ok
	mode = &"result"
	GameClock.tick(float(MINUTES_PER_GAME) / maxf(GameClock.model.rate, 0.001))     # o tempo do jogo passa
	if MinigameModel.DIRTY.has(model.game):
		GameState.condition.walk_outdoors(1000.0, BALANCE.dirty_feet_after_seconds)   # sujou o pé
	if ok:
		GameState.note_event(MinigameModel.MEMORY_IDS[model.game])
	_canvas.queue_redraw()

func _process(delta: float) -> void:
	if _open and mode == &"play":
		model.tick(delta)
		_canvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 150:
		return
	var left: bool = event.is_action_pressed("move_left")
	var right: bool = event.is_action_pressed("move_right")
	var confirm: bool = event.is_action_pressed("interact")
	var escape: bool = event is InputEventKey and event.keycode == KEY_ESCAPE
	match mode:
		&"hub":
			if escape:
				close()
			elif event.is_action_pressed("move_up"):
				hub_cursor = posmod(hub_cursor - 1, MinigameModel.NAMES.size())
			elif event.is_action_pressed("move_down"):
				hub_cursor = posmod(hub_cursor + 1, MinigameModel.NAMES.size())
			elif confirm:
				play(hub_cursor)
		&"play":
			if escape:
				model.running = false
				mode = &"hub"
			elif model.cell_count() > 0 and (left or right):
				model.select(-1 if left else 1)
			elif model.cell_count() > 0 and confirm:
				model.confirm()
			elif left:
				model.act(0)
			elif right:
				model.act(1)
			elif confirm:
				model.act(0)
		&"result":
			if escape:
				mode = &"hub"
			elif confirm:
				play(model.game)
	_canvas.queue_redraw()

# --- desenho ---

func _backdrop(i: int) -> Texture2D:
	if not _backdrops.has(i):
		_backdrops[i] = load(BACKDROPS[i])
	return _backdrops[i]

func _text(t: String, at: Vector2, color: Color = Color("FFF9EA"), size: int = 12, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx != 0 or dy != 0:
				_canvas.draw_string(FONT, at + Vector2(dx, dy + 10), t, align, width, size, Color("38212B"))
	_canvas.draw_string(FONT, at + Vector2(0, 10), t, align, width, size, color)

func _panel(r: Rect2) -> void:
	_canvas.draw_rect(r, Color("20334B"))
	_canvas.draw_rect(r, Color("38212B"), false, 1.0)
	_canvas.draw_rect(r.grow(-2), Color("F6B94F"), false, 1.0)

func _draw_kid(x: float, y: float, row: int = 3, scale: int = 2) -> void:
	var frame := int(Time.get_ticks_msec() / 160) % 4
	_canvas.draw_texture_rect_region(_kid, Rect2(x - 12 * scale, y - 32 * scale, 24 * scale, 32 * scale), Rect2(frame * 24, row * 32, 24, 32))

func _draw_screen() -> void:
	if mode == &"hub":
		_canvas.draw_texture(_backdrop(0), Vector2.ZERO)
		_panel(Rect2(60, 22, 360, 226))
		_text("Hora de brincar", Vector2(0, 31), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		for i in MinigameModel.NAMES.size():
			var y := 62.0 + i * 16.0
			var done := StringName(MinigameModel.MEMORY_IDS[i]) in GameState.notebook_events
			_text(("> " if i == hub_cursor else "  ") + MinigameModel.NAMES[i] + ("  ✓" if done else ""), Vector2(90, y),
					Color("FFDA7B") if i == hub_cursor else Color("FFF9EA"))
		_text(model.message if model.message.begins_with("Tô") else "[E] Brincar   [Esc] Voltar", Vector2(0, 232), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	_canvas.draw_texture(_backdrop(model.game), Vector2.ZERO)
	_panel(Rect2(81, 8, 318, 42))
	_text(MinigameModel.NAMES[model.game], Vector2(0, 12), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_game()
	_text(model.message, Vector2(0, 236), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	if mode == &"result":
		_text("[E] Outra vez   [Esc] Outras brincadeiras", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text("[Setas/E] jogar   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_game() -> void:
	var g := model.game
	if model.is_aim():
		var ok := 46.0 if g == 0 else 30.0
		_canvas.draw_rect(Rect2(91, 63, 298, 18), Color("20334B"))
		_canvas.draw_rect(Rect2(240 - ok, 67, ok * 2, 10), Color("89A34D"))
		_canvas.draw_rect(Rect2(240 + model.marker - 2, 64, 5, 16), Color("FFDA7B"))
		if g == 0:
			for x in [180, 284]:
				_canvas.draw_texture(TEX_CHINELO, Vector2(x, 141))
		if g == 5 and model.score < 2:
			_text("Dobra %d de 2 [E]" % (model.score + 1), Vector2(0, 126), Color("FFF9EA"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		_draw_kid(240, 247)
	elif g == 1 or g == 7:
		var n := model.cell_count()
		var cols := 4 if g == 1 else 6
		for i in n:
			var x := 90.0 + (i % cols) * (60.0 if g == 1 else 50.0)
			var y := 96.0 + (i / cols) * (56.0 if g == 1 else 50.0)
			var done := i in model.cells
			_canvas.draw_rect(Rect2(x, y, 48, 42), Color("236D80") if done else Color("F6B94F"))
			_canvas.draw_rect(Rect2(x, y, 48, 42), Color("FFDA7B") if i == model.cursor else Color("38212B"), false, 2.0 if i == model.cursor else 1.0)
			if g == 1:
				_text(str(i + 1), Vector2(x, y + 12), Color("38212B"), 24, 48.0, HORIZONTAL_ALIGNMENT_CENTER)
			elif not done:
				_canvas.draw_texture_rect_region(TEX_BUBBLE, Rect2(x + 7, y + 4, 36, 36), Rect2(0, 0, 18, 18))
	elif g == 9:
		for i in model.blown:
			if i in model.cells:
				continue
			var bx := 90.0 + i * 70.0
			var by := 136.0 + 58.0 * cos(model.elapsed * 1.6 + i)
			_canvas.draw_texture_rect_region(TEX_BUBBLE, Rect2(bx, by, 36, 36), Rect2(0, 0, 18, 18))
			if i == model.cursor:
				_canvas.draw_rect(Rect2(bx - 2, by - 2, 40, 40), Color("FFDA7B"), false, 1.0)
		_draw_kid(240, 247)
	elif g == 2:
		_canvas.draw_rect(Rect2(414, 67, 5, 176), Color("38212B"))
		_draw_kid(34 + model.score * 22, 172, 2, 1)
		_draw_kid(34 + model.elapsed * 38.0, 214, 2, 1)
		_text("%d s" % maxi(0, ceili(MinigameModel.RACE_SECONDS - model.elapsed)), Vector2(0, 90), Color("FFF9EA"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	elif g == 3:
		_canvas.draw_rect(Rect2(200, 121, 80, 149), Color("B4AAAB"))
		_draw_kid(240 + model.side, 200, 0, 2)
		_text("%d s" % maxi(0, ceili(MinigameModel.BALANCE_SECONDS - model.elapsed)), Vector2(0, 90), Color("FFF9EA"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	elif g == 8:
		_draw_kid(240, 203, 0 if model.score % 2 else 3, 3)
		_text("Pé direito" if model.score % 2 else "Pé esquerdo", Vector2(0, 224), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		_text("%d de 6" % model.score, Vector2(0, 100), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

func _exit_tree() -> void:
	pass
