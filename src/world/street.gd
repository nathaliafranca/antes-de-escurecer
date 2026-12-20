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
]

@export_file("*.txt") var layout_path: String = "res://data/maps/rua_01.txt"

@onready var ground: TileMapLayer = $Ground
@onready var objects: Node2D = $Objects
@onready var player: Player = $Player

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
	EventBus.day_ended.connect(_on_day_ended)
	GameState.start_new_game()

func _on_day_ended(reason: StringName) -> void:
	# Texto provisório; o fim de dia completo (resumo, novo dia) vem no M6.
	if reason == &"patience":
		EventBus.dialog_requested.emit(PackedStringArray([
			"A mãe perdeu a paciência: \"Entra agora, menino(a)!\"",
			"(Fim do dia.)"]))
	else:
		EventBus.dialog_requested.emit(PackedStringArray([
			"Escureceu! A mãe chamou lá de dentro: \"Já deu a hora!\"",
			"(Fim do dia.)"]))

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
