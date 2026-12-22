class_name Interior
extends Node2D
## Uma sala interna montada a partir dos dados do Codex (InteriorData): chão, paredes, objetos com
## colisão, personagens, pontos de interação e a saída. Os objetos ficam em `Entities`, com
## y-sort pela base (o jogador entra aqui enquanto estiver dentro).

signal exit_requested
## A criança saiu por uma porta lateral para outra sala (id da sala, onde aparece lá).
signal room_exit_requested(to: StringName, spawn: Vector2)

const INTERACTABLE_SCENE := preload("res://src/components/interactable.tscn")
const BACKDROP := Color("2A1F3A")
const SCREEN := Vector2(480, 270)
const WALL_THICKNESS := 32.0
const NPC_AREA_SIZE := Vector2(36, 40)
const NPC_AREA_LIFT := 14.0   # centro da área de conversa acima dos pés

@onready var background: ColorRect = $Background
@onready var floor_layer: TileMapLayer = $Floor
@onready var walls: StaticBody2D = $Walls
@onready var entities: Node2D = $Entities
@onready var objects: Node2D = $Objects
@onready var exit_area: Area2D = $Exit

var data: InteriorData
var npcs: Dictionary = {}   # id -> NpcActor

func setup(room: InteriorData) -> void:
	data = room
	background.position = -room.offset
	background.size = SCREEN
	background.color = BACKDROP
	_build_backdrop()
	_build_floor()
	if data.exits.is_empty():
		_build_walls()
		_build_exit()
	else:
		_build_room_walls()
	for item in room.props:
		if item.kind == "npc":
			_add_npc(item)
		else:
			_add_prop(item)
	EventBus.dialog_finished.connect(_on_dialog_finished)

func npc(npc_id: StringName) -> NpcActor:
	return npcs.get(npc_id)

## Sala desenhada numa imagem só: o fundo cobre a tela (a sala fica em `offset`).
func _build_backdrop() -> void:
	if data.backdrop == "":
		return
	var sprite := Sprite2D.new()
	sprite.name = "Backdrop"
	sprite.texture = load(data.backdrop)
	sprite.centered = false
	sprite.position = Vector2.ZERO if data.backdrop_local else -data.offset
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	move_child(sprite, background.get_index() + 1)

## Paredes ao redor do piso, móveis sólidos e as portas laterais.
func _build_room_walls() -> void:
	var f := data.floor_rect
	var t := WALL_THICKNESS
	_add_wall(Rect2(f.position.x - t, f.position.y - t, f.size.x + 2 * t, t))
	_add_wall(Rect2(f.position.x - t, f.end.y, f.size.x + 2 * t, t))
	_add_wall(Rect2(f.position.x - t, f.position.y, t, f.size.y))
	_add_wall(Rect2(f.end.x, f.position.y, t, f.size.y))
	for block in data.blocks:
		_add_wall(block)
	for e in data.exits:
		var area := Area2D.new()
		area.collision_layer = 0
		area.collision_mask = 1
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = e["rect"].size
		shape.shape = box
		shape.position = e["rect"].get_center()
		area.add_child(shape)
		add_child(area)
		var to: StringName = e["to"]
		var spawn: Vector2 = e["spawn"]
		area.body_entered.connect(func(body: Node2D): if body is Player: room_exit_requested.emit(to, spawn))

func _build_floor() -> void:
	if data.tileset_path == "":
		return
	var tile_set := load(data.tileset_path) as TileSet
	floor_layer.tile_set = tile_set
	var names := TileNames.index(tile_set, 0)
	for y in data.grid.size():
		for x in data.grid[y].size():
			floor_layer.set_cell(Vector2i(x, y), 0, names[str(int(data.grid[y][x]))])

## Paredes ao redor da área de piso (pés do jogador). A saída fica numa reentrância no fundo.
func _build_walls() -> void:
	var f := data.floor_rect
	var e := data.exit_rect
	var t := WALL_THICKNESS
	var size := Vector2(data.size)
	_add_wall(Rect2(-t, f.position.y - t, size.x + 2 * t, t))                       # fundo da sala
	_add_wall(Rect2(f.position.x - t, -t, t, size.y + 2 * t))                        # esquerda
	_add_wall(Rect2(f.end.x, -t, t, size.y + 2 * t))                                 # direita
	_add_wall(Rect2(f.position.x, f.end.y, e.position.x - f.position.x, e.end.y - f.end.y))   # beiral esquerdo
	_add_wall(Rect2(e.end.x, f.end.y, f.end.x - e.end.x, e.end.y - f.end.y))                  # beiral direito
	_add_wall(Rect2(-t, e.end.y, size.x + 2 * t, t))                                 # atrás do tapete

func _add_wall(rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	walls.add_child(shape)

func _build_exit() -> void:
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = data.exit_rect.size
	shape.shape = box
	shape.position = data.exit_rect.get_center()
	exit_area.add_child(shape)
	exit_area.body_entered.connect(_on_exit_body_entered)

func _add_prop(item: Dictionary) -> void:
	var canvas: Vector2i = item.canvas
	var sprite := Sprite2D.new()
	sprite.name = String(item.id)
	sprite.texture = load(item.asset)
	sprite.centered = false
	sprite.offset = Vector2(-canvas.x / 2.0, -canvas.y)
	sprite.position = item.base
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	entities.add_child(sprite)
	if item.has("footprint"):
		var f: Rect2 = item.footprint
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		box.size = f.size
		shape.shape = box
		shape.position = f.get_center() - Vector2(canvas.x / 2.0, canvas.y)
		body.add_child(shape)
		sprite.add_child(body)
	_add_prop_interaction(item)

func _add_prop_interaction(item: Dictionary) -> void:
	var key: StringName = item.interaction_id
	if key == &"":
		return
	var prompt := InteriorTexts.prompt(data.id, key)
	if prompt == "":
		return   # sem texto aprovado para este ponto: fica sem interação
	var lines := PackedStringArray()
	if not InteriorTexts.is_dynamic(data.id, key) and not InteriorTexts.is_talk(data.id, key):
		lines = InteriorTexts.object_lines(data.id, key)
	var rect: Rect2 = item.interaction_rect
	_make_interactable(key, rect.get_center(), rect.size, prompt, lines)

func _add_npc(item: Dictionary) -> void:
	var actor := NpcActor.new()
	actor.name = String(item.id)
	actor.position = item.base
	entities.add_child(actor)
	actor.setup(load(item.asset), item.frame)
	if NpcCatalog.has(item.id):      # arte nova (PR #26): respirar e andar; o resto usa o PNG do layout
		actor.set_animation(NpcCatalog.breathe(item.id), NpcCatalog.walk(item.id))
	npcs[item.id] = actor
	if InteriorTexts.is_talk(data.id, item.id):
		var node := _make_interactable(item.id, item.base + Vector2(0, -NPC_AREA_LIFT), NPC_AREA_SIZE,
				InteriorTexts.prompt(data.id, item.id), PackedStringArray())
		node.interacted.connect(func(by: Node): actor.face_toward((by as Node2D).global_position))

func _make_interactable(key: StringName, center: Vector2, size: Vector2, prompt: String,
		lines: PackedStringArray) -> Interactable:
	var node: Interactable = INTERACTABLE_SCENE.instantiate()
	var idata := InteractableData.new()
	idata.id = StringName("%s:%s" % [data.id, key])
	idata.prompt = prompt
	idata.lines = lines
	idata.visual_rect = Rect2()
	idata.area_size = size
	node.position = center
	objects.add_child(node)
	node.setup(idata)
	return node

## Cria uma interação extra (usada pelos objetos novos da casa). Devolve o nó.
func add_interaction(key: StringName, rect: Rect2, prompt: String) -> Interactable:
	return _make_interactable(key, rect.get_center(), rect.size, prompt, PackedStringArray())

func _on_dialog_finished() -> void:
	for actor in npcs.values():
		actor.reset_facing()

func _on_exit_body_entered(body: Node2D) -> void:
	if body is Player:
		exit_requested.emit()
