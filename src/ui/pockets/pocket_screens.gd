class_name PocketScreens
extends CanvasLayer
## A mochila (tecla B) e o caderno de férias (tecla N). A mochila é o inventário único: lista os
## itens, mostra a carteira da criança (as moedas dela; o troco da vó fica à parte) e deixa usar
## doces, picolé e frutas (energia). O caderno mostra só as lembranças já vividas e a coleção.
## Esc/B/N fecham. O relógio fica retido enquanto aberto.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_BACKPACK: Texture2D = preload("res://assets/ui/bolso/ui_mochila_sol.png")
const TEX_NOTEBOOK: Texture2D = preload("res://assets/ui/bolso/ui_caderno_ferias.png")
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const HOLD := &"pockets"
const MODAL := &"pockets"
const COLOR_TEXT := Color("FFF9EA")
const COLOR_DARK := Color("38212B")
const COLOR_GOLD := Color("FFDA7B")
const COLOR_SOFT := Color("97DDD1")
const COLLECTION := [[&"figurinha", "Pacotes de figurinha"], [&"disco", "Discos"], [&"gude", "Gudes"], [&"pedra", "Pedras"]]

## "mochila" ou "caderno".
var mode: StringName = &"mochila"
var cursor := 0
var message := ""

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
		if event.is_action_pressed("abrir_mochila") or event.is_action_pressed("abrir_caderno") \
				or (event is InputEventKey and event.keycode == KEY_ESCAPE):
			close()
		elif mode == &"mochila":
			if event.is_action_pressed("move_up"):
				move(-1)
			elif event.is_action_pressed("move_down"):
				move(1)
			elif event.is_action_pressed("interact"):
				use_selected()
		elif mode == &"caderno" and event.is_action_pressed("interact"):
			_open_album()
		return
	if event.is_action_pressed("abrir_mochila") and can_open():
		get_viewport().set_input_as_handled()
		open(&"mochila")
	elif event.is_action_pressed("abrir_caderno") and can_open():
		get_viewport().set_input_as_handled()
		open(&"caderno")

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
		if res["bonus"] != &"":
			message += " Ganhou: %s!" % ItemDB.find(res["bonus"]).display_name
			if res["bonus"] == &"figurinha" and GameSettings.album_auto_open:
				_open_album(true)      # o pacote abre na hora, com a animação do álbum
				return
		cursor = clampi(cursor, 0, maxi(entries().size() - 1, 0))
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
	else:
		_draw_notebook()

func _draw_backpack() -> void:
	_canvas.draw_texture(TEX_BACKPACK, Vector2(22, 62))
	_canvas.draw_rect(Rect2(150, 22, 308, 232), Color("20334B"))
	_canvas.draw_rect(Rect2(150, 22, 308, 232), COLOR_DARK, false, 1.0)
	_canvas.draw_rect(Rect2(152, 24, 304, 228), Color("F6B94F"), false, 1.0)
	_text("Mochila", Vector2(162, 30), COLOR_GOLD, 24)
	_text("Carteira: %s" % Money.format(Money.wallet_value(GameState.inventory)), Vector2(162, 56), COLOR_SOFT, 12)
	var change := Money.change_value(GameState.inventory)
	if change > 0:
		_text("Troco da vó: %s (não é seu!)" % Money.format(change), Vector2(300, 56), Color("FA9470"), 12)
	var list := entries()
	if list.is_empty():
		_text("Vazia por enquanto.", Vector2(162, 90), COLOR_TEXT)
	for i in list.size():
		var id: StringName = list[i]
		var data := ItemDB.find(id)
		var y := 76.0 + i * 14.0
		if i == cursor:
			_canvas.draw_rect(Rect2(158, y - 1, 292, 14), Color("236D80"))
		if data != null and data.icon != null:
			_canvas.draw_texture_rect(data.icon, Rect2(162, y - 1, 12, 12), false)
		_text(data.display_name if data != null else str(id), Vector2(180, y), COLOR_TEXT)
		_text("x%d" % GameState.inventory.count(id), Vector2(0, y), COLOR_SOFT, 12, 440.0, HORIZONTAL_ALIGNMENT_RIGHT)
		if data != null and Consumables.can_use(id):
			_text("comer", Vector2(0, y), COLOR_GOLD, 12, 390.0, HORIZONTAL_ALIGNMENT_RIGHT)
	_text(message if message != "" else "[E] Usar   [Esc] Fechar", Vector2(162, 238), COLOR_GOLD if message != "" else COLOR_SOFT)

func _draw_notebook() -> void:
	_canvas.draw_texture(TEX_NOTEBOOK, Vector2(23, 20))
	_text("Caderno de férias", Vector2(50, 34), COLOR_DARK, 24)
	var memories := Memories.unlocked(GameState.notebook_events)
	if memories.is_empty():
		_text("Nada aqui ainda. As férias estão só começando.", Vector2(50, 72), COLOR_DARK)
	for i in memories.size():
		_text("• " + memories[i], Vector2(50, 68.0 + i * 14.0), COLOR_DARK)
	_text("Coleção", Vector2(250, 34), COLOR_DARK, 24)
	var y := 72.0
	for pair in COLLECTION:
		var n := GameState.inventory.count(pair[0])
		_text("%s: %d" % [pair[1], n], Vector2(250, y), COLOR_DARK)
		y += 14.0
	_text("Álbum: %d de %d coladas" % [GameState.album.total_pasted(), StickerAlbum.COUNT], Vector2(250, y), COLOR_DARK)
	y += 14.0
	_text("Cartões telefônicos: %d de %d" % [GameState.phone.count_discovered(), PhoneCards.COUNT], Vector2(250, y), COLOR_DARK)
	_text("[E] Álbum   [Esc] Fechar", Vector2(0, 232), COLOR_DARK, 12, 440.0, HORIZONTAL_ALIGNMENT_RIGHT)

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
