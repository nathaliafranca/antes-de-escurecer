class_name MotherSummons
extends RefCounted
## Chamado da mãe no portão (lógica pura): o jogador tem uma janela de tempo para ir até lá.

signal started(window: float)
signal answered
signal expired

var active := false
## Segundos que ainda restam para atender.
var remaining := 0.0

func start(window_seconds: float) -> void:
	active = true
	remaining = window_seconds
	started.emit(window_seconds)

func tick(delta: float) -> void:
	if not active:
		return
	remaining -= delta
	if remaining <= 0.0:
		active = false
		remaining = 0.0
		expired.emit()

## O jogador chegou ao portão. true se havia um chamado ativo.
func answer() -> bool:
	if not active:
		return false
	active = false
	answered.emit()
	return true

func reset() -> void:
	active = false
	remaining = 0.0
