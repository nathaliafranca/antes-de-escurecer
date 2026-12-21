class_name PlayerCondition
extends RefCounted
## Como a criança está (lógica pura): molhada de chuva. Sobrevive às trocas de área e ao fim da
## chuva; só um novo dia (ou, no futuro, um jeito de se secar: `dry()`) a limpa.

signal changed

var wet := false
## Pé sujo de andar na rua (a mãe reclama no sofá).
var feet_dirty := false
## Dedão machucado (gol de chinelo): manca até passar mertiolate; some só no dia seguinte.
var toe_hurt := false
var _walked := 0.0
var _exposure := 0.0

## Tempo na chuva (segundos) até a roupa ficar molhada. Devolve true se acabou de molhar.
func rain_exposure(seconds: float, needed: float) -> bool:
	if wet:
		return false
	_exposure += seconds
	if _exposure >= needed:
		wet = true
		changed.emit()
		return true
	return false

## Se secar (gancho para uma mecânica futura: toalha, sol, trocar de roupa).
func dry() -> void:
	_exposure = 0.0
	if wet:
		wet = false
		changed.emit()

## Andou `seconds` na rua; depois de `needed` segundos os pés ficam sujos.
func walk_outdoors(seconds: float, needed: float) -> void:
	if feet_dirty:
		return
	_walked += seconds
	if _walked >= needed:
		feet_dirty = true
		changed.emit()

## Anda mais devagar com o dedão machucado.
const TOE_LIMP := 0.9

func speed_multiplier() -> float:
	return TOE_LIMP if toe_hurt else 1.0

func hurt_toe() -> void:
	if not toe_hurt:
		toe_hurt = true
		changed.emit()

## Mertiolate (ou curativo): o dedão sara.
func treat_toe() -> void:
	if toe_hurt:
		toe_hurt = false
		changed.emit()

func clean_feet() -> void:
	_walked = 0.0
	if feet_dirty:
		feet_dirty = false
		changed.emit()

func reset() -> void:
	treat_toe()
	clean_feet()
	dry()
