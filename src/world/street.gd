class_name Street
extends Node2D
## Monta a rua a partir de um mapa em texto: terreno, objetos interagíveis e câmera.

const INTERACTABLE_SCENE := preload("res://src/components/interactable.tscn")
## Lista explícita (e não DirAccess) para funcionar também em builds exportadas/web.
const OBJECT_DATA: Array[InteractableData] = [
	preload("res://data/interactables/casa.tres"),
	preload("res://data/interactables/mercearia.tres"),
	preload("res://data/interactables/vizinho.tres"),
	preload("res://data/interactables/orelhao.tres"),
	preload("res://data/interactables/cadeira.tres"),
	preload("res://data/interactables/prego_chao.tres"),
	preload("res://data/interactables/lixeira.tres"),
]

@export_file("*.txt") var layout_path: String = "res://data/maps/rua_01.txt"

@onready var ground: TileMapLayer = $Ground
@onready var structures: TileMapLayer = $Structures
@onready var objects: Node2D = $Objects
@onready var player: Player = $Player

var _spawn_position := Vector2.ZERO
## Limites da câmera na rua (as salas usam a tela inteira).
var camera_limits := Rect2i()

func _ready() -> void:
	var layout := MapLayout.load_file(layout_path)
	for e in layout.errors:
		push_error(e)
	_paint_terrain(layout)
	_spawn_objects(layout)
	player.position = layout.spawn_position()
	camera_limits = Rect2i(Vector2i.ZERO, layout.pixel_size())
	apply_camera_limits(camera_limits)
	_spawn_position = layout.spawn_position()
	EventBus.day_started.connect(_on_day_started)
	GameState.start_new_game()

## Cada dia começa na posição inicial (a calçada em frente à casa).
func _on_day_started(_day: int) -> void:
	player.position = _spawn_position

## Aplica limites à câmera do jogador (a rua usa o tamanho do mapa; as salas, a tela inteira).
func apply_camera_limits(limits: Rect2i) -> void:
	var camera: Camera2D = player.get_node("Camera2D")
	camera.limit_left = limits.position.x
	camera.limit_top = limits.position.y
	camera.limit_right = limits.end.x
	camera.limit_bottom = limits.end.y

## Pinta o chão (calçada, asfalto, grama com transições) e as peças sólidas por cima.
func _paint_terrain(layout: MapLayout) -> void:
	var plan := TerrainPlan.build(layout)
	var tile_set := ground.tile_set
	var by_source := {
		TerrainPlan.SOURCE_STREET: TileNames.index(tile_set, TerrainPlan.SOURCE_STREET),
		TerrainPlan.SOURCE_PLACEHOLDER: TileNames.index(tile_set, TerrainPlan.SOURCE_PLACEHOLDER),
	}
	for cell in plan.ground:
		ground.set_cell(cell, TerrainPlan.SOURCE_STREET, by_source[TerrainPlan.SOURCE_STREET][plan.ground[cell]])
	# Grama por último: o terreno automático escolhe as peças de transição nas bordas.
	ground.set_cells_terrain_connect(plan.grass, 0, 0, false)
	for cell in plan.structures:
		var piece: Dictionary = plan.structures[cell]
		structures.set_cell(cell, piece.source, by_source[piece.source][piece.name])

func _spawn_objects(layout: MapLayout) -> void:
	var by_symbol := {}
	for d in OBJECT_DATA:
		by_symbol[d.map_symbol] = d
	for obj in layout.objects:
		var data: InteractableData = by_symbol.get(obj.symbol)
		if data == null:
			push_warning("Sem dados para o objeto '%s' em %s" % [obj.symbol, obj.cell])
			continue
		var node: Interactable = INTERACTABLE_SCENE.instantiate()
		node.position = MapLayout.cell_center(obj.cell)
		objects.add_child(node)
		node.setup(data)
