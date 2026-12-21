class_name Hud
extends CanvasLayer
## HUD: relógio, paciência da mãe, inventário e o prompt "E: <ação>".

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const COLOR_OK := Color(0.45, 0.8, 0.4)
const COLOR_WARN := Color(0.95, 0.75, 0.25)
const COLOR_LOW := Color(0.9, 0.3, 0.3)

@onready var prompt: Label = $Prompt
@onready var clock_label: Label = $Clock
@onready var patience_bar: ProgressBar = $PatienceBox/Bar
@onready var inventory_bar: HBoxContainer = $InventoryBar
@onready var quest_label: Label = $QuestLabel
@onready var call_banner: Label = $CallBanner
@onready var summons_label: Label = $SummonsLabel

var _target: Interactable
var _dialog_open := false
var _banner_id := 0

func _ready() -> void:
	EventBus.interaction_target_changed.connect(_on_target_changed)
	EventBus.dialog_requested.connect(func(_l): _set_dialog_open(true))
	EventBus.dialog_finished.connect(func(): _set_dialog_open(false))
	EventBus.reward_requested.connect(func(_r): _set_dialog_open(true))
	EventBus.reward_closed.connect(func(_id): _set_dialog_open(false))
	EventBus.modal_opened.connect(func(_id): _set_dialog_open(true))
	EventBus.modal_closed.connect(func(_id): _set_dialog_open(false))
	EventBus.time_changed.connect(_on_time_changed)
	EventBus.mother_called.connect(_on_mother_called)
	EventBus.summons_started.connect(_on_summons_started)
	EventBus.summons_ended.connect(_on_summons_ended)
	EventBus.day_started.connect(func(_d): call_banner.visible = false; summons_label.visible = false; _on_time_changed(GameClock.model.whole_minutes()))
	GameState.patience.changed.connect(_on_patience_changed)
	GameState.inventory.changed.connect(_rebuild_inventory)
	GameState.inventory.changed.connect(_update_quest)
	GameState.chinelo.state_changed.connect(func(_s): _update_quest())
	GameState.shopping.state_changed.connect(func(_s): _update_quest())
	GameState.morning.changed.connect(_update_quest)
	GameState.chore.state_changed.connect(func(_s): _update_quest(); _update_prompt())
	GameState.inventory.changed.connect(_update_prompt)
	GameState.chinelo.state_changed.connect(func(_s): _update_prompt())
	patience_bar.max_value = GameState.patience.max_value
	_on_time_changed(GameClock.model.whole_minutes())
	_on_patience_changed(GameState.patience.value, 0.0, &"")
	_rebuild_inventory()
	_update_quest()
	_update_prompt()

func _on_target_changed(target: Interactable) -> void:
	_target = target
	_update_prompt()

func _set_dialog_open(value: bool) -> void:
	_dialog_open = value
	_update_prompt()

func _update_prompt() -> void:
	var show_prompt := _target != null and is_instance_valid(_target) and not _dialog_open
	prompt.visible = show_prompt
	if show_prompt:
		prompt.text = "E: %s" % _target.get_prompt()

func _update_quest() -> void:
	var objectives := ObjectiveList.active(GameState.chinelo, GameState.chore, GameState.inventory, GameState.shopping, GameState.morning)
	quest_label.visible = not objectives.is_empty()
	quest_label.text = ObjectiveList.as_text(objectives)

func _on_time_changed(minutes: int) -> void:
	clock_label.text = "Dia %d  %s" % [GameState.day, ClockModel.format_minutes(minutes)]

func _on_patience_changed(value: float, _delta: float, _reason: StringName) -> void:
	patience_bar.value = value
	var fill := patience_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		if value <= BALANCE.patience_low_threshold:
			fill.bg_color = COLOR_LOW
		elif value <= BALANCE.patience_warn_threshold:
			fill.bg_color = COLOR_WARN
		else:
			fill.bg_color = COLOR_OK

func _rebuild_inventory() -> void:
	for child in inventory_bar.get_children():
		child.queue_free()
		inventory_bar.remove_child(child)
	var stacks := GameState.inventory.items()
	var ids := stacks.keys()
	for i in GameState.inventory.capacity:
		inventory_bar.add_child(_make_slot(ids[i] if i < ids.size() else &"", stacks))

func _make_slot(item_id: StringName, stacks: Dictionary) -> Control:
	var slot := Panel.new()
	slot.custom_minimum_size = Vector2(22, 22)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.09, 0.18, 0.85)
	style.set_border_width_all(1)
	style.border_color = Color(0.95, 0.75, 0.45, 0.8)
	slot.add_theme_stylebox_override("panel", style)
	if item_id != &"":
		var data := ItemDB.find(item_id)
		var icon: Control
		if data != null and data.icon != null:
			var art := TextureRect.new()
			art.texture = data.icon
			art.position = Vector2(3, 3)
			art.size = Vector2(16, 16)
			art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon = art
		else:
			var square := ColorRect.new()
			square.color = data.color if data else Color.MAGENTA
			square.position = Vector2(5, 5)
			square.size = Vector2(12, 12)
			icon = square
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		var qty: int = stacks[item_id]
		if qty > 1:
			var label := Label.new()
			label.text = str(qty)
			label.position = Vector2(12, 8)
			label.add_theme_font_size_override("font_size", 10)
			label.add_theme_constant_override("outline_size", 3)
			label.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.15))
			slot.add_child(label)
	return slot

func _process(_delta: float) -> void:
	if summons_label.visible:
		summons_label.text = "A mãe está chamando! %ds" % ceili(GameState.summons.remaining)

func _on_mother_called(reason: StringName) -> void:
	# Texto provisório.
	_show_banner("Mãe: \"Eu tô ficando sem paciência com você!\"" if reason == &"patience" \
			else "Mãe: \"Já tá escurecendo, hein! Daqui a pouco é pra entrar!\"")

func _on_summons_started(_window: float) -> void:
	summons_label.visible = true
	_show_banner("Mãe: \"Vem cá um minutinho!\"")

func _on_summons_ended(obeyed: bool) -> void:
	summons_label.visible = false
	if not obeyed:
		_show_banner("Mãe: \"Eu chamei três vezes! Depois não reclama.\"")

func _show_banner(text: String) -> void:
	call_banner.text = text
	call_banner.visible = true
	_banner_id += 1
	var id := _banner_id
	await get_tree().create_timer(5.0).timeout
	if id == _banner_id and is_instance_valid(call_banner):
		call_banner.visible = false
