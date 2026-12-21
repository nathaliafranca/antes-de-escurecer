class_name DialogBox
extends CanvasLayer
## Caixa de diálogo (480×270). Abre com EventBus.dialog_requested.
##  - Com retrato: quando quem fala é um personagem conhecido (data/dialog/speakers.json), com nome,
##    identificação, retrato e separador. Sem retrato: narração e mensagens do sistema.
##  - Texto com digitação gradual; E/Espaço ("interact") completa o texto e, depois, avança.
##  - O texto é quebrado por palavra e paginado em 2 linhas. Virar uma página interna NÃO avança a
##    fala: o contador conta falas, não páginas.
## Medidas e cores: PR #12 (Codex).

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_BOX: Texture2D = preload("res://assets/ui/ui_dialog_box.png")
const TEX_FRAME: Texture2D = preload("res://assets/ui/ui_portrait_frame.png")
const TEX_KEYCAP: Texture2D = preload("res://assets/ui/ui_keycap.png")
const TEX_ARROW: Texture2D = preload("res://assets/ui/ui_dialog_arrow.png")
const TEX_PIPA: Texture2D = preload("res://assets/ui/ui_pipa.png")

# Painéis (tela de 480×270, 9 px de folga no rodapé)
const PORTRAIT_PANEL := Rect2(12, 173, 456, 88)
const NOTICE_PANEL := Rect2(12, 197, 456, 64)
# Coordenadas internas ao painel
const FRAME_POS := Vector2(12, 16)
const PORTRAIT_POS := Vector2(16, 20)
const NAME_POS := Vector2(80, 3)
const PIPA_POS := Vector2(425, 8)
const SEPARATOR_Y := 28
const TEXT_POS_PORTRAIT := Vector2(80, 34)
const TEXT_POS_NOTICE := Vector2(18, 12)
const TEXT_WIDTH_PORTRAIT := 358.0
const TEXT_WIDTH_NOTICE := 420.0
const MAX_LINES := 2
const FOOTER_FROM_BOTTOM := 21
const KEYCAP_X := 354
const ACTION_X := 376
const ARROW_X := 433

const TEXT_SIZE := 12
const NAME_SIZE := 24
const COLOR_TEXT := Color("FFF9EA")
const COLOR_NAME := Color("FFDA7B")
const COLOR_TAG := Color("97DDD1")
const COLOR_COUNTER := Color("68C9BE")
const COLOR_ACTION := Color("FFE9AD")
const COLOR_SEPARATOR := Color("236D80")
const COLOR_KEY_LETTER := Color("4B3326")
const ARROW_BLINK_SECONDS := 0.4

var panel: NinePatchRect
var portrait_frame: TextureRect
var portrait: TextureRect
## A reação (fx_reacoes) no canto do retrato: carinho, sono, música ou alegria.
var reaction_icon: TextureRect
const REACTIONS := [&"carinho", &"sono", &"musica", &"alegria"]
const TEX_REACTIONS: Texture2D = preload("res://assets/fx/rotinas/fx_reacoes.png")
var name_label: Label
var tag_bar: ColorRect
var tag_label: Label
var pipa: TextureRect
var separator: ColorRect
var label: Label            # o texto da página atual
var counter_label: Label
var keycap: TextureRect
var key_label: Label
var action_label: Label
var arrow: TextureRect

## Quem fala na fala atual (vazio = narração, sem retrato).
var current_speaker: StringName = &""

var _items: Array[DialogLine] = []
var _line := 0
var _pages: Array[String] = []
var _page := 0
var _typewriter := Typewriter.new()
var _arrow_atlas := AtlasTexture.new()
var _blink := 0.0

## O texto da página atual numa linha só (quebras viram espaços).
var text_flat: String:
	get:
		return label.text.replace("\n", " ")

func _ready() -> void:
	visible = false
	_build()
	EventBus.dialog_requested.connect(_open)

func is_typing() -> bool:
	return visible and not _typewriter.is_done()

func page_count() -> int:
	return _pages.size()

func page_number() -> int:
	return _page + 1

func line_number() -> int:
	return _line + 1

func line_count() -> int:
	return _items.size()

func _open(lines: Variant) -> void:
	var items := DialogLine.normalize(lines)
	if items.is_empty():
		return
	_items = items
	_line = 0
	visible = true
	_show_line()

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	if not _typewriter.is_done():
		_typewriter.complete()      # 1º toque: completa o texto
		_sync_text()
		return
	if _page < _pages.size() - 1:    # 2º toque: próxima página da mesma fala
		_page += 1
		_show_page()
	elif _line < _items.size() - 1:  # ou a próxima fala
		_line += 1
		_show_line()
	else:
		visible = false
		EventBus.dialog_finished.emit()

func _process(delta: float) -> void:
	if not visible:
		return
	if not _typewriter.is_done():
		_typewriter.advance(delta)
		_sync_text()
		return
	_blink += delta
	_arrow_atlas.region = Rect2(8 * (int(_blink / ARROW_BLINK_SECONDS) % 2), 0, 8, 8)

# --- apresentação ---

func _show_line() -> void:
	var line := _items[_line]
	var info := DialogSpeakers.lookup(line.speaker)
	var with_portrait := not info.is_empty()
	current_speaker = line.speaker if with_portrait else &""
	_apply_layout(with_portrait, info, line.mood)
	var width := TEXT_WIDTH_PORTRAIT if with_portrait else TEXT_WIDTH_NOTICE
	_pages = DialogPaginator.paginate(line.text, DialogPaginator.font_measure(FONT, TEXT_SIZE), width, MAX_LINES)
	_page = 0
	_show_page()

func _show_page() -> void:
	label.text = _pages[_page]
	_typewriter.start(label.text.length(), GameSettings.dialog_chars_per_second)
	counter_label.text = "%02d / %02d" % [_line + 1, _items.size()]
	var has_next := _page < _pages.size() - 1 or _line < _items.size() - 1
	action_label.text = "Continuar" if has_next else "Fechar"
	_blink = 0.0
	_arrow_atlas.region = Rect2(0, 0, 8, 8)
	_sync_text()

func _sync_text() -> void:
	label.visible_characters = -1 if _typewriter.is_done() else _typewriter.visible
	arrow.visible = _typewriter.is_done()

func _apply_layout(with_portrait: bool, info: Dictionary, mood: StringName = &"normal") -> void:
	var rect := PORTRAIT_PANEL if with_portrait else NOTICE_PANEL
	panel.position = rect.position
	panel.size = rect.size
	for node in [portrait_frame, portrait, name_label, tag_bar, tag_label, pipa, separator]:
		node.visible = with_portrait
	var text_pos := TEXT_POS_PORTRAIT if with_portrait else TEXT_POS_NOTICE
	label.position = text_pos
	reaction_icon.visible = with_portrait and _items[_line].reaction in REACTIONS
	if reaction_icon.visible:
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_REACTIONS
		atlas.region = Rect2(REACTIONS.find(_items[_line].reaction) * 16, 0, 16, 16)
		reaction_icon.texture = atlas
	if with_portrait:
		portrait.texture = DialogSpeakers.portrait(current_speaker, mood)
		name_label.text = info.get("name", "")
		tag_label.text = info.get("tag", "")
		var name_width := FONT.get_string_size(name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_SIZE).x
		tag_bar.position = Vector2(NAME_POS.x + name_width + 6, 7)
		tag_label.position = Vector2(NAME_POS.x + name_width + 14, 8)
		tag_label.visible = tag_label.text != ""
		tag_bar.visible = tag_label.visible
	var footer_y := rect.size.y - FOOTER_FROM_BOTTOM
	counter_label.position = Vector2(text_pos.x, footer_y)
	keycap.position = Vector2(KEYCAP_X, footer_y - 2)
	key_label.position = keycap.position
	action_label.position = Vector2(ACTION_X, footer_y)
	arrow.position = Vector2(ARROW_X, footer_y + 2)

# --- construção (em código, para ficar fácil de ajustar as medidas do Codex) ---

func _build() -> void:
	panel = NinePatchRect.new()
	panel.name = "Panel"
	panel.texture = TEX_BOX
	panel.patch_margin_left = 8
	panel.patch_margin_top = 8
	panel.patch_margin_right = 8
	panel.patch_margin_bottom = 8
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(panel)
	portrait_frame = _make_texture("PortraitFrame", TEX_FRAME, FRAME_POS)
	portrait = _make_texture("Portrait", null, PORTRAIT_POS)
	reaction_icon = _make_texture("Reaction", null, PORTRAIT_POS + Vector2(34, -4))
	reaction_icon.visible = false
	name_label = _make_label("Name", NAME_SIZE, COLOR_NAME, NAME_POS)
	tag_bar = ColorRect.new()
	tag_bar.name = "TagBar"
	tag_bar.color = COLOR_COUNTER
	tag_bar.size = Vector2(2, 12)
	panel.add_child(tag_bar)
	tag_label = _make_label("Tag", TEXT_SIZE, COLOR_TAG, Vector2.ZERO)
	pipa = _make_texture("Pipa", TEX_PIPA, PIPA_POS)
	separator = ColorRect.new()
	separator.name = "Separator"
	separator.color = COLOR_SEPARATOR
	separator.position = Vector2(TEXT_POS_PORTRAIT.x, SEPARATOR_Y)
	separator.size = Vector2(TEXT_WIDTH_PORTRAIT, 1)
	panel.add_child(separator)
	label = _make_label("Text", TEXT_SIZE, COLOR_TEXT, TEXT_POS_PORTRAIT)
	label.add_theme_constant_override("line_spacing", 1)   # passo de 14 px (fonte de 13 px de altura)
	counter_label = _make_label("Counter", TEXT_SIZE, COLOR_COUNTER, Vector2.ZERO)
	keycap = _make_texture("Keycap", TEX_KEYCAP, Vector2.ZERO)
	key_label = _make_label("KeyLetter", TEXT_SIZE, COLOR_KEY_LETTER, Vector2.ZERO)
	key_label.text = "E"
	key_label.size = Vector2(16, 16)
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	action_label = _make_label("Action", TEXT_SIZE, COLOR_ACTION, Vector2.ZERO)
	_arrow_atlas.atlas = TEX_ARROW
	_arrow_atlas.region = Rect2(0, 0, 8, 8)
	arrow = _make_texture("Arrow", _arrow_atlas, Vector2.ZERO)

func _make_texture(node_name: String, texture: Texture2D, pos: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.name = node_name
	rect.texture = texture
	rect.position = pos
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(rect)
	return rect

func _make_label(node_name: String, size: int, color: Color, pos: Vector2) -> Label:
	var node := Label.new()
	node.name = node_name
	node.position = pos
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.autowrap_mode = TextServer.AUTOWRAP_OFF
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(node)
	return node
