class_name PlaygroundController
extends Node
## A pracinha da rua (PR #89): areia, balanço de dois lugares (cada um com o seu relógio), escorregador e gira-gira,
## com a Bia e o Dudu por perto (e a turma se abrigando sob o toldo da Venda Sol na chuva). E sobe a brincar; Esc
## desce. Sem consumo contínuo de energia: terminar uma brincadeira (pelo menos um ciclo) gasta a energia de uma
## brincadeira UMA vez. Coordenadas = as da rua (do protótipo art_source/pracinha: recorte em (228,234)).

const TEX_SAND: Texture2D = preload("res://assets/fx/pracinha/fx_areia.png")                 # 178×78
const TEX_SWING_L: Texture2D = preload("res://assets/fx/pracinha/fx_balanco.png")            # 8 quadros de 76×56
const TEX_SWING_R: Texture2D = preload("res://assets/fx/pracinha/fx_balanco_direito.png")
const TEX_SLIDE: Texture2D = preload("res://assets/fx/pracinha/fx_escorregador.png")         # 64×52
const TEX_MERRY: Texture2D = preload("res://assets/fx/pracinha/fx_gira_gira.png")            # 12 quadros de 52×38
const TEX_BIA: Texture2D = preload("res://assets/sprites/npcs/turma/npc_bia_idle.png")
const TEX_DUDU: Texture2D = preload("res://assets/sprites/npcs/turma/npc_dudu_idle.png")
const CLIPS: ClipSet = preload("res://data/character/player_clips.tres")
const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const SAND_AT := Vector2(259, 278)
const SWING_AT := Vector2(265, 276)
const SLIDE_AT := Vector2(358, 276)
const MERRY_AT := Vector2(323, 313)
const SWING_FPS := 6.0
const MERRY_FPS := 10.0
const SWING_DX: Array[int] = [0, 1, 2, 1, 0, -1, -2, -1]
## Pés da criança sentada em cada lugar do balanço (o corpo fica aqui; o balanço mexe só no visual).
const SEAT_FEET := {&"esq": Vector2(289, 322), &"dir": Vector2(314, 322)}
const STAND_FEET := {&"esq": Vector2(289, 337), &"dir": Vector2(314, 337), &"escorregador": Vector2(424, 336), &"gira_gira": Vector2(349, 357)}
const SLIDE_LOOP := 2.8
const MERRY_CENTER := Vector2(337, 312)         # canto do 'sit' da criança no gira-gira (centro da órbita)
const KID_FEET := {&"bia": Vector2(380, 355), &"dudu": Vector2(305, 349)}
const KID_SHELTER := {&"bia": Vector2(436, 153), &"dudu": Vector2(332, 153)}
const KIDS_FROM := 9 * 60
const KIDS_UNTIL := 17 * 60 + 30
const MIN_CYCLES := {&"balanco": 3, &"escorregador": 1, &"gira_gira": 3}
const HAND_PLAYED := &"brincadeira_pracinha"

var _street: Street
var _hint_layer: CanvasLayer
var _swing_l: Sprite2D
var _swing_r: Sprite2D
var _kids: Dictionary = {}                  # id → NpcActor
var _kid_talk: Dictionary = {}              # id → Interactable
var _t := 0.0
## A brincadeira em andamento: {"kind", "side", "t", "cycles", "last_frame"} (vazio = ninguém brincando).
var ride: Dictionary = {}
var _ride_z_before := 0

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): end_ride(false))
	_populate.call_deferred()

func _add(node: Node) -> void:
	_street.add_child(node)
	_street.scenery_nodes.append(node)

func _sprite(texture: Texture2D, frames: int, top_left: Vector2, sort_y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = Vector2(top_left.x, sort_y)
	s.offset = Vector2(0, top_left.y - sort_y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s

func _block(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	_add(body)

func _talk(key: StringName, center: Vector2, size: Vector2, prompt: String) -> Interactable:
	var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
	var data := InteractableData.new()
	data.id = key
	data.prompt = prompt
	data.visual_rect = Rect2()
	data.area_size = size
	node.position = center
	_add(node)
	node.setup(data)
	return node

func _populate() -> void:
	# o chão de areia: logo depois do chão da rua, abaixo de tudo que se ordena por y
	var floor_layer := Node2D.new()
	floor_layer.name = "PracinhaChao"
	var sand := Sprite2D.new()
	sand.texture = TEX_SAND
	sand.centered = false
	sand.position = SAND_AT
	sand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_layer.add_child(sand)
	_add(floor_layer)
	_street.move_child(floor_layer, _street.ground.get_index() + 2)
	# o balanço: duas metades que não dependem uma da outra (cada lugar tem o seu relógio)
	_swing_l = _sprite(TEX_SWING_L, 1, SWING_AT, 321.5)
	_swing_l.region_enabled = true
	_swing_r = _sprite(TEX_SWING_R, 1, SWING_AT, 321.5)
	_swing_r.region_enabled = true
	_set_swing(0, 0)
	_add(_swing_l)
	_add(_swing_r)
	var slide := _sprite(TEX_SLIDE, 1, SLIDE_AT, 328.0)
	slide.name = "escorregador_pracinha"
	_add(slide)
	var merry := _sprite(TEX_MERRY, 12, MERRY_AT, 350.0)
	merry.name = "gira_gira_pracinha"
	_add(merry)
	_merry = merry
	# colisão só nos pés: postes do balanço, escada e fim do escorregador, base do gira-gira
	_block(Rect2(SWING_AT.x + 1, SWING_AT.y + 48, 8, 5))
	_block(Rect2(SWING_AT.x + 67, SWING_AT.y + 48, 8, 5))
	_block(Rect2(SLIDE_AT.x + 3, SLIDE_AT.y + 44, 14, 6))
	_block(Rect2(SLIDE_AT.x + 44, SLIDE_AT.y + 44, 16, 6))
	_block(Rect2(MERRY_AT.x + 8, MERRY_AT.y + 22, 36, 12))
	# os lugares de brincar
	_talk(&"balanco_esq", STAND_FEET[&"esq"] + Vector2(0, -3), Vector2(26, 14), "Brincar no balanço")
	_talk(&"balanco_dir", STAND_FEET[&"dir"] + Vector2(0, -3), Vector2(26, 14), "Brincar no balanço")
	_talk(&"escorregador", Vector2(390, 336), Vector2(52, 14), "Brincar no escorregador")
	_talk(&"gira_gira", STAND_FEET[&"gira_gira"] + Vector2(0, -3), Vector2(44, 14), "Brincar no gira-gira")
	# Bia e Dudu
	for id in [&"bia", &"dudu"]:
		var kid := NpcActor.new()
		kid.position = KID_FEET[id]
		_add(kid)
		kid.setup(TEX_BIA if id == &"bia" else TEX_DUDU, Vector2i(24, 32), SpriteDirection.DOWN)
		kid.visible = false
		_kids[id] = kid
		var talk := _talk(StringName("pracinha_%s" % id), KID_FEET[id] + Vector2(0, -16), Vector2(34, 30),
				"Falar com a Bia" if id == &"bia" else "Falar com o Dudu")
		talk.monitorable = false
		_kid_talk[id] = talk
	# a dica na tela
	_hint_layer = CanvasLayer.new()
	_hint_layer.layer = 4
	_hint_layer.visible = false
	var label := Label.new()
	label.text = "Esc  Descer"
	label.position = Vector2(0, 246)
	label.size = Vector2(480, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", Color("FFF9EA"))
	_hint_layer.add_child(label)
	add_child(_hint_layer)

var _merry: Sprite2D

func _set_swing(frame_left: int, frame_right: int) -> void:
	_swing_l.region_rect = Rect2(76 * frame_left, 0, 38, 56)
	_swing_l.offset.x = 0
	_swing_r.region_rect = Rect2(76 * frame_right + 38, 0, 38, 56)
	_swing_l.position.x = SWING_AT.x
	_swing_r.position.x = SWING_AT.x + 38

# --- a turma ---

static func kids_wanted(minutes: float, raining: bool) -> bool:
	return minutes >= KIDS_FROM and minutes < KIDS_UNTIL

func kids_here() -> bool:
	var nb := _street.get_node_or_null("NeighborhoodController") as NeighborhoodController
	var gate := nb != null and nb.kids_present
	return kids_wanted(GameClock.model.minutes, GameState.weather.raining) and not gate

func _update_kids() -> void:
	var here := kids_here()
	var rain := GameState.weather.raining
	for id in _kids:
		var kid: NpcActor = _kids[id]
		kid.visible = here
		kid.position = KID_SHELTER[id] if rain else KID_FEET[id]
		var talk: Interactable = _kid_talk[id]
		talk.position = kid.position + Vector2(0, -16)
		talk.set_deferred("monitorable", here)
	if here:
		GameState.friends_nearby = true

# --- brincar ---

func _on_interaction(id: StringName) -> void:
	match id:
		&"balanco_esq":
			begin_ride(&"balanco", &"esq")
		&"balanco_dir":
			begin_ride(&"balanco", &"dir")
		&"escorregador":
			begin_ride(&"escorregador", &"")
		&"gira_gira":
			begin_ride(&"gira_gira", &"")
		&"pracinha_bia", &"pracinha_dudu":
			EventBus.interaction_performed.emit(&"amigos")          # os convites e as conversas de sempre

func is_riding() -> bool:
	return not ride.is_empty()

func begin_ride(kind: StringName, side: StringName) -> bool:
	if is_riding() or _street.player.in_cutscene:
		return false
	if GameState.weather.raining:
		EventBus.dialog_requested.emit(PackedStringArray(["Com essa chuva ninguém brinca na pracinha. A turma foi se abrigar."]))
		return false
	if GameState.energy.value < MinigameScreen.ENERGY_COST:
		EventBus.dialog_requested.emit(PackedStringArray(["Tô cansado demais pra brincar. Melhor comer alguma coisa primeiro."]))
		return false
	ride = {"kind": kind, "side": side, "t": 0.0, "cycles": 0, "last": -1}
	var player := _street.player
	player.begin_cutscene()
	_ride_z_before = player.z_index
	player.z_index = 3
	_hint_layer.visible = true
	EventBus.interaction_target_changed.emit(null)
	GameState.sleeping = false
	if kind == &"balanco":
		player.global_position = SEAT_FEET[side]
		player.visual.play_clip_frame(&"sentar", 3, CLIPS.row)
	_update_ride(0.0)
	return true

## Desce: devolve o controle em piso livre. `count` = gasta a energia da brincadeira se deu ao menos um ciclo.
func end_ride(count: bool = true) -> void:
	if not is_riding():
		return
	var kind: StringName = ride["kind"]
	var side: StringName = ride["side"]
	var cycles: int = ride["cycles"]
	ride = {}
	_hint_layer.visible = false
	_set_swing(0, 0)
	_merry.frame = 0
	var player := _street.player
	player.visual.end_clip()
	player.visual.move_to(Vector2.ZERO)
	var key: StringName = side if kind == &"balanco" else kind
	player.global_position = STAND_FEET[key]
	player.z_index = _ride_z_before
	player.facing = Vector2.DOWN
	player.end_cutscene()
	if count and cycles >= int(MIN_CYCLES[kind]):
		GameState.energy.spend(MinigameScreen.ENERGY_COST)
		GameState.note_event(HAND_PLAYED)

func _unhandled_input(event: InputEvent) -> void:
	if is_riding() and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		end_ride(true)

func _process(delta: float) -> void:
	if _swing_l == null:
		return
	if not GameClock.is_stopped():
		_t += delta
	_update_kids()
	if is_riding():
		if GameState.weather.raining or GameClock.day_over:
			end_ride(false)
			return
		_update_ride(delta)

## Avança a brincadeira (o relógio de cada brinquedo é o seu).
func _update_ride(delta: float) -> void:
	EventBus.interaction_target_changed.emit(null)        # enquanto brinca, sem "E: Brincar" na tela
	var player := _street.player
	ride["t"] = float(ride["t"]) + delta
	var t: float = ride["t"]
	match ride["kind"]:
		&"balanco":
			var f := int(t * SWING_FPS) % 8
			ride["cycles"] = int(t * SWING_FPS / 8.0)
			var dx: int = SWING_DX[f]
			var dy := -2 * absi(dx)
			var side: StringName = ride["side"]
			if side == &"esq":
				_set_swing(f, 0)
			else:
				_set_swing(0, f)
			player.visual.move_to(CLIPS.offset_for(&"sentar", 3) + Vector2(dx, dy))
		&"gira_gira":
			var f := int(t * MERRY_FPS) % 12
			ride["cycles"] = int(t * MERRY_FPS / 12.0)
			_merry.frame = f
			var theta := f * PI / 6.0
			var top_left := MERRY_CENTER + Vector2(15.0 * cos(theta), 7.0 * sin(theta))
			player.global_position = top_left + Vector2(12, 32)
			player.visual.play_clip_frame(&"sentar", 3, CLIPS.row)
			player.visual.move_to(CLIPS.offset_for(&"sentar", 3))
		&"escorregador":
			var r := fmod(t, SLIDE_LOOP)
			ride["cycles"] = int(t / SLIDE_LOOP)
			if r < 1.1:
				var top_left := Vector2(353.0 + 12.0 * r, 293.0 - 32.0 * r)
				player.global_position = top_left + Vector2(12, 32)
				player.facing = Vector2.UP
				player.visual.end_clip()
				player.visual.move_to(Vector2.ZERO)
			else:
				var v := minf(1.0, pow((r - 1.1) / 1.2, 2.0))
				var top_left := Vector2(366.0 + 39.0 * v, 263.0 + 30.0 * v)
				player.global_position = top_left + Vector2(12, 32)
				player.visual.play_clip_frame(&"sentar", 3, CLIPS.row)
				player.visual.move_to(CLIPS.offset_for(&"sentar", 3))
