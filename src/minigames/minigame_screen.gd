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
var chinelo := ChineloGame.new()
var hop := HopscotchGame.new()
var race := RaceGame.new()
var balance := BalanceGame.new()
var bubbles := BubbleGame.new()
var _pops: Array[Dictionary] = []     # estouros na tela: {pos, t, golden}
var _flash := 0.0     # piscada de erro/acerto da amarelinha
var _flash_ok := true
## Qual brincadeira está em jogo (0 = gol de chinelo, que tem regra própria).
var current := 0
var new_record := false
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
	chinelo.finished.connect(_on_chinelo_finished)
	hop.finished.connect(_on_hop_finished)
	race.finished.connect(_on_race_finished)
	balance.finished.connect(_on_balance_finished)
	bubbles.finished.connect(_on_bubbles_finished)
	bubbles.popped.connect(func(at: Vector2, golden: bool): _pops.append({"pos": at, "t": 0.0, "golden": golden}))
	hop.hop_result.connect(_on_hop_result)
	EventBus.day_started.connect(func(_d): close())

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	var look_appearance := GameState.appearance()
	_kid = KidSprites.sheet(look_appearance, look_appearance.skin_ramp, look_appearance.hair_ramp, &"walk")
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
	chinelo.phase = &"idle"
	hop.running = false
	race.phase = &"idle"
	balance.phase = &"idle"
	bubbles.running = false
	EventBus.modal_closed.emit(MODAL)
	closed.emit()

## Começa a brincadeira `index` (precisa de energia).
func play(index: int) -> void:
	if GameState.energy.value < MIN_ENERGY:
		model.message = "Tô cansado demais pra brincar. Bora comer algo ou beber uma água?"
		_canvas.queue_redraw()
		return
	GameState.energy.spend(ENERGY_COST)
	current = index
	new_record = false
	if index == 0:
		chinelo.start()
	elif index == 1:
		hop.start()
	elif index == 2:
		race.start()
	elif index == 3:
		balance.start()
	elif index == 9:
		bubbles.start()
		_pops.clear()
	else:
		model.start(index)
	mode = &"play"
	_canvas.queue_redraw()

func _on_finished(ok: bool) -> void:
	_finish(model.game, ok)

func _on_chinelo_finished(ok: bool) -> void:
	new_record = GameState.records.submit(0, chinelo.points, chinelo.stars)
	GameState.save_progress()
	if chinelo.hurt:
		GameState.condition.hurt_toe()
	_finish(0, ok)

func _on_race_finished(ok: bool) -> void:
	new_record = GameState.records.submit(2, race.points, race.stars)
	GameState.save_progress()
	_finish(2, ok)

func _on_balance_finished(ok: bool) -> void:
	new_record = GameState.records.submit(3, balance.points, balance.stars)
	GameState.save_progress()
	_finish(3, ok)

func _on_bubbles_finished(ok: bool) -> void:
	new_record = GameState.records.submit(9, bubbles.points, bubbles.stars)
	GameState.save_progress()
	_finish(9, ok)

func _on_hop_result(ok: bool) -> void:
	_flash = 0.35
	_flash_ok = ok

func _on_hop_finished(ok: bool) -> void:
	if ok:
		new_record = GameState.records.submit(1, hop.points, hop.stars)
		GameState.save_progress()
	_finish(1, ok)

func _finish(game: int, ok: bool) -> void:
	last_ok = ok
	mode = &"result"
	GameClock.tick(float(MINUTES_PER_GAME) / maxf(GameClock.model.rate, 0.001))     # o tempo do jogo passa
	if MinigameModel.DIRTY.has(game):
		GameState.condition.walk_outdoors(1000.0, BALANCE.dirty_feet_after_seconds)   # sujou o pé
	if ok:
		GameState.note_event(MinigameModel.MEMORY_IDS[game])
	_canvas.queue_redraw()

func _process(delta: float) -> void:
	if _open and mode == &"play":
		_flash = maxf(0.0, _flash - delta)
		if current == 0:
			chinelo.tick(delta)
		elif current == 1:
			hop.tick(delta)
		elif current == 2:
			race.tick(delta)
		elif current == 3:
			balance.tick(delta)
		elif current == 9:
			bubbles.move(Input.get_vector("move_left", "move_right", "move_up", "move_down"), delta)
			bubbles.tick(delta)
			for p in _pops:
				p["t"] = float(p["t"]) + delta
			_pops = _pops.filter(func(p): return float(p["t"]) < 0.3)
		else:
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
				chinelo.phase = &"idle"
				hop.running = false
				race.phase = &"idle"
				balance.phase = &"idle"
				bubbles.running = false
				mode = &"hub"
			elif current == 9:
				if confirm:
					bubbles.pop()
			elif current == 3:
				if left or right:
					balance.push(0 if left else 1)
			elif current == 2:
				if left or right or confirm:
					race.press(0 if left else (1 if right else -1))
			elif current == 1:
				if left or right or event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
					hop.move(-1 if left else (1 if right else (-HopscotchGame.COLUMNS if event.is_action_pressed("move_up") else HopscotchGame.COLUMNS)))
				elif confirm:
					hop.confirm()
			elif current == 0:
				if left or right or confirm:
					chinelo.press()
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
				play(current)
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

func _draw_kid(x: float, y: float, row: int = 3, scale: int = 2, tint: Color = Color.WHITE, rot: float = 0.0) -> void:
	var frame := int(Time.get_ticks_msec() / 160) % 4
	if rot != 0.0:
		_canvas.draw_set_transform(Vector2(x, y), rot, Vector2.ONE)
		_canvas.draw_texture_rect_region(_kid, Rect2(-12 * scale, -32 * scale, 24 * scale, 32 * scale), Rect2(frame * 24, row * 32, 24, 32), tint)
		_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	_canvas.draw_texture_rect_region(_kid, Rect2(x - 12 * scale, y - 32 * scale, 24 * scale, 32 * scale), Rect2(frame * 24, row * 32, 24, 32), tint)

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
		for gi in [0, 1, 2, 3, 9]:
			if GameState.records.has(gi):
				_stars(Vector2(372, 68 + (gi if gi < 9 else 9) * 16), GameState.records.best_stars(gi))
		_text(model.message if model.message.begins_with("Tô") else "[E] Brincar   [Esc] Voltar", Vector2(0, 232), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	_canvas.draw_texture(_backdrop(current), Vector2.ZERO)
	_panel(Rect2(81, 8, 318, 42))
	_text(MinigameModel.NAMES[current], Vector2(0, 12), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	if current == 0:
		_draw_chinelo()
		return
	if current == 1:
		_draw_hopscotch()
		return
	if current == 2:
		_draw_race()
		return
	if current == 3:
		_draw_balance()
		return
	if current == 9:
		_draw_bubbles()
		return
	_draw_game()
	_text(model.message, Vector2(0, 236), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	if mode == &"result":
		_text("[E] Outra vez   [Esc] Outras brincadeiras", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_text("[Setas/E] jogar   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

## Estrela de pixels (a fonte não tem ★): cheia ou vazia.
func _star(c: Vector2, filled: bool) -> void:
	var col := Color("FFDA7B") if filled else Color("5B6B7C")
	_canvas.draw_rect(Rect2(c.x - 1, c.y - 5, 3, 11), Color("38212B"))
	_canvas.draw_rect(Rect2(c.x - 5, c.y - 1, 11, 3), Color("38212B"))
	_canvas.draw_rect(Rect2(c.x, c.y - 4, 1, 9), col)
	_canvas.draw_rect(Rect2(c.x - 4, c.y, 9, 1), col)
	_canvas.draw_rect(Rect2(c.x - 1, c.y - 1, 3, 3), col)

func _stars(c: Vector2, n: int, total: int = 3) -> void:
	for i in total:
		_star(c + Vector2(i * 14.0, 0), i < n)

func _draw_chinelo() -> void:
	var c := chinelo
	var cx := 240.0
	# placar: pontos, chutes e recorde
	_text("Pontos %d" % c.points, Vector2(24, 56), Color("FFDA7B"), 12)
	_text("Recorde %d" % GameState.records.best_score(0), Vector2(0, 56), Color("97DDD1"), 12, 400.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_stars(Vector2(418, 62), GameState.records.best_stars(0))
	for i in ChineloGame.SHOTS:
		var x := 208.0 + i * 16.0
		var o: StringName = c.outcomes[i] if i < c.outcomes.size() else &""
		var col := Color("FFF9EA")
		if o in [&"perfeito", &"gol"]:
			col = Color("89A34D")
		elif o == &"trave":
			col = Color("F6B94F")
		elif o != &"":
			col = Color("C2544A")
		elif i == c.shot and c.running():
			col = Color("FFDA7B")
		_canvas.draw_rect(Rect2(x, 78, 10, 10), Color("38212B"))
		_canvas.draw_rect(Rect2(x + 1, 79, 8, 8), col)
	# barra de mira
	_canvas.draw_rect(Rect2(91, 96, 298, 14), Color("20334B"))
	_canvas.draw_rect(Rect2(cx - ChineloGame.ZONE_POST, 99, ChineloGame.ZONE_POST * 2, 8), Color("F6B94F"))
	_canvas.draw_rect(Rect2(cx - ChineloGame.ZONE_GOAL, 99, ChineloGame.ZONE_GOAL * 2, 8), Color("89A34D"))
	_canvas.draw_rect(Rect2(cx - ChineloGame.ZONE_PERFECT, 99, ChineloGame.ZONE_PERFECT * 2, 8), Color("B8D86B"))
	var aim_x: float = c.marker if c.phase == &"aim" else c.aim_locked
	if c.phase != &"idle":
		_canvas.draw_rect(Rect2(cx + aim_x - 2, 94, 5, 18), Color("FFDA7B"))
	# barra de força: fraca | mole | boa | forte | dedão
	var px := 93.0
	var pw := 294.0
	var cuts: Array[float] = [0.0, ChineloGame.POWER_WEAK, ChineloGame.POWER_SOFT, ChineloGame.POWER_STRONG, ChineloGame.POWER_TOE, 1.0]
	var cols: Array[Color] = [Color("6C7A89"), Color("F6B94F"), Color("89A34D"), Color("F6B94F"), Color("C2544A")]
	_canvas.draw_rect(Rect2(px - 2, 116, pw + 4, 14), Color("20334B"))
	for i in cols.size():
		_canvas.draw_rect(Rect2(px + pw * cuts[i], 119, pw * (cuts[i + 1] - cuts[i]), 8), cols[i])
	if c.phase in [&"power", &"flight", &"hurt", &"over"]:
		_canvas.draw_rect(Rect2(px + pw * c.power - 2, 114, 5, 18), Color("FFDA7B"))
	# os chinelos são as traves do gol
	for x in [180, 284]:
		_canvas.draw_texture(TEX_CHINELO, Vector2(x, 141))
	# a bola (provisória, quadrada: a arte da bola é pedido ao Codex)
	var ball := Vector2(cx, 232.0)
	var kid_y := 247.0
	var in_air: bool = c.phase in [&"flight", &"hurt", &"over"] and c.outcome != &"dedao" and c.outcome != &""
	if in_air:
		var t: float = c.flight_t if c.phase == &"flight" else 1.0
		ball = ball.lerp(_ball_target(c), t) + Vector2(0, -sin(t * PI) * 46.0)
	var size := 8.0 - 3.0 * (c.flight_t if in_air and c.phase == &"flight" else 0.0)
	_canvas.draw_rect(Rect2(ball.x - size / 2 - 1, ball.y - size / 2 - 1, size + 2, size + 2), Color("38212B"))
	_canvas.draw_rect(Rect2(ball.x - size / 2, ball.y - size / 2, size, size), Color("FFF9EA"))
	# a criança pula de dor quando estoura o dedão
	if c.phase == &"hurt" or (c.hurt and mode == &"result"):
		kid_y -= absf(sin(Time.get_ticks_msec() / 90.0)) * 14.0
		if c.phase == &"hurt":
			_text("AI, O DEDÃO!", Vector2(0, 150), Color("C2544A"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_kid(cx, kid_y)
	if mode == &"result":
		_draw_chinelo_result()
		return
	_text(c.message, Vector2(0, 218), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[E] travar   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

## Para onde a bola vai, conforme o resultado do chute.
func _ball_target(c: ChineloGame) -> Vector2:
	var x := 240.0 + c.aim_locked * 0.7
	match c.outcome:
		&"fraco":
			return Vector2(240.0 + c.aim_locked * 0.2, 196.0)
		&"forte":
			return Vector2(x, 96.0)
		_:
			return Vector2(x, 156.0)

func _draw_chinelo_result() -> void:
	var c := chinelo
	_panel(Rect2(100, 134, 280, 88))
	_text("Estourou o dedão!" if c.hurt else "Fim de jogo", Vector2(0, 138), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("%d pontos" % c.points, Vector2(0, 162), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_stars(Vector2(226, 186), c.stars)
	var extra := "Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(0)
	if c.hurt:
		extra = "Passe mertiolate com a vó!"
	_text(extra, Vector2(0, 192), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[E] Outra vez   [Esc] Voltar", Vector2(0, 205), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_hopscotch() -> void:
	var h := hop
	_text("Casa %d" % mini(h.next_number, HopscotchGame.CELLS), Vector2(24, 56), Color("FFDA7B"), 12)
	_text("Recorde %d" % GameState.records.best_score(1), Vector2(0, 56), Color("97DDD1"), 12, 400.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_stars(Vector2(418, 62), GameState.records.best_stars(1))
	# tempo (barra) e tentativas (pedrinhas)
	_canvas.draw_rect(Rect2(91, 78, 298, 10), Color("20334B"))
	var frac := h.time_left() / HopscotchGame.TIME_LIMIT
	_canvas.draw_rect(Rect2(92, 79, 296 * frac, 8), Color("89A34D") if frac > 0.33 else Color("C2544A"))
	for i in HopscotchGame.LIVES:
		var lx := 24.0 + i * 14.0
		_canvas.draw_rect(Rect2(lx, 70, 10, 10), Color("38212B"))
		_canvas.draw_rect(Rect2(lx + 1, 71, 8, 8), Color("FFF9EA") if i < h.lives else Color("5B6B7C"))
	# as casas embaralhadas
	for i in HopscotchGame.CELLS:
		var x := 96.0 + (i % HopscotchGame.COLUMNS) * 70.0
		var y := 112.0 + (i / HopscotchGame.COLUMNS) * 56.0
		var done := h.is_done(i)
		var fill := Color("236D80") if done else Color("F6B94F")
		if i == h.cursor and _flash > 0.0:
			fill = Color("89A34D") if _flash_ok else Color("C2544A")
		_canvas.draw_rect(Rect2(x, y, 62, 48), fill)
		_canvas.draw_rect(Rect2(x, y, 62, 48), Color("FFDA7B") if i == h.cursor else Color("38212B"), false, 3.0 if i == h.cursor else 1.0)
		if not done:
			_text(str(h.layout[i]), Vector2(x, y + 12), Color("38212B"), 24, 62.0, HORIZONTAL_ALIGNMENT_CENTER)
	_draw_kid(240, 247 - (_flash * 20.0 if _flash_ok else 0.0))
	if mode == &"result":
		var title := "Chegou no céu!" if hop.won else "Não deu dessa vez"
		var line := "%d pontos  (%.1f s)" % [hop.points, hop.elapsed] if hop.won else "Errou %d vezes" % hop.mistakes
		_result_panel(title, line, hop.stars, "Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(1))
		return
	_text(h.message, Vector2(0, 218), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[Setas] mover   [E] pular   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

## Painel de resultado comum: título, linha de pontos, estrelas e a linha de recorde.
func _result_panel(title: String, line: String, star_count: int, extra: String) -> void:
	_panel(Rect2(100, 134, 280, 88))
	_text(title, Vector2(0, 138), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(line, Vector2(0, 162), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_stars(Vector2(226, 186), star_count)
	_text(extra, Vector2(0, 192), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[E] Outra vez   [Esc] Voltar", Vector2(0, 205), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_race() -> void:
	var r := race
	_text("Você %d x %d Amigo" % [r.wins, r.losses], Vector2(24, 56), Color("FFDA7B"), 12)
	_text("Recorde %d" % GameState.records.best_score(2), Vector2(0, 56), Color("97DDD1"), 12, 400.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_stars(Vector2(418, 62), GameState.records.best_stars(2))
	# a pista: o amigo em cima, a criança embaixo, o poste na chegada
	_canvas.draw_rect(Rect2(30, 128, 390, 2), Color("38212B"))
	_canvas.draw_rect(Rect2(30, 196, 390, 2), Color("38212B"))
	_canvas.draw_rect(Rect2(30, 244, 390, 2), Color("38212B"))
	_canvas.draw_rect(Rect2(414, 90, 6, 156), Color("38212B"))
	_canvas.draw_rect(Rect2(415, 91, 4, 154), Color("B4AAAB"))
	var x0 := 40.0
	var x1 := 396.0
	_draw_kid(x0 + (x1 - x0) * r.rival_progress(), 190, 2, 1, Color(1.0, 0.82, 0.82))
	var hop_y := 0.0 if r.stun <= 0.0 else -6.0
	_draw_kid(x0 + (x1 - x0) * r.player_progress(), 240 + hop_y, 2, 1)
	# a barra de passos e a contagem
	_canvas.draw_rect(Rect2(91, 78, 298, 8), Color("20334B"))
	_canvas.draw_rect(Rect2(92, 79, 296 * r.player_progress(), 6), Color("89A34D"))
	if r.phase == &"ready":
		var n := r.countdown()
		_text(str(n) if n > 0 else "JÁ!", Vector2(0, 100), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	elif r.phase == &"run" and r.run_time < 0.6:
		_text("JÁ!", Vector2(0, 100), Color("89A34D"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	if mode == &"result":
		var line := "%d pontos   %d x %d" % [r.points, r.wins, r.losses]
		_result_panel("Ganhou a disputa!" if r.wins >= RaceGame.WINS_NEEDED else "O amigo levou", line, r.stars,
				"Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(2))
		return
	_text(r.message, Vector2(0, 218), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[← →] alternar os pés (ou [E])   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_balance() -> void:
	var b := balance
	_text("Em pé: %.1f s" % b.elapsed, Vector2(24, 56), Color("FFDA7B"), 12)
	_text("Recorde %d" % GameState.records.best_score(3), Vector2(0, 56), Color("97DDD1"), 12, 400.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_stars(Vector2(418, 62), GameState.records.best_stars(3))
	for i in BalanceGame.LIVES:
		var lx := 24.0 + i * 14.0
		_canvas.draw_rect(Rect2(lx, 70, 10, 10), Color("38212B"))
		_canvas.draw_rect(Rect2(lx + 1, 71, 8, 8), Color("FFF9EA") if i < b.lives else Color("5B6B7C"))
	# o vento: setas para o lado que ele empurra, mais fortes com o tempo
	var arrows := "> > >" if b.wind_dir > 0.0 else "< < <"
	var power := clampf(b.wind_strength() / 80.0, 0.2, 1.0)
	_text(arrows, Vector2(0, 100), Color("97DDD1").lerp(Color("C2544A"), power), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	# a barra de equilíbrio: o centro é seguro, as pontas são a queda
	_canvas.draw_rect(Rect2(150, 76, 180, 10), Color("C2544A"))
	_canvas.draw_rect(Rect2(150 + 180 * 0.2, 76, 180 * 0.6, 10), Color("F6B94F"))
	_canvas.draw_rect(Rect2(150 + 180 * 0.4, 76, 180 * 0.2, 10), Color("89A34D"))
	var bx := 240.0 + clampf(b.side / BalanceGame.LIMIT, -1.0, 1.0) * 90.0
	_canvas.draw_rect(Rect2(bx - 2, 73, 5, 16), Color("FFDA7B"))
	# o meio-fio e a criança (inclina para o lado em que está tombando)
	_canvas.draw_rect(Rect2(200, 121, 80, 149), Color("B4AAAB"))
	var fallen: bool = b.phase == &"fall"
	var rot := clampf(b.side / BalanceGame.LIMIT, -1.0, 1.0) * 0.35
	var ky := 210.0
	if fallen:
		rot = 1.4 if b.side > 0.0 else -1.4
		ky = 226.0
	_draw_kid(240.0 + b.side, ky, 0, 2, Color.WHITE, rot)
	if mode == &"result":
		var line := "%.1f s em pé  (%d pontos)" % [b.elapsed, b.points]
		_result_panel("Equilibrista!" if b.stars >= 1 else "Caiu cedo", line, b.stars,
				"Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(3))
		return
	_text(b.message, Vector2(0, 232), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[← →] empurrar   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_bubbles() -> void:
	var g := bubbles
	_text("Pontos %d" % g.points, Vector2(24, 56), Color("FFDA7B"), 12)
	_text("Recorde %d" % GameState.records.best_score(9), Vector2(0, 56), Color("97DDD1"), 12, 400.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_stars(Vector2(418, 62), GameState.records.best_stars(9))
	# tempo
	_canvas.draw_rect(Rect2(91, 78, 298, 8), Color("20334B"))
	var frac := g.time_left() / BubbleGame.SECONDS
	_canvas.draw_rect(Rect2(92, 79, 296 * frac, 6), Color("89A34D") if frac > 0.25 else Color("C2544A"))
	if g.combo >= 2:
		_text("Combo %d  (x%d)" % [g.combo, g.multiplier()], Vector2(0, 92), Color("FFDA7B"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	for b in g.bubbles:
		var pos: Vector2 = b["pos"]
		var tint := Color(1.0, 0.85, 0.35) if b["golden"] else Color.WHITE
		_canvas.draw_texture_rect_region(TEX_BUBBLE, Rect2(pos.x - 15, pos.y - 15, 30, 30), Rect2(0, 0, 18, 18), tint)
	for p in _pops:
		var t: float = float(p["t"]) / 0.3
		_canvas.draw_arc(p["pos"], 8.0 + 14.0 * t, 0.0, TAU, 16, Color("FFDA7B") if p["golden"] else Color("FFF9EA"), 2.0)
	# a mira
	_canvas.draw_arc(g.cursor, BubbleGame.HIT_RADIUS, 0.0, TAU, 20, Color("38212B"), 3.0)
	_canvas.draw_arc(g.cursor, BubbleGame.HIT_RADIUS, 0.0, TAU, 20, Color("FFDA7B"), 1.0)
	_canvas.draw_rect(Rect2(g.cursor.x - 1, g.cursor.y - 1, 3, 3), Color("FFDA7B"))
	_draw_kid(240, 262, 3, 1)
	if mode == &"result":
		var line := "%d pontos  (%d estouradas, combo máx. %d)" % [g.points, g.pops, g.best_combo]
		_result_panel("Fim das bolhas!" if g.stars >= 1 else "Poucas bolhas", line, g.stars,
				"Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(9))
		return
	_text(g.message, Vector2(0, 232), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("[Setas] mover a mira   [E] estourar   [Esc] voltar", Vector2(0, 250), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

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
