class_name EnergyModel
extends RefCounted
## A energia da criança (lógica pura), separada da paciência da mãe. Gasta devagar andando e volta
## com água, frutas, comida, doces e picolé. Nunca prende o jogo: com a energia no fim a criança só
## anda um pouco mais devagar (e pede um lanche). Valores provisórios em balance.tres.

signal changed

var max_value := 100.0
var value := 100.0
## Quanto gasta por segundo andando.
var walk_drain := 0.25
## Multiplicador de velocidade com a energia zerada (1 = sem efeito).
var empty_speed := 0.8
## Células exibidas na barra (ui_energia tem 10).
const CELLS := 10
## Abaixo disto a barra pisca e a criança avisa que está cansada.
const LOW := 25.0

func is_low() -> bool:
	return value <= LOW

## Gasto por esforço (brincar, regar...): nunca deixa negativo.
func spend(amount: float) -> void:
	_apply_value(value - amount)

func reset() -> void:
	value = max_value
	changed.emit()

## Acorda com `amount` de energia (o jogo de verdade começa abaixo do máximo).
func wake_up(amount: float) -> void:
	_apply_value(amount)

func drain_walk(seconds: float) -> void:
	_apply_value(value - seconds * walk_drain)

## Recupera `amount` (nunca passa do máximo). Devolve quanto realmente recuperou.
func recover(amount: float) -> float:
	var before := value
	_apply_value(value + amount)
	return value - before

func is_empty() -> bool:
	return value <= 0.0

func is_full() -> bool:
	return value >= max_value

## 0 a CELLS: quantas células acesas.
func cells() -> int:
	return ceili(value / max_value * CELLS - 0.0001) if value > 0.0 else 0

func speed_multiplier() -> float:
	return empty_speed if is_empty() else 1.0

func _apply_value(v: float) -> void:
	var clamped := clampf(v, 0.0, max_value)
	if not is_equal_approx(clamped, value):
		value = clamped
		changed.emit()
