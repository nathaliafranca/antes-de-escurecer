class_name Typewriter
extends RefCounted
## Efeito de digitação gradual (lógica pura): quantos caracteres já aparecem.

var total := 0
var visible := 0
var chars_per_second := 40.0
var _accumulated := 0.0

## Começa um texto de `total_chars`. `cps` <= 0 mostra tudo na hora.
func start(total_chars: int, cps: float) -> void:
	total = total_chars
	chars_per_second = cps
	_accumulated = 0.0
	visible = total if cps <= 0.0 else 0

func advance(delta: float) -> void:
	if is_done():
		return
	_accumulated += delta * chars_per_second
	var whole := int(_accumulated)
	if whole > 0:
		_accumulated -= whole
		visible = mini(total, visible + whole)

func complete() -> void:
	visible = total

func is_done() -> bool:
	return visible >= total
