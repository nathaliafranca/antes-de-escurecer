class_name MorningState
extends RefCounted
## A primeira manhã das férias (lógica pura): acordar no quarto, lavar o rosto, escolher o café,
## tomar e então pedir para brincar (a mãe pede o lixo). Cada passo acontece UMA vez e vai para o save.
## WOKE → WASHED → ATE → DONE (a criança já foi pedir para brincar e recebeu a tarefa do lixo).

signal changed

const WOKE := &"woke"
const WASHED := &"washed"
const ATE := &"ate"
const DONE := &"done"
const MEALS: Array[StringName] = [&"manteiga", &"mortadela", &"achocolatado"]
const MEAL_NAMES := {&"manteiga": "Pão com manteiga", &"mortadela": "Pão com mortadela", &"achocolatado": "Leite com achocolatado"}

var stage: StringName = DONE
var meal: StringName = &""

## `with_intro` = o jogo começa pela manhã; sem ela (testes, jogo já passado da manhã) já está concluída.
func reset(with_intro: bool) -> void:
	stage = WOKE if with_intro else DONE
	meal = &""
	changed.emit()

func is_active() -> bool:
	return stage != DONE

func wash_face() -> bool:
	if stage != WOKE:
		return false
	stage = WASHED
	changed.emit()
	return true

## Escolhe o café e toma. Só depois de lavar o rosto, uma vez.
func eat(choice: StringName) -> bool:
	if stage != WASHED or choice not in MEALS:
		return false
	meal = choice
	stage = ATE
	changed.emit()
	return true

## Levanta da mesa e pede para brincar: conclui a manhã. true só na primeira vez.
func finish() -> bool:
	if stage != ATE:
		return false
	stage = DONE
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"stage": String(stage), "meal": String(meal)}

func from_dict(d: Dictionary) -> void:
	var s := StringName(d.get("stage", "done"))
	stage = s if s in [WOKE, WASHED, ATE, DONE] else DONE
	meal = StringName(d.get("meal", ""))
	changed.emit()
