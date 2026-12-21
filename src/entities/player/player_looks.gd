class_name PlayerLooks
extends RefCounted
## Monta a aparência (camadas e rampas) de uma escolha `PlayerLook`, a partir da aparência base do
## jogo (data/character/player_default.tres): só trocam o cabelo, a camiseta, as rampas de cor e o
## clipe de dormir. Corpo, olhos, chinelo e acessórios são os mesmos. Resultado em cache.

const BASE: PlayerAppearance = preload("res://data/character/player_default.tres")
const ROOT := "res://assets/sprites/characters/player/"
const POSES: Array[StringName] = [&"idle", &"walk"]
const CLIPS: Array[StringName] = [&"sentar", &"consertar", &"comemorar", &"dormir"]

static var _cache: Dictionary = {}

static func appearance_for(look: PlayerLook) -> PlayerAppearance:
	if look == null:
		look = PlayerLook.legacy()
	var key := "%d_%d_%d_%d_%d" % [int(look.girl), look.skin, look.hair_style, look.hair_color, look.outfit]
	if _cache.has(key):
		return _cache[key]
	var a := PlayerAppearance.new()
	var layers: Array[CharacterLayer] = []
	for layer in BASE.layers:
		match layer.id:
			&"hair_front":
				layers.append(_hair_layer(layer, look.hair_style_id()))
			&"outfit":
				layers.append(_outfit_layer(layer, look.outfit_id()))
			&"body", &"eyes":
				layers.append(_with_sleep(layer))
			_:
				layers.append(layer)
	a.layers = layers
	a.skin_ramp = look.skin_ramp()
	a.hair_ramp = look.hair_ramp()
	a.eye_ramp = BASE.eye_ramp
	_cache[key] = a
	return a

static func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

## Pasta e prefixo dos arquivos de um cabelo: o cacheado é o do jogo; os novos ficam em turma/.
static func _hair_path(style: StringName, pose: StringName) -> String:
	var folder := "hair_front/" if style == &"cacheado" and pose not in [&"dormir"] else "hair_front/turma/"
	return "%s%schar_player_hair_front_%s_%s.png" % [ROOT, folder, style, pose]

static func _hair_layer(base: CharacterLayer, style: StringName) -> CharacterLayer:
	var l := base.duplicate() as CharacterLayer
	l.idle = _tex(_hair_path(style, &"idle"))
	l.walk = _tex(_hair_path(style, &"walk"))
	var clips := {}
	for c in CLIPS:
		var t := _tex(_hair_path(style, c))
		if t != null:
			clips[c] = t
	l.clips = clips
	return l

static func _outfit_path(outfit: StringName, pose: String) -> String:
	if outfit == &"sol":
		return "%soutfit/char_player_outfit_sol_%s.png" % [ROOT, pose]
	return "%soutfit/turma/char_player_outfit_%s_%s.png" % [ROOT, outfit, pose]

static func _outfit_layer(base: CharacterLayer, outfit: StringName) -> CharacterLayer:
	var l := base.duplicate() as CharacterLayer
	l.idle = _tex(_outfit_path(outfit, "idle"))
	l.walk = _tex(_outfit_path(outfit, "walk"))
	if outfit == &"sol":
		l.wet_walk = base.wet_walk
	else:
		l.wet_walk = _tex("%soutfit/turma/char_player_outfit_%s_molhada_walk.png" % [ROOT, outfit])
	var clips := {}
	for c in [&"sentar", &"consertar", &"comemorar"]:
		var t := _tex(_outfit_path(outfit, String(c)))
		if t != null:
			clips[c] = t
	l.clips = clips
	return l

## Corpo e olhos ganham o clipe de dormir (a arte nova); o resto fica igual.
static func _with_sleep(base: CharacterLayer) -> CharacterLayer:
	var l := base.duplicate() as CharacterLayer
	var folder := "body" if base.id == &"body" else "eyes"
	var name := "base" if base.id == &"body" else "padrao"
	var t := _tex("%s%s/turma/char_player_%s_%s_dormir.png" % [ROOT, folder, folder, name])
	var clips := base.clips.duplicate()
	if t != null:
		clips[&"dormir"] = t
	l.clips = clips
	return l
