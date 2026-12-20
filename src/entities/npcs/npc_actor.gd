class_name NpcActor
extends Node2D
## Personagem parado (mãe, avó, vendedor): sprite de 4 direções e colisão dos pés.
## Âncora no centro-base do frame, como o jogador. Vira para quem fala com ele.

const FEET_SIZE := Vector2(12, 6)

var default_row := SpriteDirection.DOWN
var _sprite: Sprite2D

func setup(texture: Texture2D, frame: Vector2i, row: int = SpriteDirection.DOWN) -> void:
	default_row = row
	_sprite = Sprite2D.new()
	_sprite.texture = texture
	_sprite.centered = false
	_sprite.offset = Vector2(-frame.x / 2.0, -frame.y)
	_sprite.hframes = 1
	_sprite.vframes = 4
	_sprite.frame = row
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = FEET_SIZE
	shape.shape = rect
	shape.position = Vector2(0, -FEET_SIZE.y / 2.0)
	body.add_child(shape)
	add_child(body)

func face_toward(point: Vector2) -> void:
	_sprite.frame = SpriteDirection.row_for(point - global_position)

func reset_facing() -> void:
	_sprite.frame = default_row

func current_row() -> int:
	return _sprite.frame
