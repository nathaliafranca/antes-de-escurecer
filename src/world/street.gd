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
@onready var objects: Node2D = $Objects
@onready var player: Player = $Player

var _spawn_position := Vector2.ZERO

func _ready() -> void:
	var layout := MapLayout.load_file(layout_path)
	for e in layout.errors:
		push_error(e)
	for cell in layout.cells:
		ground.set_cell(cell, 0, Vector2i(layout.cells[cell], 0))
	_spawn_objects(layout)
	player.position = layout.spawn_position()
	var camera: Camera2D = player.get_node("Camera2D")
	var px := layout.pixel_size()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = px.x
	camera.limit_bottom = px.y
	_spawn_position = layout.spawn_position()
	EventBus.day_started.connect(_on_day_started)
	GameState.start_new_game()

## Cada dia começa na posição inicial (a calçada em frente à casa).
func _on_day_started(_day: int) -> void:
	player.position = _spawn_position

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
