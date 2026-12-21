class_name NpcActor
extends Node2D
## Personagem da cena (mãe, avó, Seu Zé): sprite de 4 direções e colisão dos pés.
## Âncora no centro-base do frame, como o jogador. Vira para quem fala com ele.
## Com arte animada (NpcCatalog), respira parado (3 quadros/s) e pode andar (8 quadros/s).

const FEET_SIZE := Vector2(12, 6)

var default_row := SpriteDirection.DOWN
var _sprite: Sprite2D
var _row := SpriteDirection.DOWN
var _frame_size := Vector2i(24, 40)
var _animated := false
var _walking := false
var _clock := 0.0
var _breathe: Texture2D
var _one_row: Texture2D       # animação de uma linha só (ex.: a mãe chamando no portão)
var _one_fps := 5.0
var _one_frame := Vector2i.ZERO      # tamanho do quadro da animação de uma linha (0 = o do personagem)
var _walk: Texture2D

func setup(texture: Texture2D, frame: Vector2i, row: int = SpriteDirection.DOWN) -> void:
	default_row = row
	_row = row
	_frame_size = frame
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

## Troca por uma pose única (ex.: a vó sentada à mesa): sem respirar nem andar, um só quadro.
func set_static_pose(texture: Texture2D, anchor_to_texture: bool = false) -> void:
	_animated = false
	_walking = false
	_one_row = null
	_sprite.texture = texture
	_sprite.hframes = 1
	_sprite.vframes = 1
	_sprite.frame = 0
	if anchor_to_texture:        # pose com tamanho próprio (ex.: deitada): âncora no centro-base da imagem
		_sprite.offset = Vector2(-texture.get_width() / 2.0, -texture.get_height())

## Desloca só o desenho (`visual_offset`, no lugar do deslocamento padrão) e, se preciso, o corpo de
## colisão (`body_shift`): a vó da soneca fica com a âncora na frente do sofá sem mudar a colisão.
func set_visual_offset(visual_offset: Vector2, body_shift: Vector2 = Vector2.ZERO) -> void:
	_sprite.offset = visual_offset
	for child in get_children():
		if child is StaticBody2D:
			child.position = body_shift

## Volta o corpo de colisão ao lugar de sempre.
func reset_body() -> void:
	for child in get_children():
		if child is StaticBody2D:
			child.position = Vector2.ZERO

## Animação de uma linha só (4 quadros a 5/s), sem direções: a mãe chamando no portão.
## `null` volta a respirar/andar.
func set_one_row(texture: Texture2D, fps: float = 5.0, frame: Vector2i = Vector2i.ZERO) -> void:
	_one_row = texture
	_one_fps = fps
	_one_frame = frame
	_clock = 0.0
	var size := _frame_size if frame == Vector2i.ZERO else frame
	_sprite.offset = Vector2(-size.x / 2.0, -size.y)
	_show()

## Liga a arte animada: `breathe` (parado) e `walk` (andando), folhas de 4 quadros × 4 direções.
func set_animation(breathe: Texture2D, walk: Texture2D = null) -> void:
	_breathe = breathe
	_walk = walk
	_animated = breathe != null
	_one_row = null
	_sprite.offset = Vector2(-_frame_size.x / 2.0, -_frame_size.y)
	_clock = 0.0
	_show()

func _process(delta: float) -> void:
	if not _animated:
		return
	var before := int(_clock * _fps())
	_clock += delta
	if int(_clock * _fps()) != before:
		_show()

## Anda (ou volta a respirar). Só vale se houver a folha de caminhada.
func set_walking(on: bool) -> void:
	_walking = on and _walk != null
	_clock = 0.0
	_show()

func is_walking() -> bool:
	return _walking

func _fps() -> float:
	if _one_row != null:
		return _one_fps
	return NpcCatalog.WALK_FPS if _walking else NpcCatalog.BREATH_FPS

func _show() -> void:
	if _one_row != null:
		_sprite.texture = _one_row
		var cols := NpcCatalog.COLUMNS if _one_frame == Vector2i.ZERO else maxi(1, _one_row.get_width() / _one_frame.x)
		_sprite.hframes = cols
		_sprite.vframes = 1
		_sprite.frame = int(_clock * _one_fps) % cols
		return
	if not _animated:
		_sprite.frame = _row
		return
	_sprite.texture = _walk if _walking else _breathe
	_sprite.hframes = NpcCatalog.COLUMNS
	_sprite.vframes = 4
	_sprite.frame = _row * NpcCatalog.COLUMNS + int(_clock * _fps()) % NpcCatalog.COLUMNS

func face_toward(point: Vector2) -> void:
	_row = SpriteDirection.row_for(point - global_position)
	_show()

func reset_facing() -> void:
	_row = default_row
	_show()

func current_row() -> int:
	return _row

## Quadro da animação (0 a 3), para os testes.
func current_column() -> int:
	return int(_clock * _fps()) % NpcCatalog.COLUMNS
