class_name Street
extends Node2D
## Monta a rua a partir de um mapa em texto e prende a câmera nos limites dele.

@export_file("*.txt") var layout_path: String = "res://data/maps/rua_01.txt"

@onready var ground: TileMapLayer = $Ground
@onready var player: Player = $Player

func _ready() -> void:
	var layout := MapLayout.load_file(layout_path)
	for e in layout.errors:
		push_error(e)
	for cell in layout.cells:
		ground.set_cell(cell, 0, Vector2i(layout.cells[cell], 0))
	player.position = layout.spawn_position()
	var camera: Camera2D = player.get_node("Camera2D")
	var px := layout.pixel_size()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = px.x
	camera.limit_bottom = px.y
