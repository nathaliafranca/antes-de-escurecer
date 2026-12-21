class_name TitleScreen
extends CanvasLayer
## O menu inicial (PR #34): a rua de manhã ao fundo com o varal balançando, passarinhos e uma
## criança passando de bicicleta, música de fundo e as opções Novo jogo, Continuar e Configurações.
## Teclado: setas/WASD escolhem, Enter/E/Espaço confirma, Esc volta. Mouse também. "Continuar" só
## existe com um save; "Novo jogo" com save pede confirmação (apagaria o progresso).
## Música e passarinhos são provisórios (gerados por código, como no protótipo do Codex).

signal finished(action: StringName)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const BG: Texture2D = preload("res://assets/ui/manha/ui_manha_bairro.png")
const TITLE: Texture2D = preload("res://assets/ui/manha/ui_titulo_ferias.png")
const VARAL: Texture2D = preload("res://assets/fx/bairro/fx_bairro_varal.png")
const BIKE: Texture2D = preload("res://assets/sprites/props/rua/prop_bicicleta.png")
const APPEARANCE: PlayerAppearance = preload("res://data/character/player_default.tres")
const TEX_NOTICE: Texture2D = preload("res://assets/ui/confirmacao/ui_aviso_menu.png")
const TEX_BUTTON: Texture2D = preload("res://assets/ui/confirmacao/ui_botao_menu_normal.png")
const TEX_BUTTON_FOCUS: Texture2D = preload("res://assets/ui/confirmacao/ui_botao_menu_foco.png")
const OUTLINE := Color("38212B")
const HOLD := &"title"
const MODAL := &"title"
const MELODY := [330, 392, 494, 440, 392, 330, 294, 262]
const COLOR_TEXT := Color("FFF9EA")
const COLOR_DIM := Color("797080")
const COLOR_GOLD := Color("FFDA7B")
const COLOR_PANEL := Color("20334B")
const BUTTON := Vector2(136, 20)

const ACTION_NEW := &"new"
const ACTION_CONTINUE := &"continue"

## "menu", "confirm" (apagar o save?) ou "settings".
var screen: StringName = &"menu"
var cursor := 0
var has_save := false

var _open := false
var _shown_at := 0
var _canvas: Control
var _clock := 0.0
var _next_bird := 2.0
var _kid_sheet: Texture2D
var _music: AudioStreamPlayer
var _items: Array[Dictionary] = []      # {label, enabled, action}
var _hover := -1

func _ready() -> void:
	layer = 10
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	_canvas.gui_input.connect(_on_gui_input)
	add_child(_canvas)
	_music = AudioStreamPlayer.new()
	_music.stream = Tune.melody(MELODY, 0.53, 0.18)
	_music.volume_db = -16.0
	add_child(_music)

func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	has_save = GameSettings.persist_progress and not SaveStore.read().is_empty()
	var look_appearance := GameState.appearance()
	_kid_sheet = KidSprites.sheet(look_appearance, look_appearance.skin_ramp, look_appearance.hair_ramp, &"walk")
	screen = &"menu"
	cursor = 1 if has_save else 0
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_music.play()
	_rebuild()

func close(action: StringName) -> void:
	if not _open:
		return
	_open = false
	visible = false
	_music.stop()
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	finished.emit(action)

# --- menus ---

func _rebuild() -> void:
	_items.clear()
	match screen:
		&"menu":
			_items.append({"label": "Novo jogo", "enabled": true, "action": _choose_new})
			_items.append({"label": "Continuar", "enabled": has_save, "action": func(): close(ACTION_CONTINUE)})
			_items.append({"label": "Configurações", "enabled": true, "action": func(): _go(&"settings")})
		&"confirm":
			_items.append({"label": "Apagar e recomeçar", "enabled": true, "action": func(): close(ACTION_NEW)})
			_items.append({"label": "Cancelar", "enabled": true, "action": func(): _go(&"menu")})
		&"settings":
			_items.append({"label": "Som: %s" % ("ligado" if GameSettings.sound_enabled else "desligado"), "enabled": true, "action": _toggle_sound})
			_items.append({"label": "Texto: %s" % SettingsStore.TEXT_SPEED_NAMES[GameSettings.text_speed_index], "enabled": true, "action": _cycle_speed})
			_items.append({"label": "Voltar", "enabled": true, "action": func(): _go(&"menu")})
	cursor = clampi(cursor, 0, _items.size() - 1)
	if not _items[cursor]["enabled"]:
		_step(1)
	_canvas.queue_redraw()

func _go(to: StringName) -> void:
	screen = to
	cursor = 0
	_rebuild()

func _choose_new() -> void:
	if has_save:
		_go(&"confirm")
	else:
		close(ACTION_NEW)

func _toggle_sound() -> void:
	SettingsStore.apply(not GameSettings.sound_enabled, GameSettings.text_speed_index)
	if GameSettings.persist_progress:
		SettingsStore.save()
	_rebuild()

func _cycle_speed() -> void:
	SettingsStore.apply(GameSettings.sound_enabled, (GameSettings.text_speed_index + 1) % SettingsStore.TEXT_SPEEDS.size())
	if GameSettings.persist_progress:
		SettingsStore.save()
	_rebuild()

func _step(dir: int) -> void:
	for i in _items.size():
		cursor = posmod(cursor + dir, _items.size())
		if _items[cursor]["enabled"]:
			break
	_canvas.queue_redraw()

func confirm() -> void:
	if cursor >= 0 and cursor < _items.size() and _items[cursor]["enabled"]:
		EventBus.sfx_requested.emit(&"sfx_confirma")
		_items[cursor]["action"].call()

func back() -> void:
	if screen != &"menu":
		_go(&"menu")

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("move_left"):
		_step(-1)
	elif event.is_action_pressed("move_down") or event.is_action_pressed("move_right"):
		_step(1)
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		if Time.get_ticks_msec() - _shown_at >= 150:
			confirm()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE:
		back()

func _on_gui_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventMouseMotion:
		var i := _item_at(event.position)
		if i != _hover:
			_hover = i
			if i >= 0 and _items[i]["enabled"]:
				cursor = i
			_canvas.queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _item_at(event.position)
		if i >= 0 and _items[i]["enabled"]:
			cursor = i
			confirm()

## Os botões ficam em fila na rua (embaixo), para não cobrir as casas.
func _item_rect(i: int) -> Rect2:
	var gap := 8.0
	var total := _items.size() * BUTTON.x + (_items.size() - 1) * gap
	return Rect2(Vector2((480.0 - total) / 2.0 + i * (BUTTON.x + gap), 226), BUTTON)

func _item_at(p: Vector2) -> int:
	for i in _items.size():
		if _item_rect(i).has_point(p):
			return i
	return -1

# --- animação e desenho ---

func _process(delta: float) -> void:
	if not _open:
		return
	_clock += delta
	if _clock >= _next_bird and GameSettings.sound_enabled:
		_next_bird = _clock + 6.0
		EventBus.sfx_requested.emit(&"sfx_passarinho")
	_canvas.queue_redraw()

func _draw_screen() -> void:
	_canvas.draw_texture(BG, Vector2.ZERO)
	_canvas.draw_texture(TITLE, Vector2(88, 7))
	var frame := int(_clock * 6.0) % 4
	_canvas.draw_texture_rect_region(VARAL, Rect2(400, 72, 72, 34), Rect2(frame * 72, 0, 72, 34))
	# passarinhos (folhas e pássaros do protótipo): pontos que cruzam o céu
	for j in 5:
		var x := fposmod(_clock * 12.0 + j * 109.0, 520.0) - 20.0
		var y := 49.0 + sin(_clock * 2.0 + j) * 4.0 + (j % 3) * 13.0
		_canvas.draw_rect(Rect2(floorf(x), floorf(y), 3, 1), Color("4B7047"))
		_canvas.draw_rect(Rect2(floorf(x) + 2.0, floorf(y) - 1.0, 2, 1), Color("A9BB58"))
	# a criança ao lado da bicicleta, cruzando a rua
	var x := fposmod(_clock * 39.0, 560.0) - 44.0
	_canvas.draw_texture(BIKE, Vector2(floorf(x), 198))
	_canvas.draw_texture_rect_region(_kid_sheet, Rect2(floorf(x) + 6.0, 183.0, 24, 32), Rect2(frame * 24, 2 * 32, 24, 32))
	_draw_menu()

func _draw_menu() -> void:
	var heading := ""
	match screen:
		&"confirm":
			heading = "Começar de novo apaga o progresso salvo."
			_canvas.draw_texture(TEX_NOTICE, Vector2(118, 200))      # fundo escuro do aviso (244×20)
		&"settings":
			heading = "Configurações"
	if heading != "":
		_text(heading, Vector2(240.0, 204.0), COLOR_GOLD, true, true)
	for i in _items.size():
		var r := _item_rect(i)
		var enabled: bool = _items[i]["enabled"]
		var label: String = _items[i]["label"]
		if screen == &"confirm":
			# botões do Codex: a seta já vem na arte de foco, então o texto não leva "> "
			_canvas.draw_texture(TEX_BUTTON_FOCUS if i == cursor else TEX_BUTTON, r.position)
		else:
			_canvas.draw_rect(r, COLOR_PANEL)
			_canvas.draw_rect(r, COLOR_GOLD if i == cursor else Color("38212B"), false, 1.0)
			if i == cursor:
				label = "> " + label
		_text(label, Vector2(r.position.x + r.size.x / 2.0, r.position.y + 4.0), COLOR_TEXT if enabled else COLOR_DIM, true)
	_text("Dezembro de 2005  •  Setas e Enter", Vector2(240.0, 254.0), Color("FFF9EA"), true, true)

## Texto com contorno #38212B nos oito deslocamentos de 1 px (legível sobre qualquer fundo).
func _text(t: String, at: Vector2, color: Color, centered: bool = false, outlined: bool = false) -> void:
	if outlined:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx != 0 or dy != 0:
					_draw_text(t, at + Vector2(dx, dy), OUTLINE, centered)
	_draw_text(t, at, color, centered)

func _draw_text(t: String, at: Vector2, color: Color, centered: bool) -> void:
	if centered:
		_canvas.draw_string(FONT, at + Vector2(-200, 10), t, HORIZONTAL_ALIGNMENT_CENTER, 400.0, 12, color)
	else:
		_canvas.draw_string(FONT, at + Vector2(0, 10), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
