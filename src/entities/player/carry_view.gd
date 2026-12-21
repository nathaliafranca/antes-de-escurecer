class_name CarryView
extends Node2D
## Mostra na mão do jogador o item que ele carrega (ex.: o saco de lixo). Segue o inventário, então
## continua igual ao trocar de área. Respeita as 4 direções: de costas o item fica atrás do corpo.
## Irmão do PlayerVisual (não é uma camada de roupa), e some durante cenas com clipe.

var visual: PlayerVisual
var _sprite: Sprite2D
var _held: CarryItem
var _suppressed := false

func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	visual = get_parent().get_node("Visual") as PlayerVisual
	GameState.inventory.changed.connect(refresh)
	visual.pose_changed.connect(refresh)
	refresh()

## Esconde o item da mão (a sequência de jogar o lixo desenha o item por conta própria).
func suppress(on: bool) -> void:
	_suppressed = on
	refresh()

func held() -> CarryItem:
	return _held

func is_shown() -> bool:
	return _sprite != null and _sprite.visible

func refresh() -> void:
	if _sprite == null or visual == null:
		return
	_held = CarryRegistry.held(GameState.inventory)
	_sprite.visible = _held != null and not _suppressed and not visual.clip_active
	if _held == null:
		return
	var facing := visual.facing()
	_sprite.texture = _held.texture
	_sprite.offset = Vector2(-_held.texture.get_width() / 2.0, 0)
	# acompanha o balanço do corpo: nos quadros 1 e 3 do andar o corpo sobe 1 px
	var bob := -1.0 if visual.is_walking() and visual.animator.frame % 2 == 1 else 0.0
	_sprite.position = visual.position + _held.hand_for(facing) + Vector2(0, bob)
	# atrás do corpo = antes do Visual na árvore; na frente = depois
	var in_front_of_body := get_index() > visual.get_index()
	if _held.is_behind(facing) == in_front_of_body:
		get_parent().move_child(self, visual.get_index())   # troca de lugar com o Visual
