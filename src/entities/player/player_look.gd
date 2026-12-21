class_name PlayerLook
extends RefCounted
## A escolha de personagem da Nath (lógica pura, vai para o save): menina ou menino, tom de pele,
## cabelo, cor do cabelo e camiseta. Os números são índices das listas abaixo. Os tons seguem as
## rampas do pedido do Codex (PR #66, paleta Entardecer). `hair_color = -1` é o cabelo do jogo
## original (saves antigos e partida nova sem escolha): a aparência de antes, igualzinha.

signal changed

const GENDERS: Array[String] = ["Menina", "Menino"]
const SKIN_NAMES: Array[String] = ["Tom 1", "Tom 2", "Tom 3", "Tom 4"]
const HAIR_STYLES: Array[StringName] = [&"cacheado", &"marias", &"franja"]
const HAIR_STYLE_NAMES: Array[String] = ["Cacheado", "Maria-chiquinha", "Franja"]
const HAIR_COLOR_NAMES: Array[String] = ["Preto", "Castanho", "Mel"]
const OUTFITS: Array[StringName] = [&"sol", &"pitanga", &"mar"]
const OUTFIT_NAMES: Array[String] = ["Sol", "Pitanga", "Mar"]

## Cores finais (da mais clara para a mais escura), na ordem das cores-chave.
const SKIN_RAMPS: Array[Array] = [
	["FFCCA0", "EFA979", "B9704C", "754035"],
	["EFA979", "D98C61", "98563B", "542F30"],     # o tom do jogo original
	["D98C61", "B9704C", "754035", "38212B"],
	["B9704C", "98563B", "542F30", "38212B"],
]
const HAIR_RAMPS: Array[Array] = [
	["754035", "542F30", "38212B", "2A1F3A"],
	["B9704C", "98563B", "542F30", "38212B"],
	["F6B94F", "B66837", "98563B", "542F30"],
]
const LEGACY_HAIR: Array = ["98563B", "754035", "542F30", "38212B"]
const ROWS := 5

var girl := false
var skin := 1
var hair_style := 0
var hair_color := -1
var outfit := 0

## Como o jogo era antes da escolha (menino, cacheado, camiseta Sol).
static func legacy() -> PlayerLook:
	return PlayerLook.new()

func is_legacy() -> bool:
	return not girl and skin == 1 and hair_style == 0 and hair_color == -1 and outfit == 0

func copy() -> PlayerLook:
	var l := PlayerLook.new()
	l.girl = girl
	l.skin = skin
	l.hair_style = hair_style
	l.hair_color = hair_color
	l.outfit = outfit
	return l

## Os valores iniciais da tela de escolha (menina de maria-chiquinha, como na prévia do Codex).
static func starter() -> PlayerLook:
	var l := PlayerLook.new()
	l.girl = true
	l.skin = 2
	l.hair_style = 1
	l.hair_color = 1
	l.outfit = 1
	return l

func skin_ramp() -> PackedColorArray:
	return _colors(SKIN_RAMPS[clampi(skin, 0, SKIN_RAMPS.size() - 1)])

func hair_ramp() -> PackedColorArray:
	return _colors(LEGACY_HAIR if hair_color < 0 else HAIR_RAMPS[clampi(hair_color, 0, HAIR_RAMPS.size() - 1)])

func hair_style_id() -> StringName:
	return HAIR_STYLES[clampi(hair_style, 0, HAIR_STYLES.size() - 1)]

func outfit_id() -> StringName:
	return OUTFITS[clampi(outfit, 0, OUTFITS.size() - 1)]

## Quantas opções cada linha da tela tem: personagem, pele, cabelo, cor do cabelo e camiseta.
static func option_count(row: int) -> int:
	return [GENDERS.size(), SKIN_NAMES.size(), HAIR_STYLES.size(), HAIR_COLOR_NAMES.size(), OUTFITS.size()][row]

func option_index(row: int) -> int:
	match row:
		0:
			return 0 if girl else 1
		1:
			return skin
		2:
			return hair_style
		3:
			return maxi(hair_color, 0)
		4:
			return outfit
	return 0

func option_name(row: int) -> String:
	match row:
		0:
			return GENDERS[option_index(0)]
		1:
			return SKIN_NAMES[skin]
		2:
			return HAIR_STYLE_NAMES[hair_style]
		3:
			return HAIR_COLOR_NAMES[maxi(hair_color, 0)]
		4:
			return OUTFIT_NAMES[outfit]
	return ""

## Muda uma linha (passo -1 ou +1, dando a volta). Trocar de personagem sugere cabelo e camiseta.
func step(row: int, delta: int) -> void:
	var n := option_count(row)
	var i := posmod(option_index(row) + delta, n)
	match row:
		0:
			girl = i == 0
			hair_style = 1 if girl else 0
			outfit = 1 if girl else 0
		1:
			skin = i
		2:
			hair_style = i
		3:
			hair_color = i
		4:
			outfit = i
	changed.emit()

func set_outfit(i: int) -> void:
	outfit = clampi(i, 0, OUTFITS.size() - 1)
	changed.emit()

func to_dict() -> Dictionary:
	return {"girl": girl, "skin": skin, "hair": hair_style, "hair_color": hair_color, "outfit": outfit}

func from_dict(d: Dictionary) -> void:
	girl = bool(d.get("girl", false))
	skin = clampi(int(d.get("skin", 1)), 0, SKIN_RAMPS.size() - 1)
	hair_style = clampi(int(d.get("hair", 0)), 0, HAIR_STYLES.size() - 1)
	hair_color = clampi(int(d.get("hair_color", -1)), -1, HAIR_RAMPS.size() - 1)
	outfit = clampi(int(d.get("outfit", 0)), 0, OUTFITS.size() - 1)
	changed.emit()

static func _colors(hexes: Array) -> PackedColorArray:
	var out := PackedColorArray()
	for h in hexes:
		out.append(Color(String(h)))
	return out
