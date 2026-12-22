class_name ShoppingListView
extends CanvasLayer
## Ler a lista da vó a qualquer hora (tecla L) enquanto ela estiver no inventário.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_LISTA: Texture2D = preload("res://assets/ui/compras/ui_lista_vo.png")
const TEX_PAPEL: Texture2D = preload("res://assets/ui/compras/ui_papel.png")
const HOLD := &"lista"
const MODAL := &"lista"

var _open := false
var _blocked := 0       # diálogos, recompensas e outras telas abertas
var _shown_at := 0
var _sheet: OrderSheet
var _mother_sheet: ChristmasListSheet
var _toggle := 0

func _ready() -> void:
	layer = 5
	visible = false
	_build()
	EventBus.dialog_requested.connect(func(_l): _blocked += 1)
	EventBus.dialog_finished.connect(func(): _blocked = maxi(_blocked - 1, 0))
	EventBus.reward_requested.connect(func(_r): _blocked += 1)
	EventBus.reward_closed.connect(func(_i): _blocked = maxi(_blocked - 1, 0))
	EventBus.modal_opened.connect(func(id): if id != MODAL: _blocked += 1)
	EventBus.modal_closed.connect(func(id): if id != MODAL: _blocked = maxi(_blocked - 1, 0))
	EventBus.day_started.connect(func(_d): close())

func is_open() -> bool:
	return _open

func can_open() -> bool:
	return not _open and _blocked == 0 and not GameClock.day_over \
			and (GameState.inventory.has(ShoppingMission.LIST_ITEM) or GameState.inventory.has(ChristmasShopping.LIST_ITEM))

func open() -> void:
	if not can_open():
		return
	_open = true
	_shown_at = Time.get_ticks_msec()
	var has_avo := GameState.inventory.has(ShoppingMission.LIST_ITEM)
	var has_mae := GameState.inventory.has(ChristmasShopping.LIST_ITEM)
	var mother := has_mae and (not has_avo or _toggle % 2 == 1)       # com as duas listas, cada L mostra uma
	_toggle += 1
	_sheet.visible = not mother
	_mother_sheet.visible = mother
	_mother_sheet.queue_redraw()
	if not mother:
		_sheet.show_order(GameState.shopping.order)          # a lista de hoje
	visible = true
	GameClock.hold(HOLD)
	EventBus.modal_opened.emit(MODAL)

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
		if Time.get_ticks_msec() - _shown_at < 150:
			return
		if event.is_action_pressed("ver_lista") or event.is_action_pressed("interact") \
				or (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
			close()
	elif event.is_action_pressed("ver_lista") and can_open():
		get_viewport().set_input_as_handled()
		open()

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.1, 0.55)
	dim.size = Vector2(480, 270)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_sheet = OrderSheet.new()
	_sheet.position = Vector2(148, 40)
	add_child(_sheet)
	_mother_sheet = ChristmasListSheet.new()
	_mother_sheet.position = Vector2(129, 17)
	_mother_sheet.visible = false
	add_child(_mother_sheet)
	var hint := Label.new()
	hint.text = "[L] Fechar"
	hint.position = Vector2(0, 228)
	hint.size = Vector2(480, 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_override("font", FONT)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("97DDD1"))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)

## Saiu da árvore no meio de uma cena: não deixa o relógio retido para sempre.
func _exit_tree() -> void:
	GameClock.release_hold(HOLD)
