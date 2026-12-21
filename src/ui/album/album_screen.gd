class_name AlbumScreen
extends CanvasLayer
## O álbum de férias dentro do caderno (arte do PR #68): capa, três páginas de 8 figurinhas, abrir
## pacote (animação do chiclete e revelação), colar no lugar, guardar repetidas, trocar com Bia e
## Dudu quando estão no portão, selos por página. Lógica em `StickerAlbum` (GameState.album).
## Teclado: setas trocam de página, E abre/cola/guarda, T troca, Esc fecha. O pacote vem do item `figurinha`.

signal closed

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_COVER: Texture2D = preload("res://assets/ui/album/ui_capa_album.png")
const TEX_STICKERS: Texture2D = preload("res://assets/ui/album/ui_figurinhas.png")
const TEX_SEALS: Texture2D = preload("res://assets/ui/album/ui_selos_album.png")
const TEX_OPEN: Texture2D = preload("res://assets/fx/album/fx_abrir_chiclete.png")
const PAGES: Array[Texture2D] = [preload("res://assets/ui/album/ui_album_1.png"),
		preload("res://assets/ui/album/ui_album_2.png"), preload("res://assets/ui/album/ui_album_3.png")]
const HOLD := &"album"
const MODAL := &"album"
const FRAME := Vector2(48, 56)
const SLOT_ORIGIN := Vector2(98, 62)
const SLOT_STEP := Vector2(84, 82)
const SEAL_AT := Vector2(391, 20)
const OPEN_SECONDS := 0.8
const GLUE_SECONDS := 0.43
const REVEAL_AT := Vector2(168, 51)

## "cover" (capa), "page", "opening", "reveal" ou "glue".
var mode: StringName = &"cover"
var page := 0
var message := ""
var pick_id := -1
var pick_new := false
var from_trade := false

var _open := false
var _shown_at := 0
var _t := 0.0
var _msg_t := 0.0     # quanto tempo a mensagem fica no rodapé
var _canvas: Control

func _ready() -> void:
	layer = 6
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	EventBus.day_started.connect(func(_d): close())

func is_open() -> bool:
	return _open

## Abre na capa. Se sobrou uma figurinha sorteada que ainda não foi colada, ela volta à tela.
func open(start_page: int = -1) -> void:
	if _open:
		return
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_say("")
	if start_page >= 0:
		page = clampi(start_page, 0, StickerAlbum.PAGES - 1)
		mode = &"page"
	else:
		mode = &"cover"
	if not GameState.album.pending.is_empty():
		_reveal(GameState.album.pending[0], true, false)
	_canvas.queue_redraw()

## Abre direto abrindo um pacote (o chiclete acabou de ser mastigado).
func open_with_new_pack() -> void:
	open(0)
	if mode == &"page":
		open_pack()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)
	closed.emit()

func _say(text: String) -> void:
	message = text
	_msg_t = 3.0 if text != "" else 0.0

func packs() -> int:
	return GameState.inventory.count(&"figurinha")

# --- ações ---

func turn_page(step: int) -> void:
	if mode == &"cover":
		if step > 0:
			mode = &"page"
			page = 0
		return
	if mode != &"page":
		return
	page = posmod(page + step, StickerAlbum.PAGES)
	_canvas.queue_redraw()

## Abre um pacote da mochila: animação do chiclete e depois a figurinha sorteada.
func open_pack() -> void:
	if mode not in [&"page", &"cover"]:
		return
	var res := GameState.open_sticker_pack()
	if not res["ok"]:
		_say("Sem pacotes de figurinha. Chiclete da Venda Sol dá um!")
		_canvas.queue_redraw()
		return
	pick_id = res["id"]
	pick_new = res["is_new"]
	from_trade = false
	page = StickerAlbum.page_of(pick_id)
	mode = &"opening"
	_t = 0.0
	EventBus.sfx_requested.emit(&"sfx_figurinha")
	_canvas.queue_redraw()

## Troca uma repetida por uma que falta com Bia ou Dudu (só com eles no portão).
func trade() -> void:
	if mode != &"page":
		return
	if not GameState.friends_nearby:
		_say("Bia e Dudu precisam estar aqui para trocar.")
	elif not GameState.album.can_trade():
		_say("Sem repetidas para trocar." if GameState.album.dupes.is_empty() else "Você já tem todas!")
	else:
		var res := GameState.album.trade(page)
		GameState.save_progress()
		_reveal(int(res["got"]), true, true)
		_say("Troquei a %s com a Bia!" % StickerAlbum.NAMES[int(res["gave"])])
	_canvas.queue_redraw()

func _reveal(id: int, is_new: bool, traded: bool) -> void:
	pick_id = id
	pick_new = is_new
	from_trade = traded
	page = StickerAlbum.page_of(id)
	mode = &"reveal"
	_t = 0.0

## E: confirma o que a tela pede.
func confirm() -> void:
	match mode:
		&"cover":
			turn_page(1)
		&"page":
			if packs() > 0:
				open_pack()
			else:
				_say("Sem pacotes. [T] trocar repetidas com os amigos.")
		&"reveal":
			if pick_new:
				mode = &"glue"
				_t = 0.0
				EventBus.sfx_requested.emit(&"sfx_figurinha")
			else:
				_say("%s repetida guardada para troca." % StickerAlbum.NAMES[pick_id])
				mode = &"page"
	_canvas.queue_redraw()

## Avança as animações (separado de _process para testar).
func advance(dt: float) -> void:
	_msg_t = maxf(0.0, _msg_t - dt)
	if _msg_t == 0.0:
		message = ""
	match mode:
		&"opening":
			_t += dt
			if _t >= OPEN_SECONDS:
				_reveal(pick_id, pick_new, false)
		&"glue":
			_t += dt
			if _t >= GLUE_SECONDS:
				_finish_glue()
	_canvas.queue_redraw()

func _finish_glue() -> void:
	var res := GameState.paste_sticker(pick_id)
	mode = &"page"
	_say("%s no álbum!" % StickerAlbum.NAMES[pick_id])
	if res["page_done"] >= 0:
		_say("Página completa! Você ganhou um selo.")
		EventBus.sfx_requested.emit(&"sfx_missao")
	if res["album_done"]:
		_say("Álbum completo! Que coleção!")

func _process(delta: float) -> void:
	if _open:
		advance(delta)

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 150:
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE:
		close()
	elif event.is_action_pressed("move_left"):
		turn_page(-1)
	elif event.is_action_pressed("move_right"):
		turn_page(1)
	elif event.is_action_pressed("interact"):
		confirm()
	elif event is InputEventKey and event.keycode == KEY_T:
		trade()

# --- desenho ---

func _text(t: String, at: Vector2, width: float, color: Color) -> void:
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx != 0 or dy != 0:
				_canvas.draw_string(FONT, at + Vector2(dx, dy + 10), t, HORIZONTAL_ALIGNMENT_CENTER, width, 12, Color("38212B"))
	_canvas.draw_string(FONT, at + Vector2(0, 10), t, HORIZONTAL_ALIGNMENT_CENTER, width, 12, color)

func _sticker(id: int, at: Vector2, scale: float = 1.0) -> void:
	_canvas.draw_texture_rect_region(TEX_STICKERS, Rect2(at, FRAME * scale), Rect2(id * FRAME.x, 0, FRAME.x, FRAME.y))

func _slot_at(id: int) -> Vector2:
	var j := StickerAlbum.slot_of(id)
	return SLOT_ORIGIN + Vector2((j % 4) * SLOT_STEP.x, (j / 4) * SLOT_STEP.y)

func _draw_screen() -> void:
	_canvas.draw_rect(Rect2(0, 0, 480, 270), Color("20334B"))
	if mode == &"cover":
		_canvas.draw_texture(TEX_COVER, Vector2.ZERO)
		var done := GameState.album.total_pasted()
		_canvas.draw_string(FONT, Vector2(0, 232), "%d de %d coladas" % [done, StickerAlbum.COUNT], HORIZONTAL_ALIGNMENT_CENTER, 480.0, 12, Color("822F44"))
		_footer("[E] Abrir o álbum   [Esc] Fechar")
		return
	_canvas.draw_texture(PAGES[page], Vector2.ZERO)
	var album := GameState.album
	for j in StickerAlbum.PER_PAGE:
		var id := page * StickerAlbum.PER_PAGE + j
		if album.pasted.has(id):
			_sticker(id, _slot_at(id))
	if album.seals.has(page):
		_canvas.draw_texture_rect_region(TEX_SEALS, Rect2(SEAL_AT, Vector2(28, 32)), Rect2(page * 28, 0, 28, 32))
	if mode == &"opening":
		_canvas.draw_rect(Rect2(0, 0, 480, 270), Color(0.125, 0.2, 0.294, 0.65))
		var frame := mini(3, int(_t * 6.0))
		_canvas.draw_texture_rect_region(TEX_OPEN, Rect2(152, 91, 176, 88), Rect2(frame * 88, 0, 88, 44))
		_text("Abrindo o chiclete...", Vector2(0, 190), 480.0, Color("FFF9EA"))
	elif mode == &"reveal":
		_canvas.draw_rect(Rect2(0, 0, 480, 270), Color(0.125, 0.2, 0.294, 0.7))
		_sticker(pick_id, REVEAL_AT, 3.0)
		var caption := "%s — %s" % [StickerAlbum.NAMES[pick_id], "Nova figurinha!" if pick_new else "Repetida! Guarde para trocar."]
		_text(caption, Vector2(0, 226), 480.0, Color("FFDA7B"))
	elif mode == &"glue":
		var v := minf(1.0, _t / GLUE_SECONDS)
		var target := _slot_at(pick_id)
		_sticker(pick_id, REVEAL_AT.lerp(target, v), 3.0 - 2.0 * v)
	_footer_for_mode()

func _footer_for_mode() -> void:
	match mode:
		&"reveal":
			_footer("[E] %s" % ("Colar no álbum" if pick_new else "Guardar para troca"))
		&"page":
			var parts := PackedStringArray()
			parts.append("Pacotes: %d" % packs())
			parts.append("Repetidas: %d" % GameState.album.dupes.size())
			var line := "   ".join(parts) + "   [E] abrir pacote   [T] trocar   [Setas] páginas"
			if message != "":
				_canvas.draw_string(FONT, Vector2(0, 264), message, HORIZONTAL_ALIGNMENT_CENTER, 480.0, 12, Color("FFDA7B"))
			else:
				_footer(line)

func _footer(t: String) -> void:
	_canvas.draw_string(FONT, Vector2(0, 264), t, HORIZONTAL_ALIGNMENT_CENTER, 480.0, 12, Color("FFF9EA"))
