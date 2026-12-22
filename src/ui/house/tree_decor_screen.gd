class_name TreeDecorScreen
extends CanvasLayer
## O minigame de decoração da árvore de Natal (PR #90 do Codex): encaixar os galhos, escolher entre nove enfeites,
## colocar, arrastar, remover e desfazer, pôr a fita e a estrela e acender o pisca-pisca. Mouse (clicar e arrastar)
## ou teclado (setas movem o cursor; E coloca, pega e solta; 1–9 escolhem o enfeite; R remove; Z desfaz; L luzes;
## T estrela; F fita; Enter conclui; Esc sai e guarda a árvore como está). A árvore é a de GameState.christmas.
## O relógio fica parado enquanto aberto. Layout do protótipo natal.html (árvore 3× em (27,0); painel em (243,14)).

signal closed(finished: bool)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_BG: Texture2D = preload("res://assets/fx/natal/fx_fundo_montagem.png")
const TEX_TREE: Texture2D = preload("res://assets/fx/natal/fx_arvore_montagem.png")        # 3 estágios de 64×88
const TEX_GARLAND: Texture2D = preload("res://assets/fx/natal/fx_festao.png")
const TEX_ORN: Texture2D = preload("res://assets/fx/natal/fx_enfeites.png")                # 9 de 12×12
const TEX_LIGHTS: Texture2D = preload("res://assets/fx/natal/fx_pisca_arvore.png")         # 9 quadros de 64×88
const TEX_STAR: Texture2D = preload("res://assets/fx/natal/fx_estrela_topo.png")
const TEX_BOX: Texture2D = preload("res://assets/fx/natal/fx_caixa_natal.png")
const TREE_AT := Vector2(27, 0)
const TREE_SCALE := 3
const PANEL := Rect2(243, 14, 222, 242)
const HOLD := &"arvore"
const MODAL := &"arvore"
const KEY_SPEED := 120.0
const LIGHT_FPS := 4.0
const BUTTONS := ["Desfazer", "Remover", "Luzes", "Estrela", "Fita", "Pronto"]
const GOLD := Color("FFDA7B")
const NAVY := Color("20334B")
const PAPER := Color("FFF2CE")
const MINT := Color("97DDD1")

var tool := 0                         # enfeite escolhido (0 a 8)
var remove_mode := false
var message := ""
var cursor := Vector2(123, 110)
var carrying := -1                    # enfeite que o teclado está levando (E solta)

var _open := false
var _shown_at := 0
var _clock := 0.0
var _drag := -1
var _canvas: Control

func _ready() -> void:
	layer = 6
	visible = false
	_canvas = _Canvas.new()
	_canvas.screen = self
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas)
	EventBus.day_started.connect(func(_d): close(false))

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	_open = true
	_shown_at = Time.get_ticks_msec()
	_clock = 0.0
	_drag = -1
	carrying = -1
	remove_mode = false
	message = "Encaixe os galhos para começar." if GameState.christmas.stage < ChristmasState.STAGE_MAX else "Escolha um enfeite e clique num galho."
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_canvas.queue_redraw()

## `finished` = a árvore foi concluída (o controlador dá a recompensa); senão só saiu e a árvore fica como está.
func close(finished: bool = false) -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit(finished)

func _tree() -> ChristmasState:
	return GameState.christmas

static func to_local_spot(screen_pos: Vector2) -> Vector2i:
	return Vector2i(roundi((screen_pos.x - TREE_AT.x) / TREE_SCALE), roundi((screen_pos.y - TREE_AT.y) / TREE_SCALE))

func _redraw() -> void:
	_canvas.queue_redraw()

# --- ações (usadas pelo mouse, pelo teclado e pelos testes) ---

func select_tool(kind: int) -> void:
	tool = clampi(kind, 0, ChristmasState.KINDS - 1)
	remove_mode = false
	message = "%s: clique num galho." % ChristmasState.NAMES[tool]
	_redraw()

func toggle_remove() -> void:
	remove_mode = not remove_mode
	message = "Clique no enfeite que quer guardar." if remove_mode else "Escolha um enfeite."
	_redraw()

func press_at(screen_pos: Vector2) -> void:
	var t := _tree()
	if t.stage < ChristmasState.STAGE_MAX:
		if t.advance_stage():
			EventBus.sfx_requested.emit(&"sfx_armario")
			message = "Encaixou! Agora a copa." if t.stage == 1 else "A árvore está de pé! Escolha os enfeites."
		_redraw()
		return
	var spot := to_local_spot(screen_pos)
	var idx := t.find_at(spot.x, spot.y)
	if idx != -1:
		if remove_mode:
			t.remove_at(idx)
			EventBus.sfx_requested.emit(&"sfx_figurinha")
			message = "Enfeite guardado na caixa."
		else:
			t.remember_move()
			_drag = idx
			message = "Arraste para outro galho."
		_redraw()
		return
	if remove_mode:
		message = "Não tem enfeite aí."
	elif not ChristmasState.valid_spot(spot.x, spot.y):
		message = "Escolha um ponto dentro dos galhos."
	elif t.ornaments.size() >= ChristmasState.MAX_ORNAMENTS:
		message = "Guarde algum enfeite antes de colocar outro."
	elif t.place(spot.x, spot.y, tool):
		EventBus.sfx_requested.emit(&"sfx_figurinha")
		message = "%s pendurada!" % ChristmasState.NAMES[tool]
	_redraw()

func drag_to(screen_pos: Vector2) -> void:
	if _drag < 0:
		return
	var spot := to_local_spot(screen_pos)
	_tree().move(_drag, spot.x, spot.y)
	_redraw()

func release() -> void:
	if _drag >= 0:
		_drag = -1
		message = "Pronto, ali ficou bom."
		_redraw()

func undo() -> void:
	message = "Desfeito." if _tree().undo() else "Nada para desfazer."
	_redraw()

func cycle_light() -> void:
	var t := _tree()
	if t.stage < ChristmasState.STAGE_MAX:
		message = "Primeiro monte a árvore."
	else:
		t.cycle_light()
		message = "Pisca-pisca: %s." % ChristmasState.LIGHT_NAMES[t.light]
	_redraw()

func toggle_topper() -> void:
	var t := _tree()
	if t.stage < ChristmasState.STAGE_MAX:
		message = "Primeiro monte a árvore."
	else:
		t.toggle_topper()
		message = "Estrela no topo!" if t.topper else "Estrela guardada."
	_redraw()

func toggle_garland() -> void:
	var t := _tree()
	if t.stage < ChristmasState.STAGE_MAX:
		message = "Primeiro monte a árvore."
	else:
		t.toggle_garland()
		message = "Fita dourada enrolada." if t.garland else "Fita guardada."
	_redraw()

## Falta alguma coisa para concluir? Devolve o texto (ou "" se está pronto).
func missing_text() -> String:
	var t := _tree()
	if t.stage < ChristmasState.STAGE_MAX:
		return "Falta montar a árvore."
	if t.ornaments.size() < ChristmasState.MIN_ORNAMENTS:
		return "Pendure pelo menos %d enfeites (faltam %d)." % [ChristmasState.MIN_ORNAMENTS, ChristmasState.MIN_ORNAMENTS - t.ornaments.size()]
	if not t.topper:
		return "Falta a estrela no topo."
	if t.light == 0:
		return "Falta ligar o pisca-pisca."
	return ""

func finish() -> void:
	var why := missing_text()
	if why != "":
		message = why
		_redraw()
		return
	close(true)

func press_button(index: int) -> void:
	match index:
		0: undo()
		1: toggle_remove()
		2: cycle_light()
		3: toggle_topper()
		4: toggle_garland()
		5: finish()

func button_rect(i: int) -> Rect2:
	return Rect2(258 + (i % 3) * 66, 181 + (i / 3) * 23, 60, 20)

func cell_rect(k: int) -> Rect2:
	return Rect2(258 + (k % 3) * 66, 40 + (k / 3) * 40, 60, 37)

# --- entrada ---

func _process(delta: float) -> void:
	if not _open:
		return
	_clock += delta
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if dir != Vector2.ZERO:
		cursor = (cursor + dir * KEY_SPEED * delta).clamp(Vector2(4, 4), Vector2(476, 266))
		if carrying >= 0:
			drag_to(cursor)
	_canvas.queue_redraw()

func _input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if event.pressed:
			_click(event.position)
		else:
			release()
	elif event is InputEventMouseMotion and _drag >= 0 and carrying < 0:
		get_viewport().set_input_as_handled()
		drag_to(event.position)

func _click(pos: Vector2) -> void:
	for k in ChristmasState.KINDS:
		if cell_rect(k).has_point(pos):
			select_tool(k)
			return
	for i in BUTTONS.size():
		if button_rect(i).has_point(pos):
			press_button(i)
			return
	if pos.x < PANEL.position.x:
		press_at(pos)

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 200:
		return
	if event.is_action_pressed("interact"):
		if carrying >= 0:
			carrying = -1
			release()
		else:
			press_at(cursor)
			if _drag >= 0:
				carrying = _drag
		return
	if event is InputEventKey:
		var key: int = event.keycode
		if key == KEY_ESCAPE:
			close(false)
		elif key >= KEY_1 and key <= KEY_9:
			select_tool(key - KEY_1)
		elif key == KEY_R:
			toggle_remove()
		elif key == KEY_Z:
			undo()
		elif key == KEY_L:
			cycle_light()
		elif key == KEY_T:
			toggle_topper()
		elif key == KEY_F:
			toggle_garland()
		elif key == KEY_ENTER or key == KEY_KP_ENTER:
			finish()

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)

## Quadro do pisca-pisca (0 apagado, 1–4 colorido, 5–8 dourado) no instante `time`.
static func light_frame(mode: int, time: float) -> int:
	if mode == 0:
		return 0
	return 1 + int(time * LIGHT_FPS) % 4 + (4 if mode == 2 else 0)

class _Canvas extends Control:
	var screen: TreeDecorScreen

	func _card(r: Rect2) -> void:
		draw_rect(Rect2(r.position + Vector2(2, 2), r.size), Color("38212B"))
		draw_rect(r, TreeDecorScreen.GOLD)
		draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), TreeDecorScreen.NAVY)

	func _text(t: String, x: float, y: float, color: Color, size: int = 12, width: float = 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		draw_string(TreeDecorScreen.FONT, Vector2(x, y + 10), t, align, width if width > 0.0 else -1.0, size, color)

	func _draw() -> void:
		var s := screen
		var t := s._tree()
		draw_texture(TreeDecorScreen.TEX_BG, Vector2.ZERO)
		var at := TreeDecorScreen.TREE_AT
		var sc := TreeDecorScreen.TREE_SCALE
		draw_texture_rect_region(TreeDecorScreen.TEX_TREE, Rect2(at, Vector2(64, 88) * sc), Rect2(64 * t.stage, 0, 64, 88))
		if t.stage >= ChristmasState.STAGE_MAX:
			if t.garland:
				draw_texture_rect(TreeDecorScreen.TEX_GARLAND, Rect2(at, Vector2(64, 88) * sc), false)
			for o in t.ornaments:
				draw_texture_rect_region(TreeDecorScreen.TEX_ORN, Rect2(at + Vector2(o[0] - 6, o[1] - 6) * sc, Vector2(12, 12) * sc),
						Rect2(12 * int(o[2]), 0, 12, 12))
			var f := TreeDecorScreen.light_frame(t.light, s._clock)
			draw_texture_rect_region(TreeDecorScreen.TEX_LIGHTS, Rect2(at, Vector2(64, 88) * sc), Rect2(64 * f, 0, 64, 88))
			if t.topper:
				draw_texture_rect(TreeDecorScreen.TEX_STAR, Rect2(at + Vector2(23, 0) * sc, Vector2(18, 18) * sc), false)
		# o painel
		_card(TreeDecorScreen.PANEL)
		_text("Enfeites", 243, 22, TreeDecorScreen.GOLD, 14, 222, HORIZONTAL_ALIGNMENT_CENTER)
		for k in ChristmasState.KINDS:
			var r := s.cell_rect(k)
			var on := k == s.tool and not s.remove_mode
			draw_rect(r, TreeDecorScreen.GOLD if on else Color("24516A"))
			draw_texture_rect_region(TreeDecorScreen.TEX_ORN, Rect2(r.position + Vector2(18, 1), Vector2(24, 24)), Rect2(12 * k, 0, 12, 12))
			_text(ChristmasState.NAMES[k], r.position.x, r.position.y + 24, TreeDecorScreen.NAVY if on else TreeDecorScreen.PAPER, 12, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		for i in TreeDecorScreen.BUTTONS.size():
			var r := s.button_rect(i)
			var label: String = TreeDecorScreen.BUTTONS[i]
			var lit := (i == 1 and s.remove_mode) or (i == 3 and t.topper) or (i == 4 and t.garland) or (i == 2 and t.light > 0)
			draw_rect(r, TreeDecorScreen.GOLD if lit else Color("24516A"))
			if i == 5 and s.missing_text() == "":
				draw_rect(r, Color("4B7047"))
			draw_rect(r, TreeDecorScreen.PAPER, false, 1.0)
			_text(label, r.position.x, r.position.y + 5, TreeDecorScreen.NAVY if lit else TreeDecorScreen.PAPER, 12, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_text("%d enfeites   Luzes: %s" % [t.ornaments.size(), ChristmasState.LIGHT_NAMES[t.light]], 243, 163, TreeDecorScreen.MINT, 12, 222, HORIZONTAL_ALIGNMENT_CENTER)
		_text(s.message, 246, 230, TreeDecorScreen.PAPER, 12, 216, HORIZONTAL_ALIGNMENT_CENTER)
		draw_texture_rect_region(TreeDecorScreen.TEX_BOX, Rect2(20, 224, 48, 36), Rect2(96, 0, 48, 36))
		_text("Esc guarda e sai", 74, 244, TreeDecorScreen.PAPER)
		# o cursor do teclado
		var c := s.cursor
		draw_rect(Rect2(c.x - 4, c.y - 1, 9, 2), TreeDecorScreen.GOLD)
		draw_rect(Rect2(c.x - 1, c.y - 4, 2, 9), TreeDecorScreen.GOLD)
