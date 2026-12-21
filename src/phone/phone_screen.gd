class_name PhoneScreen
extends CanvasLayer
## A interface do orelhão (480×270, fonte Varanda, filtro nearest). A rua continua ao fundo, atrás
## da concha transparente. Teclado: 0-9, * e #, Backspace apaga, Enter/E/Espaço chama e avança,
## Esc volta ou sai. Mouse: clica nas teclas, adesivos, bilhete, cartões e botões. A lógica é do
## PhoneBooth; aqui só se desenha e se lê a entrada. Sempre dá para sair; o relógio volta ao normal.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const ROOT := "res://assets/ui/orelhao/ui_%s.png"
const HOLD := &"phone"
const MODAL := &"phone"
const KEYS := "123456789*0#"
const COLOR_TEXT := Color("FFF9EA")
const COLOR_DARK := Color("20334B")
const COLOR_GOLD := Color("FFDA7B")
const COLOR_WARN := Color("D35640")
const COLOR_SOFT := Color("97DDD1")
const COLOR_DISPLAY := Color("263C3C")
## Posições do contrato do Codex (origem no canto de cima à esquerda).
const POS := {"concha": Vector2(0, 0), "aparelho": Vector2(147, 7), "fone": Vector2(119, 32),
		"adesivo_padaria": Vector2(40, 32), "adesivo_acougue": Vector2(36, 135), "adesivo_venda": Vector2(352, 35),
		"bilhete": Vector2(359, 116)}
const KEY_ORIGIN := Vector2(211, 88)
const KEY_STEP := Vector2(37, 25)
const KEY_SIZE := Vector2(34, 23)
const ERASE_AT := Vector2(211, 188)
const CALL_AT := Vector2(248, 188)
const CARD_AT := Vector2(361, 178)
const EXIT_AT := Vector2(44, 231)
const COLLECTION_AT := Vector2(352, 231)
const DISPLAY_X := 216.0
const DISPLAY_W := 98.0

var booth: PhoneBooth
var hover := -1

var _open := false
var _shown_at := 0
var _canvas: Control
var _targets: Array[Dictionary] = []     # {rect: Rect2, action: Callable, name}
var _textures: Dictionary = {}

func _ready() -> void:
	layer = 6
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)
	EventBus.day_started.connect(func(_d): close())

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	booth = PhoneBooth.new(GameState.phone)
	booth.closed.connect(close)
	booth.prank_finished.connect(_on_prank_finished)
	_open = true
	hover = -1
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	GameState.phone.changed.connect(_canvas.queue_redraw)
	_canvas.queue_redraw()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if GameState.phone.changed.is_connected(_canvas.queue_redraw):
		GameState.phone.changed.disconnect(_canvas.queue_redraw)
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)

func _on_prank_finished(_shop: int) -> void:
	if not GameState.phone.first_prank_done:
		GameState.phone.first_prank_done = true
		GameState.note_event(&"primeiro_trote")      # para o caderno (ainda não integrado)
		GameState.save_progress()

# --- entrada ---

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key := event as InputEventKey
	var ch := _digit_of(key)
	if ch != "":
		booth.type(ch)
	elif key.keycode == KEY_BACKSPACE:
		booth.erase()
	elif key.keycode == KEY_ESCAPE:
		booth.back()
	elif event.is_action_pressed("interact") or key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if Time.get_ticks_msec() - _shown_at >= 200:      # o E que abriu a tela não vale aqui
			booth.advance()
	_canvas.queue_redraw()

static func _digit_of(key: InputEventKey) -> String:
	if key.keycode >= KEY_0 and key.keycode <= KEY_9:
		return char(key.keycode)
	if key.keycode >= KEY_KP_0 and key.keycode <= KEY_KP_9:
		return char(key.keycode - KEY_KP_0 + KEY_0)
	if key.keycode == KEY_ASTERISK or key.keycode == KEY_KP_MULTIPLY:
		return "*"
	if key.keycode == KEY_NUMBERSIGN:
		return "#"
	return ""

func _on_gui_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseMotion:
		var i := _target_at(event.position)
		if i != hover:
			hover = i
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _target_at(event.position)
		if i >= 0:
			_targets[i]["action"].call()
			hover = -1
			_canvas.queue_redraw()

func _target_at(p: Vector2) -> int:
	for i in _targets.size():
		if (_targets[i]["rect"] as Rect2).has_point(p):
			return i
	return -1

## Aperta uma tecla do orelhão (para os testes e o mouse).
func press(ch: String) -> void:
	booth.type(ch)
	_canvas.queue_redraw()

# --- desenho ---

func _tex(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load(ROOT % name)
	return _textures[name]

func _art(name: String, at: Vector2, scale: float = 1.0) -> void:
	var t := _tex(name)
	_canvas.draw_texture_rect(t, Rect2(at, t.get_size() * scale), false)

func _text(t: String, at: Vector2, color: Color, size: int = 12, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_string(FONT, at + Vector2(0, size - 2 if size == 12 else size - 5), t, align, width, size, color)

func _center(t: String, cx: float, y: float, color: Color, size: int = 12) -> void:
	_text(t, Vector2(cx - 200.0, y), color, size, 400.0, HORIZONTAL_ALIGNMENT_CENTER)

func _target(rect: Rect2, label: String, action: Callable) -> void:
	_targets.append({"rect": rect, "name": label, "action": action})

func _panel(r: Rect2) -> void:
	_canvas.draw_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0.1, 0.07, 0.16, 0.6))
	_canvas.draw_rect(r, COLOR_DARK)
	_canvas.draw_rect(r, Color("38212B"), false, 1.0)
	_canvas.draw_rect(r.grow(-2), Color("F6B94F"), false, 1.0)

func _button(label: String, r: Rect2, action: Callable) -> void:
	_canvas.draw_rect(r, Color("24516A"))
	_canvas.draw_rect(r, Color("97DDD1"), false, 1.0)
	_center(label, r.position.x + r.size.x / 2.0, r.position.y + 4.0, COLOR_TEXT)
	_target(r, label, action)

func _draw_screen() -> void:
	if booth == null:
		return
	_targets.clear()
	var cards := GameState.phone
	var m := booth.mode
	_art("concha", POS["concha"])
	_art("aparelho", POS["aparelho"])
	_art("fone", POS["fone"])
	for shop in PhoneBooth.SHOPS.size():
		var art: String = "adesivo_" + PhoneBooth.SHOPS[shop]["art"]
		_art(art, POS[art])
	_art("bilhete", POS["bilhete"])
	# teclado
	for i in KEYS.length():
		var at := KEY_ORIGIN + Vector2(i % 3, i / 3) * KEY_STEP
		_art("tecla", at)
		_center(KEYS[i], at.x + 17.0, at.y - 1.0, COLOR_DARK, 24)
		var ch := KEYS[i]
		_target(Rect2(at, KEY_SIZE), ch, func(): booth.type(ch))
	_art("apagar", ERASE_AT)
	_art("chamar", CALL_AT)
	_center("Chamar", 283.0, 192.0, Color("236D80"))
	_target(Rect2(ERASE_AT, KEY_SIZE), "Apagar", func(): booth.erase())
	_target(Rect2(CALL_AT, Vector2(71, 23)), "Chamar", func(): booth.advance() if booth.mode == PhoneBooth.MODE_DIAL else booth.call_number())
	# visor
	var units := cards.active_units()
	_text("%02d un." % units, Vector2(219, 31), COLOR_DISPLAY)
	_text(booth.status(), Vector2(279, 31), COLOR_DISPLAY)
	if booth.error != "":
		_center(booth.error, 265.0, 46.0, COLOR_WARN)
	elif booth.number != "":
		var big := FONT.get_string_size(booth.number, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x <= DISPLAY_W
		_center(booth.number, 265.0, 40.0 if big else 46.0, COLOR_DISPLAY, 24 if big else 12)
	else:
		_center("Disque" if units > 0 else ("Sem cartão" if not cards.has_any() else "Use 9090 antes"), 265.0, 46.0, COLOR_DISPLAY)
	# cartão em uso e atalhos
	if cards.selected >= 0:
		_art("cartao_" + PhoneCards.ART[cards.selected], CARD_AT)
	_art("colecao", COLLECTION_AT)
	_center("Cartões", 400.0, 236.0, COLOR_TEXT)
	_art("sair", EXIT_AT)
	_center("Esc  Sair", 89.0, 236.0, COLOR_TEXT)
	if m == PhoneBooth.MODE_DIAL:
		for shop in PhoneBooth.SHOPS.size():
			var art: String = "adesivo_" + PhoneBooth.SHOPS[shop]["art"]
			var s := shop
			_target(Rect2(POS[art], Vector2(96, 68)), PhoneBooth.SHOPS[shop]["name"], func(): booth.open_sticker(s))
		_target(Rect2(POS["bilhete"], Vector2(84, 47)), "A cobrar", func(): booth.open_ticket())
		_target(Rect2(Vector2(352, 178), Vector2(96, 77)), "Cartões", func(): booth.open_cards())
		_target(Rect2(EXIT_AT, Vector2(89, 24)), "Sair", func(): booth.back())
	else:
		_targets.clear()
	match m:
		PhoneBooth.MODE_CARDS:
			_draw_cards()
		PhoneBooth.MODE_STICKER, PhoneBooth.MODE_TICKET:
			_draw_zoom()
		PhoneBooth.MODE_CALLING, PhoneBooth.MODE_TALK, PhoneBooth.MODE_END, PhoneBooth.MODE_REFUSED:
			_draw_call()
	if hover >= 0 and hover < _targets.size():
		_canvas.draw_rect((_targets[hover]["rect"] as Rect2).grow(1), COLOR_GOLD, false, 1.0)

func _draw_cards() -> void:
	_panel(Rect2(50, 14, 380, 242))
	_center("Meus cartões", 240.0, 18.0, COLOR_GOLD, 24)
	var cards := GameState.phone
	if not cards.has_any():
		_center("Você ainda não achou nenhum cartão.", 240.0, 120.0, COLOR_TEXT)
	else:
		_center("Escolha um cartão para usar no orelhão.", 240.0, 47.0, COLOR_TEXT)
	var slot := 0
	for i in PhoneCards.COUNT:
		if not cards.discovered[i]:
			continue                       # só aparecem as estampas já descobertas
		var x := 75.0 + (slot % 3) * 114.0
		var y := 64.0 + (slot / 3) * 79.0
		slot += 1
		if i == cards.selected:
			_canvas.draw_rect(Rect2(x - 2, y - 2, 106, 77), COLOR_GOLD, false, 1.0)
		_art("cartao_" + PhoneCards.ART[i], Vector2(x + 13, y))
		_center(PhoneCards.NAMES[i], x + 52.0, y + 47.0, COLOR_TEXT)
		_center("%d un." % cards.units[i], x + 52.0, y + 59.0, COLOR_SOFT if cards.units[i] > 0 else COLOR_WARN)
		var idx := i
		_target(Rect2(x, y, 104, 74), PhoneCards.NAMES[i], func(): booth.choose_card(idx))
	_button("Voltar", Rect2(201, 226, 78, 20), func(): booth.back())

func _draw_zoom() -> void:
	_panel(Rect2(110, 25, 260, 220))
	if booth.mode == PhoneBooth.MODE_STICKER:
		_art("adesivo_" + PhoneBooth.SHOPS[booth.sticker]["art"], Vector2(144, 39), 2.0)
		_center("Digite o número e aperte Chamar.", 240.0, 184.0, COLOR_TEXT)
	else:
		_art("bilhete", Vector2(156, 49), 2.0)
		_center("Disque 9090 antes do número.", 240.0, 151.0, COLOR_GOLD)
		_center("Quem atende pode recusar.", 240.0, 170.0, COLOR_TEXT)
	_button("Voltar ao teclado", Rect2(173, 210, 134, 20), func(): booth.back())

func _draw_call() -> void:
	_panel(Rect2(28, 163, 424, 97))
	_text(booth.speaker(), Vector2(44, 170), COLOR_GOLD)
	_text("A cobrar" if booth.charged else "Com cartão", Vector2(372, 170), COLOR_SOFT)
	_canvas.draw_rect(Rect2(44, 188, 391, 1), Color("24516A"))
	_text(booth.line(), Vector2(44, 195), COLOR_TEXT, 12, 390.0)
	_text(booth.footer(), Vector2(44, 229), COLOR_SOFT)
	var label := "Voltar" if booth.mode in [PhoneBooth.MODE_END, PhoneBooth.MODE_REFUSED] else "Continuar  >"
	_button(label, Rect2(325, 224, 110, 20), func(): booth.advance())

## Saiu da árvore com o orelhão aberto: não deixa o relógio retido.
func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
