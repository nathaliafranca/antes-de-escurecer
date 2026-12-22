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

## A higiene da manhã, no banheiro e nesta ordem: mãos, rosto, secar na toalha, dentes e cabelo.
const HYGIENE: Array[StringName] = [&"maos", &"rosto", &"toalha", &"dentes", &"cabelo"]
const HYGIENE_NAMES := {&"maos": "lavar as mãos", &"rosto": "lavar o rosto", &"toalha": "secar o rosto na toalha",
		&"dentes": "escovar os dentes", &"cabelo": "pentear o cabelo"}

var stage: StringName = DONE
var meal: StringName = &""
var hygiene_done: Array[StringName] = []

## `with_intro` = o jogo começa pela manhã; sem ela (testes, jogo já passado da manhã) já está concluída.
func reset(with_intro: bool) -> void:
	stage = WOKE if with_intro else DONE
	meal = &""
	hygiene_done.clear()
	changed.emit()

func is_active() -> bool:
	return stage != DONE

## O próximo passo de higiene (&"" se já fez tudo ou a manhã não está nessa fase).
func next_hygiene() -> StringName:
	if stage != WOKE:
		return &""
	for step in HYGIENE:
		if step not in hygiene_done:
			return step
	return &""

## Faz um passo de higiene, só na ordem. O último conclui a higiene (WASHED) e libera o café.
func do_hygiene(step: StringName) -> bool:
	if stage != WOKE or step != next_hygiene():
		return false
	hygiene_done.append(step)
	if hygiene_done.size() == HYGIENE.size():
		stage = WASHED
	changed.emit()
	return true

## Compatibilidade (e testes): faz toda a higiene de uma vez.
func wash_face() -> bool:
	if stage != WOKE:
		return false
	hygiene_done.assign(HYGIENE)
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
	var done: Array = []
	for h in hygiene_done:
		done.append(String(h))
	return {"stage": String(stage), "meal": String(meal), "hygiene": done}

func from_dict(d: Dictionary) -> void:
	var s := StringName(d.get("stage", "done"))
	stage = s if s in [WOKE, WASHED, ATE, DONE] else DONE
	meal = StringName(d.get("meal", ""))
	hygiene_done.clear()
	for h in d.get("hygiene", []):
		if StringName(h) in HYGIENE:
			hygiene_done.append(StringName(h))
	if stage == WASHED or stage == ATE:
		hygiene_done.assign(HYGIENE)           # save antigo: o rosto já estava lavado
	changed.emit()
