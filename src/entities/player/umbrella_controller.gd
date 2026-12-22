class_name UmbrellaController
extends Node
## O guarda-chuva amarelo (PR #89): aparece quando a criança está na rua e chove, animado a 5 fps, e some dentro de
## casa, sem chuva, durante gestos que exigem as mãos (lanche, regador, saco, sacola, item na mão, brincadeiras da
## pracinha) e em qualquer cena. A arte tem 40×40 (4 quadros), alinhada aos pés e deslocada 8 px para a esquerda e para
## cima da origem de desenho da criança; a mão que segura o cabo (char_player_segurar_haste, pose de frente) leva a
## pele escolhida. Só enfeita: não muda quanto a criança se molha. Poses de lado e de costas da mão: pedido de arte.

const TEX_UMBRELLA: Texture2D = preload("res://assets/fx/pracinha/fx_guarda_chuva.png")
const TEX_HAND: Texture2D = preload("res://assets/sprites/characters/player/accessory/pracinha/char_player_segurar_haste.png")
const FPS := 5.0
const UMBRELLA_AT := Vector2(-20, -40)          # canto da arte, em relação aos pés (a criança tem 24×32: -12,-32)
const HAND_AT := Vector2(-12, -32)

var _street: Street
var _umbrella: Sprite2D
var _hand: Sprite2D
var _t := 0.0
var shown := false

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.look_changed.connect(_recolor_hand)
	_attach.call_deferred()

func _attach() -> void:
	var player := _street.player
	_umbrella = Sprite2D.new()
	_umbrella.name = "GuardaChuva"
	_umbrella.texture = TEX_UMBRELLA
	_umbrella.hframes = 4
	_umbrella.centered = false
	_umbrella.position = UMBRELLA_AT
	_umbrella.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_umbrella.visible = false
	player.add_child(_umbrella)
	_hand = Sprite2D.new()
	_hand.name = "MaoNoCabo"
	_hand.centered = false
	_hand.position = HAND_AT
	_hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_hand.visible = false
	player.add_child(_hand)
	_recolor_hand()

## A mão com a rampa de pele da criança (a imagem do recurso é compartilhada: sempre uma cópia).
func _recolor_hand() -> void:
	if _hand == null:
		return
	var img := PaletteSwap.apply(TEX_HAND.get_image(), CharacterPalette.keys_for(&"skin"), GameState.look.skin_ramp())
	_hand.texture = ImageTexture.create_from_image(img)

## Deve aparecer agora? (a regra toda, para testes)
func wanted() -> bool:
	var player := _street.player
	if player == null or not GameState.weather.raining or GameState.area != AreaManager.STREET:
		return false
	if player.in_cutscene or GameState.sleeping:
		return false                                      # gestos, brincadeiras e cenas
	if player.carry != null and player.carry.is_shown():
		return false                                      # saco, regador ou sacola nas mãos
	if GameState.held_item != &"":
		return false                                      # item escolhido nas teclas 1–9
	var snack := _street.get_node_or_null("SnackAnimator") as SnackAnimator
	if snack != null and snack.playing:
		return false
	return true

func _process(delta: float) -> void:
	if _umbrella == null:
		return
	_t += delta
	shown = wanted()
	_umbrella.visible = shown
	if shown:
		_umbrella.frame = int(_t * FPS) % 4
	# a mão do cabo só existe na pose de frente (as outras direções aguardam arte)
	_hand.visible = shown and _street.player.facing == Vector2.DOWN
