class_name MinigameArt
extends RefCounted
## A arte das brincadeiras (PR #67): carrega com cache e monta os gestos da criança com as cores da
## escolha de personagem. As faixas `fx_gesto_*` (24×32, 4 quadros) trazem só os membros: a pele
## (EFA979) vira a pele escolhida, a roupa (F6B94F) vira a cor da camiseta, e por cima vai o centro
## (cabeça e tronco) do quadro de andar, coluna 1, da criança montada (rects 0,0,24,19 + 8,19,8,6 +
## 7,25,10,2). De costas para chutar e pular; de frente nos demais.

const FX := "res://assets/fx/brincar/"
const SKIN_KEY := Color("EFA979")
const CLOTH_KEY := Color("F6B94F")
## Cor principal de cada camiseta (a que fica no lugar do amarelo da arte).
const CLOTH_COLORS := {&"sol": Color("F6B94F"), &"pitanga": Color("D35640"), &"mar": Color("36ADAC")}
const CENTER_RECTS: Array[Rect2i] = [Rect2i(0, 0, 24, 19), Rect2i(8, 19, 8, 6), Rect2i(7, 25, 10, 2)]
const BACK_GESTURES: Array[StringName] = [&"chutar", &"pular"]
const ROW_FRONT := 0
const ROW_BACK := 3

static var _tex: Dictionary = {}
static var _strips: Dictionary = {}
static var _walk: Dictionary = {}

static func tex(path: String) -> Texture2D:
	if not _tex.has(path):
		_tex[path] = load(path)
	return _tex[path]

static func fx(name: String) -> Texture2D:
	return tex("%s%s.png" % [FX, name])

static func _look_key() -> String:
	return JSON.stringify(GameState.look.to_dict())

## A criança de agora, andando (96×128), com as cores da escolha.
static func walk_sheet() -> Texture2D:
	var key := _look_key()
	if not _walk.has(key):
		var a := GameState.appearance()
		_walk[key] = KidSprites.sheet(a, a.skin_ramp, a.hair_ramp, &"walk")
	return _walk[key]

## A faixa do gesto (96×32, 4 quadros) já com pele, roupa e centro da criança escolhida.
static func gesture(name: StringName) -> Texture2D:
	var key := "%s|%s" % [name, _look_key()]
	if _strips.has(key):
		return _strips[key]
	var src: Image = fx("fx_gesto_%s" % name).get_image().duplicate()      # cópia: não pintar a imagem em cache
	src.convert(Image.FORMAT_RGBA8)
	var look := GameState.look
	var skin: Color = look.skin_ramp()[1]
	var cloth: Color = CLOTH_COLORS.get(look.outfit_id(), CLOTH_KEY)
	for y in src.get_height():
		for x in src.get_width():
			var p := src.get_pixel(x, y)
			if p.a == 0.0:
				continue
			if p.is_equal_approx(SKIN_KEY):
				src.set_pixel(x, y, Color(skin, 1.0))
			elif p.is_equal_approx(CLOTH_KEY):
				src.set_pixel(x, y, Color(cloth, 1.0))
	var walk: Image = walk_sheet().get_image()
	var row := ROW_BACK if name in BACK_GESTURES else ROW_FRONT
	var center := walk.get_region(Rect2i(24, row * 32, 24, 32))
	for f in 4:
		for r in CENTER_RECTS:
			src.blend_rect(center, r, Vector2i(f * 24 + r.position.x, r.position.y))
	_strips[key] = ImageTexture.create_from_image(src)
	return _strips[key]

static func clear_cache() -> void:
	_strips.clear()
	_walk.clear()
