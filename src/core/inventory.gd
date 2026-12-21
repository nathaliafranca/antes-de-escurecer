class_name Inventory
extends RefCounted
## Inventário simples (lógica pura): id do item → quantidade, com limite de espaços.
## Um "espaço" é um tipo de item diferente; a quantidade de cada um é ilimitada.

signal changed

var capacity: int
var _stacks: Dictionary = {}

func _init(slots: int = 6) -> void:
	capacity = slots

func add(item_id: StringName, quantity: int = 1) -> bool:
	if quantity <= 0:
		return false
	if not _stacks.has(item_id) and _stacks.size() >= capacity:
		return false
	_stacks[item_id] = count(item_id) + quantity
	changed.emit()
	return true

func remove(item_id: StringName, quantity: int = 1) -> bool:
	if quantity <= 0 or not has(item_id, quantity):
		return false
	var left := count(item_id) - quantity
	if left == 0:
		_stacks.erase(item_id)
	else:
		_stacks[item_id] = left
	changed.emit()
	return true

## Cabe tudo? Simula tirar `removes` e pôr `adds` (id → quantidade) sem mexer no inventário.
func can_fit(adds: Dictionary, removes: Dictionary) -> bool:
	var stacks := _stacks.duplicate()
	for id in removes:
		var left: int = int(stacks.get(id, 0)) - int(removes[id])
		if left < 0:
			return false
		if left == 0:
			stacks.erase(id)
		else:
			stacks[id] = left
	for id in adds:
		stacks[id] = int(stacks.get(id, 0)) + int(adds[id])
	return stacks.size() <= capacity

func count(item_id: StringName) -> int:
	return _stacks.get(item_id, 0)

func has(item_id: StringName, quantity: int = 1) -> bool:
	return count(item_id) >= quantity

## Cópia: id → quantidade (na ordem em que entraram).
func items() -> Dictionary:
	return _stacks.duplicate()

func clear() -> void:
	_stacks.clear()
	changed.emit()
