class_name VendorScreen
extends CanvasLayer
## Compra de picolé com o sorveteiro (arte do PR #42). Só dinheiro da criança (a carteira), jamais a
## nota ou o troco da vó. Mostra preço, saldo e quanto falta. A compra é uma operação única (debita
## e entrega o picolé juntos, ou nada muda) e a tela fecha ao comprar, então apertar duas vezes não
## cobra de novo. Enquanto está aberta o relógio fica retido: o carrinho para e retoma ao fechar.

signal closed(bought: bool)

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const ART: Texture2D = preload("res://assets/ui/sorveteiro/ui_sorveteiro_venda.png")
const HOLD := &"vendor"
const MODAL := &"vendor"
const ITEM := &"picole"
const OPTIONS: Array[String] = ["Comprar picolé", "Sair"]

var cursor := 0
var message := ""
var bought := false
## O que está à venda agora: [{id, name}]. O sorveteiro vende só o picolé (com a arte dele); a Venda Sol
## mostra uma lista de guloseimas e dá para comprar várias, gastando as moedas da criança.
var entries: Array[Dictionary] = [{"id": &"picole", "name": "Picolé de limão"}]
var counter_title := ""      # "" = a tela do sorveteiro; senão, o título da lista (ex.: "Venda Sol")

var _open := false
var _shown_at := 0
var _canvas: Control

## Preço (centavos) do cadastro da Venda Sol (ShoppingCart).
static func price() -> int:
	return ShoppingCart.price_of(ITEM)

## Tenta comprar: devolve {ok, missing, reason}. Atômico: se algo falha, nada muda.
static func buy(inventory: Inventory) -> Dictionary:
	return buy_item(inventory, ITEM)

static func buy_item(inventory: Inventory, item_id: StringName) -> Dictionary:
	var cost := ShoppingCart.price_of(item_id)
	var wallet := Money.wallet_value(inventory)
	if wallet < cost:
		return {"ok": false, "missing": cost - wallet, "reason": "faltam"}
	var snapshot := inventory.items()
	if not Money.spend_wallet(inventory, cost) or not inventory.add(item_id):
		inventory.clear()                         # desfaz: volta exatamente como estava
		for id in snapshot:
			inventory.add(id, snapshot[id])
		return {"ok": false, "missing": 0, "reason": "mochila cheia"}
	return {"ok": true, "missing": 0, "reason": ""}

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

## Abre a lista de guloseimas do balcão da Venda Sol (compras voluntárias, sem missão).
func open_counter(list: Array[Dictionary], title: String) -> void:
	entries = list
	counter_title = title
	open()

func open() -> void:
	if _open:
		return
	if counter_title == "" and entries.size() != 1:
		entries = [{"id": &"picole", "name": "Picolé de limão"}]
	cursor = 0
	message = ""
	bought = false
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
	closed.emit(bought)

func confirm() -> void:
	if not _open or bought:
		return
	if cursor >= entries.size():
		close()
		return
	var entry: Dictionary = entries[cursor]
	var res := buy_item(GameState.inventory, entry["id"])
	if res["ok"] and counter_title != "":
		EventBus.sfx_requested.emit(&"sfx_compra")
		message = "Comprou: %s (%s)." % [entry["name"], Money.format(ShoppingCart.price_of(entry["id"]))]
	elif res["ok"]:
		bought = true
		EventBus.sfx_requested.emit(&"sfx_compra")
		close()
		EventBus.dialog_requested.emit(PackedStringArray(["\"Aqui está seu picolé de limão. Geladinho!\"",
				"Você comprou um picolé por %s. Tá na mochila (B)." % Money.format(price())]))
	elif res["reason"] == "faltam":
		message = "Faltam %s." % Money.format(res["missing"])
	else:
		message = "Sua mochila está cheia."
	_canvas.queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("move_up"):
		cursor = posmod(cursor - 1, entries.size() + 1)
		message = ""
	elif event.is_action_pressed("move_down"):
		cursor = posmod(cursor + 1, entries.size() + 1)
		message = ""
	elif event.is_action_pressed("interact"):
		if Time.get_ticks_msec() - _shown_at >= 200:
			confirm()
	elif event is InputEventKey and event.keycode == KEY_ESCAPE:
		close()
	_canvas.queue_redraw()

func _draw_screen() -> void:
	_canvas.draw_rect(Rect2(0, 0, 480, 270), Color(0.05, 0.03, 0.1, 0.45))
	var wallet := Money.wallet_value(GameState.inventory)
	if counter_title == "":
		_canvas.draw_texture(ART, Vector2(80, 52))
		_canvas.draw_rect(Rect2(80, 146, 320, 106), Color("20334B"))
		_canvas.draw_rect(Rect2(80, 146, 320, 106), Color("38212B"), false, 1.0)
		_text("Seu saldo: %s" % Money.format(wallet), Vector2(90, 152), Color("FFF9EA"))
		var label := "%s  %s" % ["Comprar picolé", Money.format(price())]
		_text(("> " if cursor == 0 else "  ") + label, Vector2(90, 172), Color("FFDA7B") if cursor == 0 else Color("FFF9EA"))
		_text(("> " if cursor == 1 else "  ") + "Sair", Vector2(90, 188), Color("FFDA7B") if cursor == 1 else Color("FFF9EA"))
		_text(message if message != "" else "[Setas] Escolher   [E] Confirmar   [Esc] Sair", Vector2(90, 208 if message != "" else 232), Color("FA9470") if message != "" else Color("97DDD1"))
		return
	# balcão da Venda Sol: lista de guloseimas
	_canvas.draw_rect(Rect2(90, 30, 300, 210), Color("20334B"))
	_canvas.draw_rect(Rect2(90, 30, 300, 210), Color("38212B"), false, 1.0)
	_canvas.draw_rect(Rect2(92, 32, 296, 206), Color("F6B94F"), false, 1.0)
	_text(counter_title, Vector2(0, 38), Color("FFDA7B"), 24, 480.0, HORIZONTAL_ALIGNMENT_CENTER)
	_text("Seu saldo: %s" % Money.format(wallet), Vector2(104, 70), Color("97DDD1"))
	for i in entries.size():
		var e: Dictionary = entries[i]
		var y := 92.0 + i * 16.0
		var data := ItemDB.find(e["id"])
		if data != null and data.icon != null:
			_canvas.draw_texture_rect(data.icon, Rect2(104, y - 1, 12, 12), false)
		var mark := "> " if i == cursor else "  "
		_text(mark + e["name"], Vector2(122, y), Color("FFDA7B") if i == cursor else Color("FFF9EA"))
		_text(Money.format(ShoppingCart.price_of(e["id"])), Vector2(0, y), Color("FFF9EA"), 12, 370.0, HORIZONTAL_ALIGNMENT_RIGHT)
	var sair_y := 92.0 + entries.size() * 16.0
	_text(("> " if cursor == entries.size() else "  ") + "Sair", Vector2(122, sair_y), Color("FFDA7B") if cursor == entries.size() else Color("FFF9EA"))
	_text(message if message != "" else "[Setas] Escolher   [E] Comprar   [Esc] Sair", Vector2(104, 218), Color("FA9470") if message != "" else Color("97DDD1"))

func _text(t: String, at: Vector2, color: Color, size: int = 12, width: float = -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx != 0 or dy != 0:
				_canvas.draw_string(FONT, at + Vector2(dx, dy + 10), t, align, width, size, Color("38212B"))
	_canvas.draw_string(FONT, at + Vector2(0, 10), t, align, width, size, color)

func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
