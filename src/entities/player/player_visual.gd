class_name PlayerVisual
extends Node2D
## Visual do jogador: empilha as camadas, troca as cores e escolhe o quadro certo.
## Âncora no centro-base do frame 24×32 (pés em y=0); contrato em docs/ART_GUIDELINES.md.

const FRAME_SIZE := Vector2i(24, 32)
const DIRECTIONS := 4

@export var appearance: PlayerAppearance

var animator := WalkAnimator.new()

var _sprites: Array[Sprite2D] = []
var _idle_textures: Array[Texture2D] = []
var _walk_textures: Array[Texture2D] = []
var _walking := false
var _facing := Vector2.DOWN

func _ready() -> void:
	_build()
	_refresh()

func _build() -> void:
	if appearance == null:
		push_error("PlayerVisual sem appearance")
		return
	for layer in appearance.layers:
		var sprite := Sprite2D.new()
		sprite.name = layer.id
		sprite.centered = false
		sprite.offset = Vector2(-FRAME_SIZE.x / 2.0, -FRAME_SIZE.y)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
		_sprites.append(sprite)
		_idle_textures.append(_bake(layer.idle, layer.ramp))
		_walk_textures.append(_bake(layer.walk, layer.ramp))

## Troca as cores-chave pela rampa e devolve a textura final.
func _bake(texture: Texture2D, ramp: StringName) -> Texture2D:
	if texture == null:
		return null
	if ramp == &"":
		return texture
	var swapped := PaletteSwap.apply(texture.get_image(), CharacterPalette.keys_for(ramp),
			appearance.targets_for(ramp))
	return ImageTexture.create_from_image(swapped)

## Define a pose: andando ou parado, e para onde está virado.
func set_pose(walking: bool, facing: Vector2) -> void:
	if walking and not _walking:
		animator.reset()
	if walking == _walking and facing == _facing:
		return
	_walking = walking
	_facing = facing
	_refresh()

## Avança a animação de andar. `speed_scale` < 1 deixa o ciclo mais lento.
func tick(delta: float, speed_scale: float = 1.0) -> void:
	if not _walking:
		return
	var before := animator.frame
	animator.advance(delta, speed_scale)
	if animator.frame != before:
		_refresh()

func get_layer(layer_id: StringName) -> Sprite2D:
	return get_node_or_null(NodePath(layer_id)) as Sprite2D

func is_walking() -> bool:
	return _walking

func _refresh() -> void:
	var row := SpriteDirection.row_for(_facing)
	for i in _sprites.size():
		var sprite := _sprites[i]
		if _walking:
			sprite.texture = _walk_textures[i]
			sprite.hframes = WalkAnimator.FRAMES
			sprite.vframes = DIRECTIONS
			sprite.frame = row * WalkAnimator.FRAMES + animator.frame
		else:
			sprite.texture = _idle_textures[i]
			sprite.hframes = 1
			sprite.vframes = DIRECTIONS
			sprite.frame = row
