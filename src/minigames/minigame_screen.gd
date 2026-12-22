class_name MinigameScreen
extends CanvasLayer
## As dez brincadeiras em cenas próprias (arte do #36): primeiro a lista ("Hora de brincar"), depois a
## brincadeira com o seu cenário. Entrada e saída seguras: a posição da criança não muda, o relógio do
## jogo segue (cada brincadeira gasta uns minutos e energia) e Esc sai de qualquer etapa. Terminou:
## vitória registra uma lembrança no caderno (uma vez). Brincar cansa e alguns jogos sujam o pé.
## Controles: setas/WASD e E. Textos provisórios.

signal closed

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const BACKDROPS := ["res://assets/ui/brincar/ui_fundo_gol.png", "res://assets/ui/brincar/ui_fundo_amarelinha.png",
		"res://assets/ui/brincar/ui_fundo_corrida.png", "res://assets/ui/brincar/ui_fundo_equilibrio.png", "res://assets/ui/recreio/ui_campinho.png",
		"res://assets/ui/recreio/ui_campinho.png", "res://assets/ui/recreio/ui_calcada.png", "res://assets/ui/recreio/ui_bolhas.png",
		"res://assets/ui/recreio/ui_sofa.png", "res://assets/ui/brincar/ui_fundo_bolhas.png"]
const SCOREBOARD := "res://assets/ui/brincar/ui_placar.png"
const RESULT_PANEL := "res://assets/ui/brincar/ui_resultado_ferias.png"
const RESULT_AT := Vector2(100, 104)
const TITLE_PLATE := "res://assets/ui/telas/ui_titulo_brincadeira.png"     # 342×46 em (69,4)
const CONTROLS_PLATE := "res://assets/ui/telas/ui_controles.png"           # 360×18 em (60,250)
const MESSAGE_WIDTH := 310.0
## A bola começa ao lado do pé da criança (e o arco parte do mesmo ponto).
const BALL_START := Vector2(258.0, 240.0)
const CHALK := "res://assets/ui/brincar/ui_casa_giz.png"
const PEBBLE := "res://assets/items/item_pedrinha_giz.png"
const SYMBOLS := "res://assets/ui/rotinas/ui_simbolos_brincar.png"
## Quadros do chute (4) durante o voo da bola.
const FLIGHT_FRAMES := 4.0
const TEX_CHINELO: Texture2D = preload("res://assets/items/item_chinelo_gol.png")
const TEX_BUBBLE: Texture2D = preload("res://assets/fx/recreio/fx_bolha_sabao.png")
const TEX_PLANE: Texture2D = preload("res://assets/fx/recreio/fx_aviao_papel.png")
const APPEARANCE: PlayerAppearance = preload("res://data/character/player_default.tres")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const HOLD := &"brincar"
const MODAL := &"brincar"
## Cada brincadeira gasta isto de energia e passa este tanto de minutos do jogo (PROPOSTAS).
const ENERGY_COST := 4.0               # um pequeno custo por brincadeira (proposta do Codex: 4)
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
var _dust_t := 0.0    # poeira dos pés da criança na corrida
var _prev_steps := 0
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
	chinelo.kicked.connect(func(): EventBus.sfx_requested.emit(&"sfx_gol"))
	hop.finished.connect(_on_hop_finished)
	race.finished.connect(_on_race_finished)
	balance.finished.connect(_on_balance_finished)
	bubbles.finished.connect(_on_bubbles_finished)
	bubbles.popped.connect(func(at: Vector2, golden: bool):
		_pops.append({"pos": at, "t": 0.0, "golden": golden})
		EventBus.sfx_requested.emit(&"sfx_bolha"))
	hop.hop_result.connect(_on_hop_result)
	EventBus.day_started.connect(func(_d): close())

## O próximo jogo da lista (só os que aparecem), dando a volta.
func _hub_step(step: int) -> int:
	var list := MinigameModel.playable()
	return list[posmod(list.find(hub_cursor) + step, list.size())]

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	var look_appearance := GameState.appearance()
	_kid = KidSprites.sheet(look_appearance, look_appearance.skin_ramp, look_appearance.hair_ramp, &"walk")
	mode = &"hub"
	hub_cursor = MinigameModel.playable()[0]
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
		_dust_t = maxf(0.0, _dust_t - delta)
		if race.steps != _prev_steps:
			_prev_steps = race.steps
			_dust_t = 0.25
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
				hub_cursor = _hub_step(-1)
			elif event.is_action_pressed("move_down"):
				hub_cursor = _hub_step(1)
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

## Texto escuro, sem contorno (para o papel claro do resultado).
func _ink(t: String, at: Vector2, color: Color, width: float, size: int = 12) -> void:
	_canvas.draw_string(FONT, at + Vector2(0, 10), t, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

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

## Um gesto da criança (faixa de 4 quadros de 24×32, pés em (x, y)), com giro opcional.
func _gesture(name: StringName, frame: int, x: float, y: float, scale: int = 2, rot: float = 0.0) -> void:
	var strip := MinigameArt.gesture(name)
	var src := Rect2(frame % 4 * 24, 0, 24, 32)
	if rot != 0.0:
		_canvas.draw_set_transform(Vector2(x, y), rot, Vector2.ONE)
		_canvas.draw_texture_rect_region(strip, Rect2(-12 * scale, -32 * scale, 24 * scale, 32 * scale), src)
		_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		_canvas.draw_texture_rect_region(strip, Rect2(x - 12 * scale, y - 32 * scale, 24 * scale, 32 * scale), src)

## Quadro de um gesto que roda sozinho (8 quadros por segundo).
func _tick_frame(fps: float = 8.0) -> int:
	return int(Time.get_ticks_msec() / 1000.0 * fps) % 4

## Ícone de 12×12 de ui_simbolos_brincar: 0 concluído, 1 esquerda, 2 direita.
func _symbol(index: int, at: Vector2) -> void:
	_canvas.draw_texture_rect_region(MinigameArt.tex(SYMBOLS), Rect2(at, Vector2(12, 12)), Rect2(index * 12, 0, 12, 12))

## as setas (ícones) mais o texto, centrados na linha de baixo.
func _hint_arrows(label: String) -> void:
	var w := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var x := (480.0 - (w + 32.0)) / 2.0
	_canvas.draw_texture(MinigameArt.tex(CONTROLS_PLATE), Vector2(60, 250))
	_symbol(1, Vector2(x, 251))
	_symbol(2, Vector2(x + 14.0, 251))
	_canvas.draw_string(FONT, Vector2(x + 32.0, 263), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("97DDD1"))

## A faixa de controles (60,250): o texto fica centralizado na linha de base y 263.
func _controls(label: String) -> void:
	_canvas.draw_texture(MinigameArt.tex(CONTROLS_PLATE), Vector2(60, 250))
	_canvas.draw_string(FONT, Vector2(60, 263), label, HORIZONTAL_ALIGNMENT_CENTER, 360.0, 12, Color("97DDD1"))

## Mensagem do jogo em até duas linhas de 310 px, centrada na altura `y`.
func _message(text: String, y: float) -> void:
	var lines := PocketScreens.wrap_text(text, MESSAGE_WIDTH)
	for i in mini(lines.size(), 2):
		_text(lines[i], Vector2(0, y + i * 13.0), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

## A barra do placar (464×22) com texto à esquerda, recorde à direita e as estrelas do recorde.
func _scoreboard(left: String, game: int) -> void:
	_canvas.draw_texture(MinigameArt.tex(SCOREBOARD), Vector2(8, 51))
	_text(left, Vector2(20, 54), Color("FFDA7B"))
	_text("Recorde %d" % GameState.records.best_score(game), Vector2(0, 54), Color("97DDD1"), 12, 408.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_stars(Vector2(437, 61), GameState.records.best_stars(game))

func _draw_screen() -> void:
	if mode == &"hub":
		_canvas.draw_texture(_backdrop(0), Vector2.ZERO)
		_panel(Rect2(60, 22, 360, 226))
		_text("Hora de brincar", Vector2(0, 31), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		var list := MinigameModel.playable()
		for row in list.size():
			var i: int = list[row]
			var y := 62.0 + row * 16.0
			var done := StringName(MinigameModel.MEMORY_IDS[i]) in GameState.notebook_events
			_text(("> " if i == hub_cursor else "  ") + MinigameModel.NAMES[i], Vector2(90, y),
					Color("FFDA7B") if i == hub_cursor else Color("FFF9EA"))
			if done:
				_symbol(0, Vector2(340, y))
		for gi in [0, 1, 2, 3, 9]:
			if gi in list and GameState.records.has(gi):
				_stars(Vector2(386, 68 + list.find(gi) * 16), GameState.records.best_stars(gi))
		_text(model.message if model.message.begins_with("Tô") else "[E] Brincar   [Esc] Voltar", Vector2(0, 232), Color("97DDD1"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
		return
	_canvas.draw_texture(_backdrop(current), Vector2.ZERO)
	# o título na placa nova (69,4): nome na linha de base y 26 e a dica de como jogar na y 42
	_canvas.draw_texture(MinigameArt.tex(TITLE_PLATE), Vector2(69, 4))
	_text(MinigameModel.NAMES[current], Vector2(69, 16), Color("FFDA7B"), 12, 342.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text(MinigameModel.HINTS[current], Vector2(69, 32), Color("FFF9EA"), 12, 342.0, HORIZONTAL_ALIGNMENT_CENTER)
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

## Estrela de pixels pequena (o hub e o placar); a grande do resultado é o sprite fx_estrela_pontos.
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

## Painel de resultado comum a todas as brincadeiras (ui_resultado_ferias em (100,134)): título na
## faixa, estrelas de verdade (apagada ou acesa com brilho), pontos e a linha do recorde.
func _result_panel(title: String, line: String, star_count: int, extra: String) -> void:
	_canvas.draw_texture(MinigameArt.tex(RESULT_PANEL), RESULT_AT)
	_text(title, Vector2(RESULT_AT.x, RESULT_AT.y + 12), Color("FFDA7B"), 12, 280.0, HORIZONTAL_ALIGNMENT_CENTER)
	var glow := 1 + int(Time.get_ticks_msec() / 125.0) % 4
	for i in 3:
		var frame := glow if i < star_count else 0
		_canvas.draw_texture_rect_region(MinigameArt.fx("fx_estrela_pontos"), Rect2(RESULT_AT.x + 106 + i * 24, RESULT_AT.y + 30, 20, 20),
				Rect2(frame * 20, 0, 20, 20))
	_ink(line, Vector2(RESULT_AT.x, RESULT_AT.y + 54), Color("38212B"), 280.0)
	_ink(extra, Vector2(RESULT_AT.x, RESULT_AT.y + 67), Color("822F44"), 280.0)
	_controls("E  Outra vez     Esc  Voltar")

# --- gol de chinelo ---

func _draw_chinelo() -> void:
	var c := chinelo
	var cx := 240.0
	_scoreboard("Pontos %d" % c.points, 0)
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
	# barra de mira: o verde é o gol entre os chinelos; as pontas douradas, a trave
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
	# os dois chinelos são as traves (x 180 e 284, y 141)
	var trave := MinigameArt.fx("fx_trave")
	for i in 2:
		_canvas.draw_texture_rect_region(trave, Rect2(180 + i * 104, 141, 16, 16), Rect2(i * 16, 0, 16, 16))
	# a criança (de costas): posição de chute, chute, dor ou festa
	var feet := Vector2(cx, 247.0)
	var in_air: bool = c.phase in [&"flight", &"hurt", &"over"] and c.outcome != &"dedao" and c.outcome != &""
	var kick_frame := 0
	if c.phase == &"flight":
		kick_frame = mini(int(c.flight_t * FLIGHT_FRAMES), 3)
	elif c.phase == &"hurt" or (c.hurt and mode == &"result"):
		pass
	if c.phase == &"hurt" or (c.hurt and mode == &"result"):
		var hop := absf(sin(Time.get_ticks_msec() / 90.0)) * 8.0 if c.phase == &"hurt" else 0.0
		_gesture(&"dor", _tick_frame(), cx, feet.y - hop)
		_draw_toe(c)
	elif mode == &"result" and c.stars >= 1:
		_gesture(&"festa", _tick_frame(), cx, feet.y)
	else:
		_gesture(&"chutar", kick_frame, cx, feet.y)
	# a bola (12×12, gira em 4 quadros), voa em arco até o alvo
	var ball := BALL_START
	var spin := _tick_frame(12.0)
	if in_air:
		var t: float = c.flight_t if c.phase == &"flight" else 1.0
		ball = ball.lerp(_ball_target(c), t) + Vector2(0, -sin(t * PI) * 46.0)
	elif c.phase == &"flight" and c.outcome == &"dedao":
		ball = BALL_START
	_canvas.draw_texture_rect_region(MinigameArt.fx("fx_bola_giro"), Rect2(ball.x - 6, ball.y - 6, 12, 12), Rect2(spin * 12, 0, 12, 12))
	if mode == &"result":
		var title := "Estourou o dedão!" if c.hurt else "Fim de jogo"
		var extra := "Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(0)
		if c.hurt:
			extra = "Passe mertiolate com a vó!"
		_result_panel(title, "%d pontos" % c.points, c.stars, extra)
		return
	_message(c.message, 172.0)
	_controls("E  travar     Esc  voltar")

## O dedão machucado (fx_dedao quadro 0, a dor) ao lado da criança, com o grito.
func _draw_toe(c: ChineloGame) -> void:
	_canvas.draw_texture_rect_region(MinigameArt.fx("fx_dedao"), Rect2(284, 190, 64, 64), Rect2(0, 0, 32, 32))
	if c.phase == &"hurt":
		_text("AI, O DEDÃO!", Vector2(0, 150), Color("C2544A"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)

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

# --- amarelinha ---

func _draw_hopscotch() -> void:
	var h := hop
	_scoreboard("Casa %d" % mini(h.next_number, HopscotchGame.CELLS), 1)
	# as tentativas (pedrinhas de giz) ficam dentro do placar
	for i in HopscotchGame.LIVES:
		var lx := 110.0 + i * 14.0
		_canvas.draw_rect(Rect2(lx, 56, 10, 10), Color("38212B"))
		_canvas.draw_rect(Rect2(lx + 1, 57, 8, 8), Color("FFF9EA") if i < h.lives else Color("5B6B7C"))
	_canvas.draw_rect(Rect2(91, 78, 298, 10), Color("20334B"))
	var frac := h.time_left() / HopscotchGame.TIME_LIMIT
	_canvas.draw_rect(Rect2(92, 79, 296 * frac, 8), Color("89A34D") if frac > 0.33 else Color("C2544A"))
	# as casas de giz embaralhadas (62×48): livre, foco, acerto e erro
	var chalk := MinigameArt.tex(CHALK)
	for i in HopscotchGame.CELLS:
		var x := 96.0 + (i % HopscotchGame.COLUMNS) * 70.0
		var y := 97.0 + (i / HopscotchGame.COLUMNS) * 56.0
		var done := h.is_done(i)
		var state := 0            # livre
		if i == h.cursor:
			state = 1
			if _flash > 0.0:
				state = 2 if _flash_ok else 3
		var tint := Color(0.55, 0.62, 0.7) if done else Color.WHITE
		_canvas.draw_texture_rect_region(chalk, Rect2(x, y, 62, 48), Rect2(state * 62, 0, 62, 48), tint)
		if not done:
			_text(str(h.layout[i]), Vector2(x, y + 12), Color("20334B"), 24, 62.0, HORIZONTAL_ALIGNMENT_CENTER)
		elif h.layout[i] == h.next_number - 1:
			_canvas.draw_texture(MinigameArt.tex(PEBBLE), Vector2(x + 25, y + 18))      # a pedrinha na última casa
	var hop_frame := mini(int((0.35 - _flash) / 0.35 * 4.0), 3) if _flash > 0.0 and _flash_ok else 0
	_gesture(&"pular", hop_frame, 240.0, 243.0, 1)
	if mode == &"result":
		var title := "Chegou no céu!" if hop.won else "Não deu dessa vez"
		var line := "%d pontos  (%.1f s)" % [hop.points, hop.elapsed] if hop.won else "Errou %d vezes" % hop.mistakes
		_result_panel(title, line, hop.stars, "Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(1))
		return
	_message(h.message, 203.0)
	_controls("Setas mover     E pular     Esc voltar")

# --- corrida ---

func _draw_race() -> void:
	var r := race
	_scoreboard("Você %d x %d Amigo" % [r.wins, r.losses], 2)
	var x0 := 62.0
	var x1 := 396.0
	var rival_name := "bia" if r.race_index % 2 == 0 else "dudu"
	var rival_x := x0 + (x1 - x0) * r.rival_progress()
	var player_x := x0 + (x1 - x0) * r.player_progress()
	var running: bool = r.phase == &"run"
	var step := int(Time.get_ticks_msec() / 110.0) % 4
	# poeira dos pés (5 quadros) enquanto corre
	var dust := MinigameArt.fx("fx_poeira_pe")
	if running and r.rival_progress() < 1.0:
		_canvas.draw_texture_rect_region(dust, Rect2(rival_x - 38, 168, 32, 16), Rect2(int(Time.get_ticks_msec() / 80.0) % 5 * 32, 0, 32, 16))
	if _dust_t > 0.0:
		_canvas.draw_texture_rect_region(dust, Rect2(player_x - 38, 222, 32, 16), Rect2(int((0.25 - _dust_t) / 0.05) % 5 * 32, 0, 32, 16))
	# o amigo: Bia e Dudu se revezam; anda para a direita (fileira 2) ou espera parado
	var friend := MinigameArt.tex("res://assets/sprites/npcs/turma/npc_%s_walk.png" % rival_name)
	var rf := step if running else 0
	_canvas.draw_texture_rect_region(friend, Rect2(rival_x - 12, 184 - 32, 24, 32), Rect2(rf * 24, 2 * 32, 24, 32))
	# a criança: tropeça (cai) ou corre
	if r.stun > 0.0:
		_gesture(&"cair", mini(int((RaceGame.STUMBLE_SECONDS - r.stun) / RaceGame.STUMBLE_SECONDS * 4.0), 3), player_x, 238.0, 1)
	else:
		var sheet := MinigameArt.walk_sheet()
		_canvas.draw_texture_rect_region(sheet, Rect2(player_x - 12, 238 - 32, 24, 32), Rect2((r.steps % 4 if running else 0) * 24, 2 * 32, 24, 32))
	_canvas.draw_rect(Rect2(91, 78, 298, 8), Color("20334B"))
	_canvas.draw_rect(Rect2(92, 79, 296 * r.player_progress(), 6), Color("89A34D"))
	if r.phase == &"ready":
		var n := r.countdown()
		_text(str(n) if n > 0 else "JÁ!", Vector2(0, 100), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	elif running and r.run_time < 0.6:
		_text("JÁ!", Vector2(0, 100), Color("89A34D"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	if mode == &"result":
		var line := "%d pontos   %d x %d" % [r.points, r.wins, r.losses]
		_result_panel("Ganhou a disputa!" if r.wins >= RaceGame.WINS_NEEDED else "O amigo levou", line, r.stars,
				"Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(2))
		return
	_text("%s: corrida %d de %d" % [rival_name.capitalize(), r.race_index + 1, RaceGame.RACES], Vector2(0, 92), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_message(r.message, 218.0)
	_hint_arrows("alternar os pés (ou E)     Esc voltar")

# --- equilíbrio ---

func _draw_balance() -> void:
	var b := balance
	_scoreboard("Em pé: %.1f s" % b.elapsed, 3)
	for i in BalanceGame.LIVES:
		var lx := 150.0 + i * 14.0
		_canvas.draw_rect(Rect2(lx, 56, 10, 10), Color("38212B"))
		_canvas.draw_rect(Rect2(lx + 1, 57, 8, 8), Color("FFF9EA") if i < b.lives else Color("5B6B7C"))
	# o vento: setas para o lado que ele empurra, mais fortes com o tempo
	var arrows := "> > >" if b.wind_dir > 0.0 else "< < <"
	var power := clampf(b.wind_strength() / 80.0, 0.2, 1.0)
	_text(arrows, Vector2(0, 100), Color("97DDD1").lerp(Color("C2544A"), power), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	# a barra de equilíbrio: o centro é seguro, as pontas são a queda
	_canvas.draw_rect(Rect2(150, 78, 180, 10), Color("C2544A"))
	_canvas.draw_rect(Rect2(150 + 180 * 0.2, 78, 180 * 0.6, 10), Color("F6B94F"))
	_canvas.draw_rect(Rect2(150 + 180 * 0.4, 78, 180 * 0.2, 10), Color("89A34D"))
	var bx := 240.0 + clampf(b.side / BalanceGame.LIMIT, -1.0, 1.0) * 90.0
	_canvas.draw_rect(Rect2(bx - 2, 75, 5, 16), Color("FFDA7B"))
	# a criança de braços abertos no meio-fio (centro em 240), inclinada para o lado em que tomba
	var fallen: bool = b.phase == &"fall"
	var rot := clampf(b.side / BalanceGame.LIMIT, -1.0, 1.0) * 0.35
	if fallen:
		_gesture(&"cair", mini(int(b._fall_t / BalanceGame.FALL_SECONDS * 4.0), 3), 240.0 + b.side, 226.0)
	else:
		_gesture(&"equilibrar", _tick_frame(), 240.0 + b.side, 210.0, 2, rot)
	if mode == &"result":
		var line := "%.1f s em pé  (%d pontos)" % [b.elapsed, b.points]
		_result_panel("Equilibrista!" if b.stars >= 1 else "Caiu cedo", line, b.stars,
				"Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(3))
		return
	_message(b.message, 226.0)
	_hint_arrows("empurrar     Esc voltar")

# --- bolhas de sabão ---

func _draw_bubbles() -> void:
	var g := bubbles
	_scoreboard("Pontos %d" % g.points, 9)
	_canvas.draw_rect(Rect2(91, 78, 298, 8), Color("20334B"))
	var frac := g.time_left() / BubbleGame.SECONDS
	_canvas.draw_rect(Rect2(92, 79, 296 * frac, 6), Color("89A34D") if frac > 0.25 else Color("C2544A"))
	if g.combo >= 2:
		_text("Combo %d  (x%d)" % [g.combo, g.multiplier()], Vector2(0, 90), Color("FFDA7B"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	var blue := MinigameArt.fx("fx_bolha_azul")
	var gold := MinigameArt.fx("fx_bolha_ouro")
	for b in g.bubbles:
		var pos: Vector2 = b["pos"]
		_canvas.draw_texture_rect_region(gold if b["golden"] else blue, Rect2(pos.x - 12, pos.y - 12, 24, 24), Rect2(0, 0, 24, 24))
	for p in _pops:
		var pos: Vector2 = p["pos"]
		var frame := 1 + mini(int(float(p["t"]) / 0.1), 2)
		_canvas.draw_texture_rect_region(gold if p["golden"] else blue, Rect2(pos.x - 12, pos.y - 12, 24, 24), Rect2(frame * 24, 0, 24, 24))
	# a mira (o aro mostra o alcance real do estouro)
	_canvas.draw_arc(g.cursor, BubbleGame.HIT_RADIUS, 0.0, TAU, 20, Color("38212B"), 3.0)
	_canvas.draw_arc(g.cursor, BubbleGame.HIT_RADIUS, 0.0, TAU, 20, Color("FFDA7B"), 1.0)
	_canvas.draw_rect(Rect2(g.cursor.x - 1, g.cursor.y - 1, 3, 3), Color("FFDA7B"))
	_gesture(&"soprar" if mode != &"result" or g.stars < 1 else &"festa", _tick_frame(), 236.0, 247.0)
	if mode == &"result":
		var line := "%d pontos  (%d estouradas, combo máx. %d)" % [g.points, g.pops, g.best_combo]
		_result_panel("Fim das bolhas!" if g.stars >= 1 else "Poucas bolhas", line, g.stars,
				"Novo recorde!" if new_record else "Recorde: %d" % GameState.records.best_score(9))
		return
	_text(g.message, Vector2(0, 54), Color("FFF9EA"), 12, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_controls("Setas mover a mira     E estourar     Esc voltar")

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
