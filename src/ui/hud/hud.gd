class_name Hud
extends CanvasLayer
## HUD: relógio, energia, paciência da mãe, cartão de missão, inventário e o prompt "E: <ação>".

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const COLOR_OK := Color(0.45, 0.8, 0.4)
const COLOR_WARN := Color(0.95, 0.75, 0.25)
const COLOR_LOW := Color(0.9, 0.3, 0.3)

@onready var prompt: Label = $Prompt
@onready var clock_label: Label = $Clock
@onready var patience_bar: ProgressBar = $PatienceBox/Bar
@onready var inventory_bar: HBoxContainer = $InventoryBar
@onready var quest_label: Label = $QuestLabel
const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_MISSION: Texture2D = preload("res://assets/ui/missoes/ui_missao.png")
const MISSION_AT := Vector2(7, 66)
## O cartão mostra a missão mais importante; M passa para as outras.
var mission_index := 0
var mission_card: TextureRect
var more_label: Label
var step_label: Label
## Títulos das outras missões (o cartão mostra só "J +N").
var other_titles: Array[String] = []
var patience_view: PatienceBar
var energy_bar: EnergyBar
## O recado da mãe (retrato, mensagem e segundos). Substitui os textos soltos antigos.
var call_card: CallCard

var _target: Interactable
var _dialog_open := false
## Nos interiores o cartão de missão desce 162 px (y 228): fica abaixo da sala e do quarto.
const INTERIOR_MISSION_SHIFT := Vector2(0, 162)
const CALL_HOLD := 5.0         # quanto tempo o recado sem prazo fica na tela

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
	EventBus.day_started.connect(func(_d): _hide_call(); _on_time_changed(GameClock.model.whole_minutes()))
	GameState.patience.changed.connect(_on_patience_changed)
	GameState.inventory.changed.connect(_rebuild_inventory)
	GameState.held_changed.connect(_rebuild_inventory)
	GameState.inventory.changed.connect(_update_quest)
	GameState.chinelo.state_changed.connect(func(_s): _update_quest())
	GameState.shopping.state_changed.connect(func(_s): _update_quest())
	GameState.morning.changed.connect(_update_quest)
	GameState.garden.changed.connect(_update_quest)
	GameState.chore.state_changed.connect(func(_s): _update_quest(); _update_prompt())
	GameState.inventory.changed.connect(_update_prompt)
	GameState.chinelo.state_changed.connect(func(_s): _update_prompt())
	_build_extras()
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
	_update_quest()           # o cartão de missão sai de cena durante diálogos, lojas e telas

func _update_prompt() -> void:
	var show_prompt := _target != null and is_instance_valid(_target) and not _dialog_open \
			and not GameState.sleeping and not GameClock.day_over
	prompt.visible = show_prompt
	if show_prompt:
		prompt.text = "E: %s" % _target.get_prompt()

## Cartão de missão (ui_missao 152×42) e barra de energia, criados por código.
func _build_extras() -> void:
	call_card = CallCard.new()
	add_child(call_card)
	EventBus.area_changed.connect(_on_area_changed)
	call_card.visibility_changed.connect(func(): inventory_bar.visible = not call_card.visible)
	energy_bar = EnergyBar.new()
	energy_bar.name = "EnergyBar"
	energy_bar.position = Vector2(7, 24)
	add_child(energy_bar)
	# a paciência da mãe fica logo abaixo, no mesmo padrão (a caixa antiga da direita sai de cena)
	$PatienceBox.visible = false
	patience_view = PatienceBar.new()
	patience_view.name = "PatienceView"
	patience_view.position = Vector2(7, 44)
	add_child(patience_view)
	mission_card = TextureRect.new()
	mission_card.name = "MissionCard"
	mission_card.texture = TEX_MISSION
	mission_card.position = MISSION_AT
	mission_card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mission_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mission_card)
	move_child(mission_card, quest_label.get_index())
	# o cartão tem uma linha no meio: o título fica em cima dela e o próximo passo embaixo
	_style_card_label(quest_label, MISSION_AT + Vector2(9, 1), Vector2(104, 13), 1)
	quest_label.max_lines_visible = 1
	step_label = Label.new()
	step_label.name = "StepLabel"
	add_child(step_label)
	_style_card_label(step_label, MISSION_AT + Vector2(9, 15), Vector2(138, 26), 2)
	step_label.lines_skipped = 1
	more_label = Label.new()
	more_label.name = "MoreLabel"
	add_child(more_label)
	_style_card_label(more_label, MISSION_AT + Vector2(112, 1), Vector2(36, 13), 1)
	more_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	more_label.add_theme_color_override("font_color", Color("236D80"))

func _style_card_label(label: Label, pos: Vector2, size: Vector2, lines: int) -> void:
	label.position = pos
	label.size = size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = lines
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("38212B"))
	label.add_theme_constant_override("outline_size", 0)
	label.add_theme_constant_override("line_spacing", -2)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ver_missoes") and not _dialog_open:
		mission_index += 1
		_update_quest()

## Mostra a missão em foco (título + próximo passo). As outras ficam resumidas embaixo; sem missão
## ativa o cartão some. Missões cumpridas saem da lista sozinhas (o estado muda, a lista muda).
func _update_quest() -> void:
	var objectives := ObjectiveList.active(GameState.chinelo, GameState.chore, GameState.inventory, GameState.shopping, GameState.morning, GameState.garden)
	quest_label.visible = not objectives.is_empty() and not _dialog_open
	if mission_card != null:
		mission_card.visible = quest_label.visible
		step_label.visible = quest_label.visible
		more_label.visible = quest_label.visible
	other_titles.clear()
	if objectives.is_empty():
		quest_label.text = ""
		if mission_card != null:
			step_label.text = ""
			more_label.text = ""
		mission_index = 0
		return
	mission_index = mission_index % objectives.size()
	var current: Dictionary = objectives[mission_index]
	quest_label.text = "%s\n%s" % [current["title"], current["step"]]      # título (1ª linha) e passo
	for i in objectives.size():
		if i != mission_index:
			other_titles.append(objectives[i]["title"])
	if mission_card != null:
		step_label.text = quest_label.text
		more_label.text = "" if other_titles.is_empty() else "J +%d" % other_titles.size()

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
	slot.custom_minimum_size = Vector2(18, 18)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.13, 0.09, 0.18, 0.85)
	style.set_border_width_all(1)
	style.border_color = Color(0.95, 0.75, 0.45, 0.8)
	if item_id != &"" and item_id == GameState.held_item:
		style.bg_color = Color(0.14, 0.43, 0.5, 0.95)             # o espaço escolhido (item na mão)
		style.set_border_width_all(2)
		style.border_color = Color("FFDA7B")
	slot.add_theme_stylebox_override("panel", style)
	if item_id != &"":
		var data := ItemDB.find(item_id)
		var icon: Control
		if data != null and data.icon != null:
			var art := TextureRect.new()
			art.texture = data.icon
			art.position = Vector2(1, 1)
			art.size = Vector2(16, 16)
			art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon = art
		else:
			var square := ColorRect.new()
			square.color = data.color if data else Color.MAGENTA
			square.position = Vector2(3, 3)
			square.size = Vector2(12, 12)
			icon = square
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		var qty: int = stacks[item_id]
		if qty > 1:
			var label := Label.new()
			label.text = str(qty)
			label.position = Vector2(8, 5)
			label.add_theme_font_size_override("font_size", 9)
			label.add_theme_constant_override("outline_size", 3)
			label.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.15))
			slot.add_child(label)
	return slot

func _process(_delta: float) -> void:
	if call_card != null and call_card.is_active() and GameState.summons.active:
		call_card.set_seconds(ceili(GameState.summons.remaining))

func _on_mother_called(reason: StringName) -> void:
	# Texto provisório.
	if reason == &"patience":
		_show_call("Eu tô ficando sem paciência com você!", -1, &"serio", CALL_HOLD)
	else:
		_show_call("Já tá escurecendo, hein! Daqui a pouco é pra entrar!", -1, &"normal", CALL_HOLD)

func _on_summons_started(_window: float) -> void:
	var reason: String = GameState.summons_reason.get("text", "Vem cá um minutinho!")
	_show_call(reason, ceili(GameState.summons.remaining))

func _on_summons_ended(obeyed: bool) -> void:
	if obeyed:
		_hide_call()
	else:
		_show_call("Eu chamei três vezes! Depois não reclama.", -1, &"serio", CALL_HOLD)

## Todo chamado da mãe usa o mesmo cartão. A fileira de itens fica escondida enquanto ele aparece.
func _show_call(text: String, left: int = -1, mood: StringName = &"normal", hold: float = 0.0) -> void:
	call_card.show_call(text, left, mood, hold)
	inventory_bar.visible = false

func _on_area_changed(area_id: StringName) -> void:
	var shift := Vector2.ZERO if area_id == AreaManager.STREET else INTERIOR_MISSION_SHIFT
	if mission_card == null:
		return
	mission_card.position = MISSION_AT + shift
	quest_label.position = MISSION_AT + Vector2(9, 1) + shift
	step_label.position = MISSION_AT + Vector2(9, 15) + shift
	more_label.position = MISSION_AT + Vector2(112, 1) + shift

func _hide_call() -> void:
	if call_card != null:
		call_card.hide_call()
	if inventory_bar != null:
		inventory_bar.visible = true
