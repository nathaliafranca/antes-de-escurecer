class_name PlayerCondition
extends RefCounted
## Como a criança está (lógica pura): molhada de chuva. Sobrevive às trocas de área e ao fim da
## chuva; só um novo dia (ou, no futuro, um jeito de se secar: `dry()`) a limpa.

signal changed

var wet := false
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

func reset() -> void:
	dry()
