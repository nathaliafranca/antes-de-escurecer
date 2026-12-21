class_name RewardScreen
extends CanvasLayer
## Tela de recompensa reutilizável (PR #18). Qualquer missão emite
## EventBus.reward_requested(RewardData); o jogador confirma com E/Espaço ("interact") e a tela
## avisa com EventBus.reward_closed(id).
##  - Se houver diálogo aberto, espera ele fechar. Várias recompensas entram numa fila.
##  - Enquanto está aberta, o relógio fica retido (como nos diálogos) e a tecla não vaza para o jogo.
##  - Painel 268×134 centralizado (nine-patch de 8 px), ilustração 48×48, brilhos de 4 quadros 16×16,
##    fonte Varanda.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_PANEL: Texture2D = preload("res://assets/ui/ui_painel_recompensa.png")
const TEX_SPARKLE: Texture2D = preload("res://assets/fx/fx_brilho_conserto.png")
const TEX_CARD: Texture2D = preload("res://assets/ui/missoes/ui_conclusao.png")
const CARD_AT := Vector2(140, 82)

const SCREEN := Vector2(480, 270)
const PANEL_SIZE := Vector2(268, 134)
const MARGIN := 8
const ICON_SIZE := Vector2(48, 48)
const ICON_POS := Vector2(110, 5)               # dentro do painel
const SPARKLE_FRAME := Vector2(16, 16)
const SPARKLE_FRAMES := 4
const SPARKLE_FPS := 8.0
## Centros dos brilhos em volta do ícone (dentro do painel) e a fase de cada um.
const SPARKLES := [[Vector2(70, 16), 0], [Vector2(88, 5), 1], [Vector2(172, 14), 2],
		[Vector2(190, 30), 3], [Vector2(80, 44), 2], [Vector2(168, 44), 1]]
const KICKER_Y := 54
const TITLE_Y := 66
const MESSAGE_Y := 93
const CONFIRM_Y := 111
const SIZE_TEXT := 12
const SIZE_TITLE := 24
const COLOR_KICKER := Color("97DDD1")
const COLOR_TITLE := Color("FFDA7B")
const COLOR_MESSAGE := Color("FFF9EA")
const COLOR_CONFIRM := Color("68C9BE")
const HOLD := &"reward"

## Tempo, em ms, em que a tela ignora a tecla (evita fechar sem ver).
@export var input_delay_ms: int = 600

var panel: NinePatchRect
var icon: TextureRect
var icon_strip: HBoxContainer
var kicker_label: Label
var title_label: Label
var message_label: Label
var confirm_label: Label
var current: RewardData
var card_root: Control
var card_title: Label
var card_body: Label
var card_icons: HBoxContainer
var card_confirm: Label

var _sparkles: Array[TextureRect] = []
var _sparkle_atlases: Array[AtlasTexture] = []
var _queue: Array[RewardData] = []
var _dialog_open := false
var _shown_at := 0
var _clock := 0.0

func _ready() -> void:
	layer = 4
	visible = false
	_build()
	EventBus.reward_requested.connect(_enqueue)
	EventBus.dialog_requested.connect(func(_lines): _dialog_open = true)
	EventBus.dialog_finished.connect(_on_dialog_finished)
	EventBus.day_started.connect(func(_day): cancel())

func is_open() -> bool:
	return visible

func queued() -> int:
	return _queue.size()

## Fecha a tela e limpa a fila sem avisar a missão (usado ao trocar de dia).
func cancel() -> void:
	_queue.clear()
	if visible:
		_close(false)

func _enqueue(reward: RewardData) -> void:
	if reward == null:
		return
	_queue.append(reward)
	_try_show()

func _on_dialog_finished() -> void:
	_dialog_open = false
	_try_show()

func _try_show() -> void:
	if visible or _dialog_open or _queue.is_empty():
		return
	_show(_queue.pop_front())

func _show(reward: RewardData) -> void:
	current = reward
	card_root.visible = reward.card
	panel.visible = not reward.card
	if reward.card:
		card_title.text = reward.title
		card_body.text = reward.message
		card_confirm.text = reward.confirm_text
		for child in card_icons.get_children():
			card_icons.remove_child(child)
			child.queue_free()
		var gains: Array[Texture2D] = reward.icons.duplicate()
		if reward.icon != null and gains.is_empty():
			gains.append(reward.icon)
		for tex in gains:
			var art := TextureRect.new()
			art.texture = tex
			art.custom_minimum_size = Vector2(32, 32)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_SCALE
			art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			card_icons.add_child(art)
		_shown_at = Time.get_ticks_msec()
		_clock = 0.0
		visible = true
		GameClock.hold(HOLD)
		return
	icon.texture = reward.icon
	icon.visible = reward.icons.is_empty()
	for child in icon_strip.get_children():
		icon_strip.remove_child(child)
		child.queue_free()
	for tex in reward.icons:
		var art := TextureRect.new()
		art.texture = tex
		art.custom_minimum_size = ICON_SIZE
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_SCALE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_strip.add_child(art)
	kicker_label.text = reward.kicker
	kicker_label.visible = reward.kicker != ""
	title_label.text = reward.title
	message_label.text = reward.message
	confirm_label.text = reward.confirm_text
	_shown_at = Time.get_ticks_msec()
	_clock = 0.0
	visible = true
	GameClock.hold(HOLD)

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if Time.get_ticks_msec() - _shown_at >= input_delay_ms:
		_close(true)

func _close(notify: bool) -> void:
	var finished := current
	visible = false
	current = null
	GameClock.release_hold(HOLD)
	if notify and finished != null:
		EventBus.reward_closed.emit(finished.id)
	_try_show()

func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	for i in _sparkles.size():
		var frame := (int(_clock * SPARKLE_FPS) + int(SPARKLES[i][1])) % SPARKLE_FRAMES
		_sparkle_atlases[i].region = Rect2(frame * SPARKLE_FRAME.x, 0, SPARKLE_FRAME.x, SPARKLE_FRAME.y)

# --- construção ---

func _build() -> void:
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0.05, 0.03, 0.1, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.size = SCREEN
	add_child(dim)
	card_root = Control.new()
	card_root.name = "Card"
	card_root.visible = false
	card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card_root)
	var card_bg := TextureRect.new()
	card_bg.texture = TEX_CARD
	card_bg.position = CARD_AT
	card_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(card_bg)
	card_title = _card_label(Vector2(CARD_AT.x, CARD_AT.y + 13), Vector2(200, 14), Color("FFDA7B"), HORIZONTAL_ALIGNMENT_CENTER)
	card_body = _card_label(Vector2(CARD_AT.x + 10, CARD_AT.y + 36), Vector2(180, 28), Color("38212B"), HORIZONTAL_ALIGNMENT_CENTER)
	card_body.add_theme_constant_override("line_spacing", -2)
	card_body.max_lines_visible = 2
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_icons = HBoxContainer.new()
	card_icons.position = Vector2(CARD_AT.x, CARD_AT.y + 66)
	card_icons.size = Vector2(200, 32)
	card_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	card_icons.add_theme_constant_override("separation", 6)
	card_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_root.add_child(card_icons)
	card_confirm = _card_label(Vector2(CARD_AT.x, CARD_AT.y + 104), Vector2(200, 12), Color("FFF9EA"), HORIZONTAL_ALIGNMENT_CENTER)
	card_confirm.add_theme_color_override("font_outline_color", Color("38212B"))
	card_confirm.add_theme_constant_override("outline_size", 4)       # a dica fica fora do cartão, legível
	panel = NinePatchRect.new()
	panel.name = "Panel"
	panel.texture = TEX_PANEL
	panel.patch_margin_left = MARGIN
	panel.patch_margin_top = MARGIN
	panel.patch_margin_right = MARGIN
	panel.patch_margin_bottom = MARGIN
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.size = PANEL_SIZE
	panel.position = ((SCREEN - PANEL_SIZE) / 2.0).floor()
	add_child(panel)
	icon = TextureRect.new()
	icon.name = "Icon"
	icon.position = ICON_POS
	icon.size = ICON_SIZE
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(icon)
	icon_strip = HBoxContainer.new()
	icon_strip.name = "IconStrip"
	icon_strip.add_theme_constant_override("separation", 8)
	icon_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	icon_strip.position = Vector2(0, 5)
	icon_strip.size = Vector2(PANEL_SIZE.x, ICON_SIZE.y)
	icon_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(icon_strip)
	for i in SPARKLES.size():
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_SPARKLE
		atlas.region = Rect2(0, 0, SPARKLE_FRAME.x, SPARKLE_FRAME.y)
		var sparkle := TextureRect.new()
		sparkle.name = "Sparkle%d" % i
		sparkle.texture = atlas
		sparkle.position = SPARKLES[i][0] - SPARKLE_FRAME / 2.0
		sparkle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sparkle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		panel.add_child(sparkle)
		_sparkles.append(sparkle)
		_sparkle_atlases.append(atlas)
	kicker_label = _make_label("Kicker", SIZE_TEXT, COLOR_KICKER, KICKER_Y)
	title_label = _make_label("Title", SIZE_TITLE, COLOR_TITLE, TITLE_Y)
	message_label = _make_label("Message", SIZE_TEXT, COLOR_MESSAGE, MESSAGE_Y)
	confirm_label = _make_label("Confirm", SIZE_TEXT, COLOR_CONFIRM, CONFIRM_Y)

func _make_label(node_name: String, size: int, color: Color, y: float) -> Label:
	var label := Label.new()
	label.name = node_name
	label.position = Vector2(0, y)
	label.size = Vector2(PANEL_SIZE.x, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(label)
	return label

func _card_label(pos: Vector2, size: Vector2, color: Color, align: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.position = pos
	label.size = size
	label.horizontal_alignment = align
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", color)
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_root.add_child(label)
	return label
