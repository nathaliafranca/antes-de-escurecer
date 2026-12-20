class_name ChineloQuest
extends RefCounted
## Missão do chinelo arrebentado (lógica pura).
## idle (chinelo bom) → broken (arrebentou: mais lento, procurar prego) → fixed (consertado).

signal state_changed(new_state: StringName)

const IDLE := &"idle"
const BROKEN := &"broken"
const FIXED := &"fixed"
const NAIL := &"prego"

var state: StringName = IDLE
## Só conta o tempo andando depois que um jogo/dia começou (reset()).
var armed := false
var break_after_walk_seconds: float
var broken_speed_multiplier: float

var _walked := 0.0

func _init(break_after: float = 20.0, speed_multiplier: float = 0.6) -> void:
	break_after_walk_seconds = break_after
	broken_speed_multiplier = speed_multiplier

func reset() -> void:
	state = IDLE
	_walked = 0.0
	armed = true
	state_changed.emit(state)

## Chamado enquanto o jogador anda.
func on_walked(seconds: float) -> void:
	if not armed or state != IDLE:
		return
	_walked += seconds
	if _walked >= break_after_walk_seconds:
		_set_state(BROKEN)

## Tenta consertar com um prego do inventário. Devolve true se conseguiu.
func repair(inventory: Inventory) -> bool:
	if state != BROKEN or not inventory.has(NAIL):
		return false
	inventory.remove(NAIL)
	_set_state(FIXED)
	return true

func speed_multiplier() -> float:
	return broken_speed_multiplier if state == BROKEN else 1.0

func _set_state(new_state: StringName) -> void:
	state = new_state
	state_changed.emit(state)
