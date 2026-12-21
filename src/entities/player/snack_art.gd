class_name SnackArt
extends RefCounted
## Monta os gestos de lanche da criança (arte do PR #86): cada gesto tem quatro quadros frontais de
## 24×32 (só as mãos e o item). A base é o `corpo_lanche` (sem braços); por cima ficam, em repouso
## frontal, o calçado (pelo estado do chinelo), a camiseta (seca ou molhada), os olhos e o cabelo da
## aparência ativa, e por último o gesto. A pele das duas artes usa as cores-chave da rampa de pele.
## Resultado: uma faixa 96×32 por gesto, em cache por aparência, estado do chinelo e roupa molhada.

const FOLDER := "res://assets/sprites/characters/player/accessory/lanche/char_player_lanche_%s.png"
const FRAME := Vector2i(24, 32)
const FRAMES := 4
const BODY := "corpo_lanche"

static var _tex: Dictionary = {}
static var _strips: Dictionary = {}

static func _art(name: String) -> Texture2D:
	if not _tex.has(name):
		_tex[name] = load(FOLDER % name)
	return _tex[name]

static func exists(gesture: StringName) -> bool:
	return ResourceLoader.exists(FOLDER % gesture)

static func clear_cache() -> void:
	_strips.clear()

static func _key(gesture: StringName) -> String:
	return "%s|%s|%s|%s" % [gesture, JSON.stringify(GameState.look.to_dict()), GameState.chinelo.state,
			GameState.condition.wet if GameState.condition != null else false]

## O primeiro quadro (24×32) de uma faixa de camada frontal em repouso (a linha de baixo, para a frente).
static func _front(texture: Texture2D) -> Image:
	var img: Image = texture.get_image().duplicate()          # cópia: get_image() devolve a imagem em cache
	img.convert(Image.FORMAT_RGBA8)
	return img.get_region(Rect2i(0, 0, FRAME.x, FRAME.y))

## A criança de frente, em repouso, sem braços: corpo_lanche + calçado + camiseta + olhos + cabelo.
static func rest_base() -> Image:
	var appearance := GameState.appearance()
	var skin := PackedColorArray(appearance.skin_ramp)
	var body_img: Image = _art(BODY).get_image().duplicate()
	var out := Image.create(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	body_img.convert(Image.FORMAT_RGBA8)
	out.blend_rect(PaletteSwap.apply(body_img, CharacterPalette.keys_for(&"skin"), skin), Rect2i(Vector2i.ZERO, FRAME), Vector2i.ZERO)
	var wet: bool = GameState.condition != null and GameState.condition.wet
	for layer in appearance.layers:
		if layer.id in [&"body", &"accessory"]:
			continue
		var texture: Texture2D = layer.idle
		var by_state: Dictionary = layer.variants.get(GameState.chinelo.state, {})
		if by_state.has(&"idle"):
			texture = by_state[&"idle"]
		if layer.id == &"outfit" and wet and layer.wet_walk != null:
			texture = layer.wet_walk              # a camiseta molhada (o quadro de baixo, parado)
		if texture == null:
			continue
		var img := _front(texture)
		var targets := appearance.targets_for(layer.ramp)
		if not targets.is_empty():
			img = PaletteSwap.apply(img, CharacterPalette.keys_for(layer.ramp), targets)
		out.blend_rect(img, Rect2i(Vector2i.ZERO, FRAME), Vector2i.ZERO)
	return out

## A faixa 96×32 do gesto, com a criança (corpo e roupa) montada em cada quadro.
static func strip(gesture: StringName) -> Texture2D:
	var key := _key(gesture)
	if _strips.has(key):
		return _strips[key]
	var base := rest_base()
	var skin := PackedColorArray(GameState.appearance().skin_ramp)
	var src: Image = _art(String(gesture)).get_image().duplicate()
	src.convert(Image.FORMAT_RGBA8)
	var hands := PaletteSwap.apply(src, CharacterPalette.keys_for(&"skin"), skin)    # sem isso as mãos ficam magenta
	var out := Image.create(FRAME.x * FRAMES, FRAME.y, false, Image.FORMAT_RGBA8)
	for f in FRAMES:
		out.blend_rect(base, Rect2i(Vector2i.ZERO, FRAME), Vector2i(f * FRAME.x, 0))
		out.blend_rect(hands, Rect2i(f * FRAME.x, 0, FRAME.x, FRAME.y), Vector2i(f * FRAME.x, 0))
	_strips[key] = ImageTexture.create_from_image(out)
	return _strips[key]
