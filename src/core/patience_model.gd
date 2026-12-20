class_name PatienceModel
extends RefCounted
## Paciência da mãe (lógica pura). Vai de 0 a max; em zero o dia acaba.

signal changed(value: float, delta: float, reason: StringName)

var max_value: float
var value: float

func _init(max_v: float = 100.0, start: float = 100.0) -> void:
	max_value = max_v
	value = clampf(start, 0.0, max_v)

func reset(start: float) -> void:
	var old := value
	value = clampf(start, 0.0, max_value)
	changed.emit(value, value - old, &"reset")

## Soma (ou subtrai, se negativo) paciência. `reason` identifica a causa (para HUD/logs).
func change(amount: float, reason: StringName = &"") -> void:
	var old := value
	value = clampf(value + amount, 0.0, max_value)
	if not is_equal_approx(old, value):
		changed.emit(value, value - old, reason)

## Desgaste pelo passar do tempo.
func decay(game_minutes: float, per_game_hour: float) -> void:
	change(-per_game_hour / 60.0 * game_minutes, &"time")

func is_zero() -> bool:
	return value <= 0.0

func ratio() -> float:
	return value / max_value
