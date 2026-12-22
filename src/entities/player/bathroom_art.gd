class_name BathroomArt
extends RefCounted
## Monta a criança no banheiro (arte do PR #89): de COSTAS na banqueta (a aparência normal virada para
## cima + as mãos e o item do gesto) e o REFLEXO no espelho (a criança de frente sem braços + o gesto
## do reflexo, recortada no espelho). Os dois usam o mesmo índice de quadro (4 quadros a 6 fps).
## Para lavar as mãos, as mãos são desenhadas ANTES do tronco (ficam à frente da pia, não nas costas).
## Os PNG do reflexo já vêm do lado certo: nada de inversão horizontal.

const FOLDER := "res://assets/sprites/characters/player/accessory/pracinha/char_player_%s_%s.png"
const FRAME := Vector2i(24, 32)
const FRAMES := 4
const GESTURE := {&"maos": &"maos", &"rosto": &"rosto", &"toalha": &"secar", &"dentes": &"dentes", &"cabelo": &"pente"}
const MIRROR := Rect2i(19, 13, 34, 27)       # o recorte do espelho (coordenadas da sala)
const MIRROR_FRAME_AT := Vector2i(24, 14)    # onde fica o quadro frontal da criança
const BACK_AT := Vector2(24, 53)             # o canto do quadro de costas, com os pés em (36,85)
const BASE_FEET := Vector2(36, 85)           # em cima da banqueta
const FLOOR_FEET := Vector2(36, 103)         # no chão, em frente à banqueta

static var _strips: Dictionary = {}
static var _tex: Dictionary = {}

static func _art(gesture: StringName, side: String) -> Texture2D:
	var key := "%s_%s" % [gesture, side]
	if not _tex.has(key):
		_tex[key] = load(FOLDER % [gesture, side])
	return _tex[key]

static func exists(step: StringName) -> bool:
	return GESTURE.has(step) and ResourceLoader.exists(FOLDER % [GESTURE[step], "costas"])

static func clear_cache() -> void:
	_strips.clear()

static func _key(kind: String, step: StringName) -> String:
	return "%s|%s|%s|%s|%s" % [kind, step, JSON.stringify(GameState.look.to_dict()), GameState.chinelo.state, GameState.condition.wet]

## O quadro de uma camada "parada" na linha `row` (0 = frente, 3 = costas), cópia para pintar.
static func _rest_frame(texture: Texture2D, row: int) -> Image:
	var img: Image = texture.get_image().duplicate()
	img.convert(Image.FORMAT_RGBA8)
	return img.get_region(Rect2i(0, row * FRAME.y, FRAME.x, FRAME.y))

## A criança de costas, em repouso, com a aparência escolhida.
static func back_base() -> Image:
	var appearance := GameState.appearance()
	var out := Image.create(FRAME.x, FRAME.y, false, Image.FORMAT_RGBA8)
	for layer in appearance.layers:
		if layer.id == &"accessory":
			continue
		var texture: Texture2D = layer.idle
		var by_state: Dictionary = layer.variants.get(GameState.chinelo.state, {})
		if by_state.has(&"idle"):
			texture = by_state[&"idle"]
		if layer.id == &"outfit" and GameState.condition.wet and layer.wet_walk != null:
			texture = layer.wet_walk
		if texture == null:
			continue
		var img := _rest_frame(texture, 3)
		var targets := appearance.targets_for(layer.ramp)
		if not targets.is_empty():
			img = PaletteSwap.apply(img, CharacterPalette.keys_for(layer.ramp), targets)
		out.blend_rect(img, Rect2i(Vector2i.ZERO, FRAME), Vector2i.ZERO)
	return out

static func _skin(img: Image) -> Image:
	var skin := PackedColorArray(GameState.appearance().skin_ramp)
	return PaletteSwap.apply(img, CharacterPalette.keys_for(&"skin"), skin)

## A faixa 96×32 do gesto da etapa, de costas: as mãos antes do tronco só em "maos".
static func back_strip(step: StringName) -> Texture2D:
	var key := _key("costas", step)
	if _strips.has(key):
		return _strips[key]
	var base := back_base()
	var hands: Image = _art(GESTURE[step], "costas").get_image().duplicate()
	hands.convert(Image.FORMAT_RGBA8)
	hands = _skin(hands)
	var out := Image.create(FRAME.x * FRAMES, FRAME.y, false, Image.FORMAT_RGBA8)
	for f in FRAMES:
		var at := Vector2i(f * FRAME.x, 0)
		var piece := Rect2i(f * FRAME.x, 0, FRAME.x, FRAME.y)
		if step == &"maos":
			out.blend_rect(hands, piece, at)                  # as mãos primeiro...
			out.blend_rect(base, Rect2i(Vector2i.ZERO, FRAME), at)    # ...e o tronco por cima
		else:
			out.blend_rect(base, Rect2i(Vector2i.ZERO, FRAME), at)
			out.blend_rect(hands, piece, at)
	_strips[key] = ImageTexture.create_from_image(out)
	return _strips[key]

## O reflexo no espelho: 4 quadros de 34×27 (o recorte (19,13,34,27) com a criança de frente em (24,14)).
static func mirror_strip(step: StringName) -> Texture2D:
	var key := _key("reflexo", step)
	if _strips.has(key):
		return _strips[key]
	var front := SnackArt.rest_base()                        # de frente, sem braços (corpo_lanche)
	var hands: Image = _art(GESTURE[step], "reflexo").get_image().duplicate()
	hands.convert(Image.FORMAT_RGBA8)
	hands = _skin(hands)
	var out := Image.create(MIRROR.size.x * FRAMES, MIRROR.size.y, false, Image.FORMAT_RGBA8)
	var shift := MIRROR_FRAME_AT - MIRROR.position              # (5,1): onde o quadro cai dentro do recorte
	for f in FRAMES:
		var at := Vector2i(f * MIRROR.size.x, 0)
		var canvas := Image.create(MIRROR.size.x, MIRROR.size.y, false, Image.FORMAT_RGBA8)
		canvas.blend_rect(front, Rect2i(Vector2i.ZERO, FRAME), shift)
		canvas.blend_rect(hands, Rect2i(f * FRAME.x, 0, FRAME.x, FRAME.y), shift)
		out.blend_rect(canvas, Rect2i(Vector2i.ZERO, MIRROR.size), at)
	_strips[key] = ImageTexture.create_from_image(out)
	return _strips[key]
