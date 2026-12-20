class_name ChoreQuest
extends RefCounted
## Tarefa da mãe (lógica pura): levar o lixo. Reinicia a cada dia.
## NOT_ASKED → ASKED (recebeu o saco) → DONE (jogou na lixeira) → REWARDED (contou pra mãe).

signal state_changed(new_state: StringName)

const NOT_ASKED := &"not_asked"
const ASKED := &"asked"
const DONE := &"done"
const REWARDED := &"rewarded"
const BAG := &"saco_lixo"

var state: StringName = NOT_ASKED

func reset() -> void:
	state = NOT_ASKED
	state_changed.emit(state)

## A mãe entrega o saco de lixo. Falha se o inventário não tiver espaço.
func ask(inventory: Inventory) -> bool:
	if state != NOT_ASKED or not inventory.add(BAG):
		return false
	_set_state(ASKED)
	return true

func throw_bag(inventory: Inventory) -> bool:
	if state != ASKED or not inventory.has(BAG):
		return false
	inventory.remove(BAG)
	_set_state(DONE)
	return true

## Contar pra mãe que levou o lixo. true = ganhou o reconhecimento (paciência).
func report() -> bool:
	if state != DONE:
		return false
	_set_state(REWARDED)
	return true

func _set_state(new_state: StringName) -> void:
	state = new_state
	state_changed.emit(state)
