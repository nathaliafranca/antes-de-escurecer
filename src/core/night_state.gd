class_name NightState
extends RefCounted
## A rotina da noite (lógica pura): ao voltar para casa depois das 18h a criança janta, toma banho,
## escova os dentes, reza e dorme. Cada passo só vale na ordem e uma vez; o que já foi feito vai
## para o save. Depois que começa, não dá mais para voltar à rua nesse dia.

signal changed

const STEPS: Array[StringName] = [&"jantar", &"banho", &"dentes", &"reza"]
const STEP_NAMES := {&"jantar": "jantar", &"banho": "tomar banho", &"dentes": "escovar os dentes", &"reza": "rezar antes de dormir"}

var active := false
var done: Array[StringName] = []

func start() -> void:
	if not active:
		active = true
		done.clear()
		changed.emit()

func reset() -> void:
	active = false
	done.clear()
	changed.emit()

func next_step() -> StringName:
	if not active:
		return &""
	for s in STEPS:
		if s not in done:
			return s
	return &""

## Faz o passo, só se for o da vez.
func do_step(step: StringName) -> bool:
	if step != next_step():
		return false
	done.append(step)
	changed.emit()
	return true

## Tudo feito: pode deitar e dormir.
func ready_to_sleep() -> bool:
	return active and done.size() == STEPS.size()

func to_dict() -> Dictionary:
	var arr: Array = []
	for s in done:
		arr.append(String(s))
	return {"active": active, "done": arr}

func from_dict(d: Dictionary) -> void:
	active = bool(d.get("active", false))
	done.clear()
	for s in d.get("done", []):
		if StringName(s) in STEPS:
			done.append(StringName(s))
	changed.emit()
