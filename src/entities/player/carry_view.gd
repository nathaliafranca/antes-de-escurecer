class_name CarryView
extends Node2D
## Mostra o item que o jogador carrega (saco de lixo, sacola...) como uma camada de sobreposição
## sincronizada com o andar do personagem. Segue o inventário, então continua igual ao trocar de
## área, e não mexe na roupa nem na customização. De costas fica atrás do corpo.
## Irmão do PlayerVisual (não é uma camada de roupa). Some durante cenas com clipe.
## Também mostra o braço do arremesso (TrashSequence), com a pele do jogador.

const FRAME := Vector2i(24, 32)
## Cores de pele da arte do braço (fixas) → posições da rampa de pele do jogador.
const ARM_SKIN_DARK := Color("D98C61")
const ARM_SKIN_LIGHT := Color("FFCCA0")

var visual: PlayerVisual
var _sprite: Sprite2D
var _hand_sprite: Sprite2D      # item pequeno na mão (sacolinha)
var _arm: Sprite2D
var _held: CarryItem
var _suppressed := false
var _arm_frame := -1
var _arm_baked: Dictionary = {}

func _ready() -> void:
	_sprite = _make_sprite(4)
	_hand_sprite = Sprite2D.new()
	_hand_sprite.centered = false
	_hand_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_hand_sprite)
	_arm = _make_sprite(4)
	visual = get_parent().get_node("Visual") as PlayerVisual
	GameState.inventory.changed.connect(refresh)
	visual.pose_changed.connect(refresh)
	refresh()

func _make_sprite(columns: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.centered = false
	s.offset = Vector2(-FRAME.x / 2.0, -FRAME.y)
	s.hframes = columns
	s.vframes = 4
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(s)
	return s

## Esconde o item da mão (o arremesso desenha o item por conta própria).
func suppress(on: bool) -> void:
	_suppressed = on
	refresh()

## Mostra o quadro `frame` (0 a 3) do braço do arremesso; -1 esconde o braço.
func show_arm(frame: int) -> void:
	_arm_frame = frame
	refresh()

func held() -> CarryItem:
	return _held

func is_shown() -> bool:
	return (_sprite != null and _sprite.visible) or (_hand_sprite != null and _hand_sprite.visible)

func arm_visible() -> bool:
	return _arm != null and _arm.visible

func refresh() -> void:
	if _sprite == null or visual == null:
		return
	_held = CarryRegistry.held(GameState.inventory)
	var row := SpriteDirection.row_for(visual.facing())
	position = visual.position
	var show := _held != null and not _suppressed and not visual.clip_active
	_sprite.visible = show and _held.sheet != null
	_hand_sprite.visible = show and _held.sheet == null and _held.sprite != null
	if _hand_sprite.visible:
		var bob := -1.0 if visual.is_walking() and visual.animator.frame % 2 == 1 else 0.0
		_hand_sprite.texture = _held.sprite
		_hand_sprite.offset = Vector2(-_held.sprite.get_width() / 2.0, 0)
		_hand_sprite.position = _held.hands[row] + Vector2(0, bob)
	if _sprite.visible:
		_sprite.texture = _held.sheet
		var column: int = visual.animator.frame if visual.is_walking() else 0
		_sprite.frame = row * 4 + column
	var item := _held if _held != null and _held.arm_sheet != null else CarryRegistry.find(ChoreQuest.BAG)
	_arm.visible = _arm_frame >= 0 and item != null and item.arm_sheet != null and not visual.clip_active
	if _arm.visible:
		_arm.texture = _skin_baked(item.arm_sheet)
		var one_row := item.arm_sheet.get_height() <= FRAME.y          # ex.: regador vertendo (uma linha só)
		_arm.vframes = 1 if one_row else 4
		_arm.frame = _arm_frame if one_row else row * 4 + _arm_frame
	# atrás do corpo = antes do Visual na árvore (de costas); o braço sempre fica na frente
	var behind := _held != null and _held.is_behind(visual.facing()) and not _arm.visible
	var in_front := get_index() > visual.get_index()
	if behind == in_front:
		get_parent().move_child(self, visual.get_index())   # troca de lugar com o Visual

## A arte do braço usa duas cores fixas de pele; troca pelas da pele escolhida pelo jogador.
func _skin_baked(texture: Texture2D) -> Texture2D:
	var ramp := visual.appearance.skin_ramp
	if ramp.size() < 2:
		return texture
	var id := texture.get_instance_id()
	if not _arm_baked.has(id):
		var swapped := PaletteSwap.apply(texture.get_image(),
				PackedColorArray([ARM_SKIN_DARK, ARM_SKIN_LIGHT]),
				PackedColorArray([ramp[1], ramp[0].lightened(0.15)]))
		_arm_baked[id] = ImageTexture.create_from_image(swapped)
	return _arm_baked[id]
