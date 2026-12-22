class_name ChristmasStreetController
extends Node
## O Natal de 2005 no bairro (PR #90): Papai Noel subindo e descendo a escadinha da fachada, pisca-piscas diferentes
## em cada casa (acendem ao entardecer, com algumas lâmpadas queimadas na própria arte), estrelinhas da Venda Sol e, lá
## dentro, o pisca-pisca do teto e o gorro natalino do Seu Zé. Sem neve nem guirlanda: é verão. Tudo decorativo
## (sem colisão), ordenado pela base da fachada para não esconder a porta nem as pessoas. Coordenadas = as da rua
## (do protótipo art_source/natal); aparece a partir do dia de `christmas_street_day` (provisório).

const TEX_LADDER: Texture2D = preload("res://assets/fx/natal/fx_escadinha.png")        # 24×64
const TEX_NOEL: Texture2D = preload("res://assets/fx/natal/fx_noel.png")              # 8 quadros de 24×32
const TEX_HOUSE: Texture2D = preload("res://assets/fx/natal/fx_pisca_casa.png")       # 9 quadros de 160×36
const TEX_SHOP: Texture2D = preload("res://assets/fx/natal/fx_pisca_venda.png")       # 9 quadros de 192×26
const TEX_NEIGHBOR: Texture2D = preload("res://assets/fx/natal/fx_pisca_vizinha.png") # 9 quadros de 144×30
const TEX_STARS: Texture2D = preload("res://assets/fx/natal/fx_venda_estrelas.png")   # 192×24
const TEX_HAT: Texture2D = preload("res://assets/fx/natal/fx_gorro_seu_ze.png")       # 24×40 (pose frontal)
const LADDER_AT := Vector2(146, 76)
const NOEL_X := 146.0
const NOEL_FPS := 6.0
const FACADE_SORT_Y := 144.2                  # logo depois da base das fachadas (o cachorro usa 144.1)
const HOUSE_AT := Vector2(64, 86)
const SHOP_AT := Vector2(304, 87)
const NEIGHBOR_AT := Vector2(576, 85)
const STARS_AT := Vector2(304, 56)
const LIGHT_FPS := 4.0
const LIGHTS_ON_ALPHA := 0.25                 # as luzes do bairro (DuskModel.lights) passam disto: pisca-pisca ligado
## Dentro da Venda Sol (coordenadas do interior; o protótipo usa a tela com o interior em (64,24)).
const SHOP_LIGHTS_AT := Vector2(80, -1)
const SHOP_STARS_AT := Vector2(80, 13)
const HAT_TOP_LEFT := Vector2(-12, -42)       # em relação aos pés do Seu Zé: dois pixels acima da origem do sprite

var _street: Street
var _manager: AreaManager
var _t := 0.0
var _ladder: Sprite2D
var _noel: Sprite2D
var _house: Sprite2D
var _shop: Sprite2D
var _neighbor: Sprite2D
var _stars: Sprite2D
var _inside_lights: Sprite2D
var _inside_stars: Sprite2D
var _hat: Sprite2D
var _vendor: NpcActor
## Estado de teste/leitura: as luzes estão acesas agora?
var lights_on := false

func _ready() -> void:
	_street = get_parent() as Street
	_manager = _street.get_node("AreaManager") as AreaManager
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.day_started.connect(func(_d): _refresh_visibility())
	call_deferred("_populate")

func _sprite(texture: Texture2D, frames: int, top_left: Vector2, sort_y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = Vector2(top_left.x, sort_y)
	s.offset = Vector2(0, top_left.y - sort_y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s

func _add(node: Node) -> void:
	_street.add_child(node)
	_street.scenery_nodes.append(node)

func _populate() -> void:
	_ladder = _sprite(TEX_LADDER, 1, LADDER_AT, FACADE_SORT_Y)
	_add(_ladder)
	_noel = _sprite(TEX_NOEL, 8, Vector2(NOEL_X, 108.0), FACADE_SORT_Y + 0.05)
	_add(_noel)
	_house = _sprite(TEX_HOUSE, 9, HOUSE_AT, FACADE_SORT_Y + 0.1)
	_add(_house)
	_shop = _sprite(TEX_SHOP, 9, SHOP_AT, FACADE_SORT_Y + 0.1)
	_add(_shop)
	_neighbor = _sprite(TEX_NEIGHBOR, 9, NEIGHBOR_AT, FACADE_SORT_Y + 0.1)
	_add(_neighbor)
	_stars = _sprite(TEX_STARS, 1, STARS_AT, FACADE_SORT_Y + 0.1)
	_add(_stars)
	_refresh_visibility()

func decorated() -> bool:
	return ChristmasProgress.street_decorated(GameState.day)

func _refresh_visibility() -> void:
	var on := decorated()
	for n in [_ladder, _noel, _house, _shop, _neighbor, _stars]:
		if n != null:
			n.visible = on

## Quadro do pisca-pisca: apagado de dia; ligado, 4 quadros (1–4 coloridos ou 5–8 dourados), com `shift` de ritmo.
static func light_frame(on: bool, golden: bool, time: float, shift: int) -> int:
	if not on:
		return 0
	return 1 + (int(time * LIGHT_FPS) + shift) % 4 + (4 if golden else 0)

## Posição (y) do Papai Noel no quadro `n` da subida (0 a 31): sobe e desce dois pixels por passo.
static func noel_y(n: int) -> float:
	var k := n % 32
	return 108.0 - 2.0 * minf(k, 32 - k)

func _process(delta: float) -> void:
	if _noel == null:
		return
	if not GameClock.is_stopped():
		_t += delta
	var n := int(_t * NOEL_FPS) % 32
	_noel.frame = n % 8
	_noel.offset.y = noel_y(n) - _noel.position.y
	lights_on = DuskModel.lights(DuskModel.progress(GameClock.model.minutes)) > LIGHTS_ON_ALPHA
	_house.frame = light_frame(lights_on, false, _t, 0)
	_shop.frame = light_frame(lights_on, true, _t, 1)
	_neighbor.frame = light_frame(lights_on, false, _t, 2)
	if _inside_lights != null and is_instance_valid(_inside_lights):
		_inside_lights.frame = light_frame(true, false, _t, 0)
	if _hat != null and is_instance_valid(_hat) and _vendor != null and is_instance_valid(_vendor):
		_hat.visible = _vendor.current_row() == SpriteDirection.DOWN      # o gorro é da pose frontal

func _on_area_entered(area_id: StringName) -> void:
	_inside_lights = null
	_inside_stars = null
	_hat = null
	_vendor = null
	if area_id != &"mercearia" or not decorated():
		return
	var interior := _manager.interior
	var e := interior.entities
	_inside_lights = _sprite(TEX_SHOP, 9, SHOP_LIGHTS_AT, 0.0)
	_inside_lights.name = "pisca_venda_dentro"
	e.add_child(_inside_lights)
	_inside_stars = _sprite(TEX_STARS, 1, SHOP_STARS_AT, 0.0)
	_inside_stars.name = "estrelas_venda_dentro"
	e.add_child(_inside_stars)
	_vendor = interior.npcs.get(&"vendeiro") as NpcActor
	if _vendor != null:
		_hat = Sprite2D.new()
		_hat.name = "gorro_natalino"
		_hat.texture = TEX_HAT
		_hat.centered = false
		_hat.position = HAT_TOP_LEFT
		_hat.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_vendor.add_child(_hat)
