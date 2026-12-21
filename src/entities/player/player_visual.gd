class_name PlayerVisual
extends Node2D
## Visual do jogador: empilha as camadas, troca as cores e escolhe o quadro certo.
## Âncora no centro-base do frame 24×32 (pés em y=0); contrato em docs/ART_GUIDELINES.md.
##  - Pose normal: parado (1 quadro) ou andando (4 quadros), nas 4 direções.
##  - Chinelo por estado da missão (idle/broken/fixed): o calçado muda de arte quando ele arrebenta
##    e quando é consertado (e continua consertado).
##  - Clipes de cena (sentar, consertar, comemorar): um quadro por vez, controlado de fora
##    (ChairSequence). A camada do acessório só aparece nos clipes que a trazem.

## Um quadro de um clipe de cena entrou na tela (clipe, coluna do sheet).
signal clip_frame_shown(clip: StringName, column: int)
## A pose, a direção ou o quadro mudou (o item carregado na mão acompanha).
signal pose_changed

const FRAME_SIZE := Vector2i(24, 32)
const DIRECTIONS := 4
const CLIP_COLUMNS := 4

@export var appearance: PlayerAppearance

var animator := WalkAnimator.new()
## Há um clipe de cena na tela (a pose normal fica suspensa).
var clip_active := false
var current_clip: StringName = &""

var _sprites: Array[Sprite2D] = []
var _walking := false
var _facing := Vector2.DOWN
var _variant: StringName = ChineloQuest.IDLE
var _wet := false
var _baked: Dictionary = {}     # instance_id da textura original → textura com as cores trocadas

func _ready() -> void:
	if GameState.look != null and not GameState.look.is_legacy():
		appearance = GameState.appearance()
	_build()
	EventBus.look_changed.connect(_on_look_changed)
	if GameState.chinelo != null:
		_variant = GameState.chinelo.state
		GameState.chinelo.state_changed.connect(set_variant)
	if GameState.condition != null:
		_wet = GameState.condition.wet
		GameState.condition.changed.connect(func(): set_wet(GameState.condition.wet))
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

## A escolha de personagem mudou: troca a aparência (camadas e cores) sem refazer os sprites.
func _on_look_changed() -> void:
	apply_appearance(GameState.appearance())

func apply_appearance(new_appearance: PlayerAppearance) -> void:
	if new_appearance == null or new_appearance.layers.size() != _sprites.size():
		return
	appearance = new_appearance
	_baked.clear()
	if not clip_active:
		_refresh()

## Define a pose: andando ou parado, e para onde está virado.
func set_pose(walking: bool, facing: Vector2) -> void:
	if walking and not _walking:
		animator.reset()
	if walking == _walking and facing == _facing:
		return
	_walking = walking
	_facing = facing
	if not clip_active:
		_refresh()

## Avança a animação de andar. `speed_scale` < 1 deixa o ciclo mais lento.
func tick(delta: float, speed_scale: float = 1.0) -> void:
	if not _walking or clip_active:
		return
	var before := animator.frame
	animator.advance(delta, speed_scale)
	if animator.frame != before:
		_refresh()

## Muda a arte do calçado conforme o estado da missão do chinelo.
func set_variant(state: StringName) -> void:
	if state == _variant:
		return
	_variant = state
	if not clip_active:
		_refresh()

## Roupa molhada (de chuva) ou seca. A camada de roupa troca de arte; o resto não muda.
func set_wet(wet: bool) -> void:
	if wet == _wet:
		return
	_wet = wet
	if not clip_active:
		_refresh()

func is_wet() -> bool:
	return _wet

func variant() -> StringName:
	return _variant

func get_layer(layer_id: StringName) -> Sprite2D:
	return get_node_or_null(NodePath(layer_id)) as Sprite2D

func is_walking() -> bool:
	return _walking

func facing() -> Vector2:
	return _facing

## Desloca o visual (e a sombra) em relação ao corpo, sem mexer na colisão do jogador.
func move_to(offset: Vector2) -> void:
	position = offset
	var shadow := get_parent().get_node_or_null("Shadow") as Node2D
	if shadow != null:
		shadow.position = offset

## Mostra um quadro de um clipe de cena (coluna do sheet, linha de direção).
func play_clip_frame(clip: StringName, column: int, row: int = 0) -> void:
	clip_active = true
	current_clip = clip
	for i in _sprites.size():
		var texture := _clip_texture(appearance.layers[i], clip)
		var sprite := _sprites[i]
		sprite.texture = texture
		sprite.visible = texture != null
		if texture != null:
			sprite.hframes = CLIP_COLUMNS
			sprite.vframes = DIRECTIONS
			sprite.frame = row * CLIP_COLUMNS + column
	clip_frame_shown.emit(clip, column)
	pose_changed.emit()

## Volta para a pose normal (parado ou andando).
func end_clip() -> void:
	clip_active = false
	current_clip = &""
	_refresh()

# --- texturas ---

func _pose_texture(layer: CharacterLayer, kind: StringName) -> Texture2D:
	var raw: Texture2D = layer.idle if kind == &"idle" else layer.walk
	var by_state: Dictionary = layer.variants.get(_variant, {})
	if by_state.has(kind):
		raw = by_state[kind]
	return _bake(raw, layer.ramp)

func _clip_texture(layer: CharacterLayer, clip: StringName) -> Texture2D:
	var raw: Texture2D = layer.clips.get(clip)
	# sentar sem consertar: o calçado depende do estado (inteiro, quebrado ou consertado)
	if clip == &"sentar":
		var by_state: Dictionary = layer.variants.get(_variant, {})
		if by_state.has(&"sentar"):
			raw = by_state[&"sentar"]
	return _bake(raw, layer.ramp)

## Troca as cores-chave pela rampa; guarda o resultado (cada imagem é trocada uma vez só).
func _bake(texture: Texture2D, ramp: StringName) -> Texture2D:
	if texture == null or ramp == &"":
		return texture
	var id := texture.get_instance_id()
	if not _baked.has(id):
		var swapped := PaletteSwap.apply(texture.get_image(), CharacterPalette.keys_for(ramp),
				appearance.targets_for(ramp))
		_baked[id] = ImageTexture.create_from_image(swapped)
	return _baked[id]

func _refresh() -> void:
	var row := SpriteDirection.row_for(_facing)
	for i in _sprites.size():
		var layer := appearance.layers[i]
		var sprite := _sprites[i]
		var wet_sheet := _wet and layer.wet_walk != null
		var texture := _bake(layer.wet_walk, layer.ramp) if wet_sheet else _pose_texture(layer, &"walk" if _walking else &"idle")
		sprite.texture = texture
		sprite.visible = texture != null
		if wet_sheet:
			# a roupa molhada só tem a folha de andar: parada usa o quadro 0
			sprite.hframes = WalkAnimator.FRAMES
			sprite.vframes = DIRECTIONS
			sprite.frame = row * WalkAnimator.FRAMES + (animator.frame if _walking else 0)
		elif _walking:
			sprite.hframes = WalkAnimator.FRAMES
			sprite.vframes = DIRECTIONS
			sprite.frame = row * WalkAnimator.FRAMES + animator.frame
		else:
			sprite.hframes = 1
			sprite.vframes = DIRECTIONS
			sprite.frame = row
	pose_changed.emit()
