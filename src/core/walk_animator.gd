class_name WalkAnimator
extends RefCounted
## Ciclo de andar (lógica pura): 4 quadros a 8 FPS, conforme o contrato de arte.

const FRAMES := 4
const FPS := 8.0

var frame := 0
var _elapsed := 0.0

## `speed_scale` < 1 deixa o ciclo mais lento (ex.: chinelo arrebentado).
func advance(delta: float, speed_scale: float = 1.0) -> void:
	_elapsed += delta * speed_scale
	var step := 1.0 / FPS
	while _elapsed >= step:
		_elapsed -= step
		frame = (frame + 1) % FRAMES

func reset() -> void:
	frame = 0
	_elapsed = 0.0
