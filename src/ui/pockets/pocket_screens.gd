class_name PocketScreens
extends CanvasLayer
## A mochila (tecla M) e o caderno de férias (tecla C). A mochila é o inventário único: lista os
## itens, mostra a carteira da criança (as moedas dela; o troco da vó fica à parte) e deixa usar
## doces, picolé e frutas (energia). O caderno mostra só as lembranças já vividas e a coleção.
## Esc/B/N fecham. O relógio fica retido enquanto aberto.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_BACKPACK: Texture2D = preload("res://assets/ui/bolso/ui_mochila_sol.png")
const TEX_NOTEBOOK_OPEN: Texture2D = preload("res://assets/ui/recados/ui_caderno_aberto.png")
const TEX_NOTEBOOK_FOOTER: Texture2D = preload("res://assets/ui/recados/ui_rodape_caderno.png")
const TEX_STICKER: Texture2D = preload("res://assets/fx/natal/fx_adesivo.png")       # o adesivo da árvore de Natal (32×32)
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const HOLD := &"pockets"
const MODAL := &"pockets"
const COLOR_TEXT := Color("FFF9EA")
const COLOR_DARK := Color("38212B")
const COLOR_GOLD := Color("FFDA7B")
const COLOR_SOFT := Color("97DDD1")
const RIGHT_EDGE := 446.0           # o painel termina em 458: o texto à direita para aqui
const ROW_Y := 72.0                 # as 12 linhas da mochila: y 72 + 13 × índice, até 228
const ROW_STEP := 13.0
const FOOTER_Y := 234.0
const FOOTER_WIDTH := 286.0
const PAGE_SECONDS := 1.6
const NOTE_X := 50.0                # texto das lembranças (a estrela fica em x 33)
const NOTE_WIDTH := 168.0
const NOTE_TOP := 59.0              # primeira linha do caderno; uma linha a cada 15 px
const NOTE_STEP := 15.0
const NOTE_LINES := 10              # linhas por página
const COLLECTION_X := 270.0
const INK := Color("20334B")
const WINE := Color("822F44")
const COLLECTION := [[&"figurinha", "Pacotes de figurinha"], [&"disco", "Discos"], [&"gude", "Gudes"], [&"pedra", "Pedras"]]

## "mochila" ou "caderno".
var mode: StringName = &"mochila"
var cursor := 0
var message := ""
var memory_page := 0
var _page_clock := 0.0

var _open := false
var _blocked := 0
var _shown_at := 0
var _canvas: Control

func _ready() -> void:
	layer = 5
	visible = false
	_canvas = Control.new()
	_canvas.size = Vector2(480, 270)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_screen)
	add_child(_canvas)
	EventBus.dialog_requested.connect(func(_l): _blocked += 1)
	EventBus.dialog_finished.connect(func(): _blocked = maxi(_blocked - 1, 0))
	EventBus.reward_requested.connect(func(_r): _blocked += 1)
	EventBus.reward_closed.connect(func(_i): _blocked = maxi(_blocked - 1, 0))
	EventBus.modal_opened.connect(func(id): if id != MODAL: _blocked += 1)
	EventBus.modal_closed.connect(func(id): if id != MODAL: _blocked = maxi(_blocked - 1, 0))
	EventBus.day_started.connect(func(_d): close())
	GameState.inventory.changed.connect(_canvas.queue_redraw)

func is_open() -> bool:
	return _open

func can_open() -> bool:
	return not _open and _blocked == 0 and not GameClock.day_over

func open(which: StringName) -> void:
	if _open or _blocked > 0:
		return
	mode = which
	cursor = 0
	message = ""
	memory_page = 0
	_page_clock = 0.0
	_open = true
	_shown_at = Time.get_ticks_msec()
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)
	_canvas.queue_redraw()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	GameClock.release_hold(HOLD)
	EventBus.modal_closed.emit(MODAL)

func _unhandled_input(event: InputEvent) -> void:
	if _open:
		get_viewport().set_input_as_handled()
		if not event.is_pressed() or event.is_echo() or Time.get_ticks_msec() - _shown_at < 150:
			return
		if mode == &"desenhos" and event is InputEventKey and event.keycode == KEY_ESCAPE:
			mode = &"caderno"           # da galeria volta para o caderno
			_canvas.queue_redraw()
		elif event.is_action_pressed("abrir_mochila") or event.is_action_pressed("abrir_caderno") \
				or (event is InputEventKey and event.keycode == KEY_ESCAPE):
			close()
		elif mode == &"desenhos":
			if event.is_action_pressed("move_right") or event.is_action_pressed("move_down"):
				turn_drawing(1)
			elif event.is_action_pressed("move_left") or event.is_action_pressed("move_up"):
				turn_drawing(-1)
		elif mode == &"mochila":
			if event.is_action_pressed("move_up"):
				move(-1)
			elif event.is_action_pressed("move_down"):
				move(1)
			elif event.is_action_pressed("interact"):
				use_selected()
		elif mode == &"caderno":
			if event is InputEventKey and event.keycode == KEY_V:
				open_gallery()
			elif event.is_action_pressed("interact"):
				_open_album()
			elif event.is_action_pressed("move_down") or event.is_action_pressed("move_right"):
				turn_memory_page(1)
			elif event.is_action_pressed("move_up") or event.is_action_pressed("move_left"):
				turn_memory_page(-1)
		return
	if event.is_action_pressed("abrir_mochila") and can_open():
		get_viewport().set_input_as_handled()
		open(&"mochila")
	elif event.is_action_pressed("abrir_caderno") and can_open():
		get_viewport().set_input_as_handled()
		open(&"caderno")

var _eating := false

## Já gastou o item (energia, bônus e lembrança estão feitos). Fecha a mochila para dar para ver o gesto,
## toca o gesto e volta à mochila no mesmo item (ou ao álbum, se o chiclete trouxe um pacote).
func _eat_then_return(id: StringName, album_pack: bool) -> void:
	var animator := get_parent().get_node_or_null("SnackAnimator") as SnackAnimator
	var keep_message := message
	var keep_cursor := cursor
	_eating = true
	close()
	if animator != null:
		await animator.play(id)
	_eating = false
	if album_pack:
		_open_album(true)
		return
	if can_open():
		open(&"mochila")
		cursor = clampi(keep_cursor, 0, maxi(entries().size() - 1, 0))
		message = keep_message
		_canvas.queue_redraw()

## Fecha o caderno/mochila e abre o álbum (capa, ou direto abrindo o pacote que acabou de vir).
func _open_album(with_pack: bool = false) -> void:
	var album := get_parent().get_node_or_null("AlbumScreen") as AlbumScreen
	if album == null:
		return
	close()
	if with_pack:
		album.open_with_new_pack()
	else:
		album.open()

func turn_memory_page(step: int) -> void:
	memory_page = posmod(memory_page + step, memory_pages())
	_canvas.queue_redraw()

func entries() -> Array:
	return GameState.inventory.items().keys()

func move(step: int) -> void:
	var n := entries().size()
	if n > 0:
		cursor = posmod(cursor + step, n)
	message = ""
	_canvas.queue_redraw()

## Usa o item selecionado (se for de comer): energia, bônus e lembrança.
func use_selected() -> void:
	if _eating:
		return                       # o gesto de comer está tocando: nada de gastar outro item
	_page_clock = 0.0
	var list := entries()
	if cursor < 0 or cursor >= list.size():
		return
	var id: StringName = list[cursor]
	var data := ItemDB.find(id)
	if not Consumables.can_use(id):
		message = "%s: é pra guardar." % (data.display_name if data else str(id))
		_canvas.queue_redraw()
		return
	var res := Consumables.use(id, GameState.inventory, GameState.energy, BALANCE)
	if res["ok"]:
		message = "%s: +%d de energia." % [data.display_name, int(round(res["energy"]))]
		var album_pack := false
		if res["bonus"] != &"":
			message += " Ganhou: %s!" % ItemDB.find(res["bonus"]).display_name
			album_pack = res["bonus"] == &"figurinha" and GameSettings.album_auto_open
		cursor = clampi(cursor, 0, maxi(entries().size() - 1, 0))
		if GameSettings.snack_animations and SnackAnimator.gesture_for(id) != &"":
			_eat_then_return(id, album_pack)           # a criança come na tela (a mochila espera fechada)
			return
		if album_pack:
			_open_album(true)          # o pacote abre na hora, com a animação do álbum
			return
	else:
		message = "Não deu: %s." % res["reason"]
	_canvas.queue_redraw()

# --- desenho ---

func _text(t: String, at: Vector2, color: Color, size: int = 12, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	_canvas.draw_string(FONT, at + Vector2(0, 10), t, align, width, size, color)

func _draw_screen() -> void:
	_canvas.draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.6))
	if mode == &"mochila":
		_draw_backpack()
	elif mode == &"desenhos":
		_draw_gallery()
	else:
		_draw_notebook()

## Quebra `text` em linhas que cabem em `width` px (fonte Varanda, tamanho 12).
static func wrap_text(text: String, width: float) -> Array[String]:
	var lines: Array[String] = []
	var current := ""
	for word in text.split(" "):
		var attempt := word if current == "" else current + " " + word
		if FONT.get_string_size(attempt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= width or current == "":
			current = attempt
		else:
			lines.append(current)
			current = word
	if current != "":
		lines.append(current)
	return lines

## A mensagem da mochila em páginas de uma linha (cabe no rodapé de 288 px); troca a cada 1,6 s.
func message_pages() -> Array[String]:
	return wrap_text(message, FOOTER_WIDTH)

func current_message() -> String:
	var pages := message_pages()
	return "" if pages.is_empty() else pages[int(_page_clock / PAGE_SECONDS) % pages.size()]

## As lembranças em páginas: cada registro quebra pela largura real (`width` px) e vai inteiro para a
## página seguinte quando faltam linhas. Devolve páginas de registros; registro = lista de linhas.
static func paginate_memories(titles: Array[String], width: float = NOTE_WIDTH, max_lines: int = NOTE_LINES) -> Array:
	var pages: Array = []
	var page: Array = []
	var used := 0
	for title in titles:
		var lines := wrap_text(title, width)
		if used > 0 and used + lines.size() > max_lines:
			pages.append(page)
			page = []
			used = 0
		page.append(lines)
		used += lines.size()
	if not page.is_empty():
		pages.append(page)
	return pages

func memory_pages() -> int:
	return maxi(1, paginate_memories(Memories.unlocked(GameState.notebook_events)).size())

func _process(delta: float) -> void:
	if _open and message != "":
		var before := int(_page_clock / PAGE_SECONDS)
		_page_clock += delta
		if int(_page_clock / PAGE_SECONDS) != before and message_pages().size() > 1:
			_canvas.queue_redraw()

func _draw_backpack() -> void:
	_canvas.draw_texture(TEX_BACKPACK, Vector2(22, 62))
	_canvas.draw_rect(Rect2(150, 22, 308, 232), Color("20334B"))
	_canvas.draw_rect(Rect2(150, 22, 308, 232), COLOR_DARK, false, 1.0)
	_canvas.draw_rect(Rect2(152, 24, 304, 228), Color("F6B94F"), false, 1.0)
	_text("Mochila", Vector2(162, 30), COLOR_GOLD, 24)
	# a carteira à esquerda e o troco da vó à direita, sem ultrapassar a borda do painel (x 446)
	_text("Carteira: %s" % Money.format(Money.wallet_value(GameState.inventory)), Vector2(162, 56), COLOR_SOFT, 12)
	var change := Money.change_value(GameState.inventory)
	if change > 0:
		_text("Troco da vó: %s" % Money.format(change), Vector2(0, 56), Color("FA9470"), 12, RIGHT_EDGE, HORIZONTAL_ALIGNMENT_RIGHT)
	var list := entries()
	if list.is_empty():
		_text("Vazia por enquanto.", Vector2(162, 90), COLOR_TEXT)
	for i in list.size():
		var id: StringName = list[i]
		var data := ItemDB.find(id)
		var y := ROW_Y + i * ROW_STEP
		if i == cursor:
			_canvas.draw_rect(Rect2(158, y - 1, 292, 14), Color("236D80"))
		if data != null and data.icon != null:
			_canvas.draw_texture_rect(data.icon, Rect2(162, y - 1, 12, 12), false)
		_text(data.display_name if data != null else str(id), Vector2(180, y), COLOR_TEXT)
		_text("x%d" % GameState.inventory.count(id), Vector2(0, y), COLOR_SOFT, 12, RIGHT_EDGE, HORIZONTAL_ALIGNMENT_RIGHT)
		if data != null and Consumables.can_use(id):
			_text("comer", Vector2(0, y), COLOR_GOLD, 12, 390.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var footer := current_message()
	if footer != "":
		var pages := message_pages().size()
		_text(footer if pages == 1 else "%s (%d/%d)" % [footer, int(_page_clock / PAGE_SECONDS) % pages + 1, pages], Vector2(162, FOOTER_Y), COLOR_GOLD)
	else:
		_text("[E] Usar   [Esc] Fechar", Vector2(162, FOOTER_Y), COLOR_SOFT)

func _keycap(label: String, at: Vector2) -> float:
	var w := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8.0
	_canvas.draw_rect(Rect2(at, Vector2(w, 15)), COLOR_GOLD)
	_canvas.draw_rect(Rect2(at, Vector2(w, 15)), COLOR_DARK, false, 1.0)
	_canvas.draw_string(FONT, at + Vector2(4, 11), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_DARK)
	return w

func _draw_notebook() -> void:
	_canvas.draw_texture(TEX_NOTEBOOK_OPEN, Vector2(16, 9))
	_canvas.draw_texture(TEX_NOTEBOOK_FOOTER, Vector2(16, 232))
	_text("Minhas férias", Vector2(42, 26), COLOR_TEXT)
	_text("Minha coleção", Vector2(262, 26), COLOR_TEXT)
	var memories := Memories.unlocked(GameState.notebook_events)
	var pages := paginate_memories(memories)
	if pages.is_empty():
		_text("Nada aqui ainda.", Vector2(NOTE_X, NOTE_TOP), INK)
		_text("As férias estão só começando.", Vector2(NOTE_X, NOTE_TOP + NOTE_STEP), INK)
	else:
		memory_page = clampi(memory_page, 0, pages.size() - 1)
		var line := 0
		for entry in pages[memory_page]:
			_star(Vector2(33.0 + 5.0, NOTE_TOP + line * NOTE_STEP + 6.0))
			for part in entry:
				_text(part, Vector2(NOTE_X, NOTE_TOP + line * NOTE_STEP), INK)
				line += 1
	# a coleção, na página da direita: rótulo à esquerda (x 270) e valor à direita (x 446), em vinho
	var rows: Array = [["Álbum", "%d de %d" % [GameState.album.total_pasted(), StickerAlbum.COUNT]]]
	for pair in COLLECTION:
		rows.append([pair[1], str(GameState.inventory.count(pair[0]))])
	rows.append(["Cartões", "%d de %d" % [GameState.phone.count_discovered(), PhoneCards.COUNT]])
	rows.append(["Desenhos", str(GameState.drawings.count())])
	for k in rows.size():
		var y := NOTE_TOP + k * NOTE_STEP
		_text(rows[k][0], Vector2(COLLECTION_X, y), INK)
		_text(rows[k][1], Vector2(0, y), WINE, 12, 446.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if &"natal_arvore" in GameState.notebook_events:
		_canvas.draw_texture(TEX_STICKER, Vector2(COLLECTION_X, 168))
		_text("Natal de 2005", Vector2(COLLECTION_X + 38, 176), WINE)
	# o rodapé: Setas e página (se houver mais de uma), E Álbum e Esc Fechar
	var count := maxi(1, pages.size())
	if count > 1:
		var w := _keycap("Setas", Vector2(30, 237))
		_text("Página %d de %d" % [memory_page + 1, count], Vector2(30 + w + 8, 237), COLOR_TEXT)
	var v_w := _keycap("V", Vector2(212, 237))
	_text("Desenhos", Vector2(212 + v_w + 5, 237), COLOR_TEXT)
	var e_w := _keycap("E", Vector2(296, 237))
	_text("Álbum", Vector2(296 + e_w + 5, 237), COLOR_TEXT)
	var esc_w := _keycap("Esc", Vector2(373, 237))
	_text("Fechar", Vector2(373 + esc_w + 5, 237), COLOR_TEXT)

# --- galeria de desenhos (V no caderno) ---

var drawing_page := 0

func open_gallery() -> void:
	drawing_page = maxi(GameState.drawings.count() - 1, 0)      # começa no mais recente
	mode = &"desenhos"
	_canvas.queue_redraw()

func turn_drawing(step: int) -> void:
	var n := GameState.drawings.count()
	if n > 0:
		drawing_page = posmod(drawing_page + step, n)
	_canvas.queue_redraw()

func _draw_gallery() -> void:
	_canvas.draw_texture(TEX_NOTEBOOK_OPEN, Vector2(16, 9))
	_canvas.draw_texture(TEX_NOTEBOOK_FOOTER, Vector2(16, 232))
	_text("Meus desenhos", Vector2(42, 26), COLOR_TEXT)
	var book := GameState.drawings
	if book.count() == 0:
		_text("Ainda não há desenhos.", Vector2(NOTE_X, NOTE_TOP), INK)
		_text("Sente na escrivaninha do quarto e desenhe!", Vector2(NOTE_X, NOTE_TOP + NOTE_STEP), INK)
	else:
		drawing_page = clampi(drawing_page, 0, book.count() - 1)
		var page: Dictionary = book.pages[drawing_page]
		var tex := ImageTexture.create_from_image(page["image"])
		_canvas.draw_rect(Rect2(45, 45, 212 + 8, 122 + 8), Color("FFF9EA"))
		_canvas.draw_texture(tex, Vector2(49, 49))
		_text("%s — %d de %d" % [DrawingBook.TARGET_NAMES[page["target"]], drawing_page + 1, book.count()], Vector2(49, 180), INK)
		_text("Na coleção: %d" % book.count_for(&"colecao"), Vector2(284, 60), INK)
		_text("Dadas à mãe: %d" % book.count_for(&"mae"), Vector2(284, 75), INK)
		_text("Dadas à vó: %d" % book.count_for(&"avo"), Vector2(284, 90), INK)
	if book.count() > 1:
		var w := _keycap("Setas", Vector2(30, 237))
		_text("Próximo desenho", Vector2(30 + w + 8, 237), COLOR_TEXT)
	var esc_w := _keycap("Esc", Vector2(373, 237))
	_text("Caderno", Vector2(373 + esc_w + 5, 237), COLOR_TEXT)

## A estrela de pixels do começo de cada lembrança.
func _star(c: Vector2) -> void:
	_canvas.draw_rect(Rect2(c.x - 1, c.y - 5, 3, 11), COLOR_DARK)
	_canvas.draw_rect(Rect2(c.x - 5, c.y - 1, 11, 3), COLOR_DARK)
	_canvas.draw_rect(Rect2(c.x, c.y - 4, 1, 9), Color("F6B94F"))
	_canvas.draw_rect(Rect2(c.x - 4, c.y, 9, 1), Color("F6B94F"))
	_canvas.draw_rect(Rect2(c.x - 1, c.y - 1, 3, 3), Color("F6B94F"))

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
