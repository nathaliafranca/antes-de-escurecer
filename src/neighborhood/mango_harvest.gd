class_name MangoHarvest
extends RefCounted
## Colher manga (lógica pura): uma manga por árvore por dia. Quem colhe leva a fruta; no dia seguinte
## a árvore tem outra. Vai para o save (dia da última colheita de cada árvore).

## As mangueiras do bairro (as árvores grandes do cenário): id → onde a criança fica para colher (pés).
const TREES := {
	&"mangueira_0": Vector2(664, 304), &"mangueira_1": Vector2(248, 320), &"mangueira_2": Vector2(536, 352),
	&"mangueira_3": Vector2(168, 368), &"mangueira_4": Vector2(456, 368),
}

## Cada mangueira tem uma situação por dia (determinística, para dar para planejar): algumas já estão
## com a manga MADURA de manhã, outras ainda VERDES (e amadurecem ao longo do dia, num horário de cada uma)
## e, conforme os dias passam, algumas ficam SEM fruta por uns dias antes de voltar a dar.
const STATE_RIPE := &"madura"
const STATE_GREEN := &"verde"
const STATE_EMPTY := &"vazia"
## Minuto em que a manga VERDE de cada árvore amadurece (11h, 12h30, 14h, 15h30 e 17h).
const RIPEN_AT := {&"mangueira_0": 660, &"mangueira_1": 750, &"mangueira_2": 840, &"mangueira_3": 930, &"mangueira_4": 1020}
const EMPTY_DAYS := 3
const CYCLE := 8

var last_harvest: Dictionary = {}     # id da árvore → dia da última colheita

func _index(tree_id: StringName) -> int:
	return TREES.keys().find(tree_id)

## Está sem fruta neste dia? (a árvore descansa EMPTY_DAYS de cada ciclo de 8 dias)
func is_empty_day(tree_id: StringName, day: int) -> bool:
	if not TREES.has(tree_id):
		return true
	return (day + _index(tree_id) * 2) % CYCLE >= CYCLE - EMPTY_DAYS

## Madura (verdadeiro) quando já amadureceu neste dia; "verde" antes do horário; "vazia" sem fruta.
func state(tree_id: StringName, day: int, minutes: int) -> StringName:
	if is_empty_day(tree_id, day):
		return STATE_EMPTY
	var starts_ripe := (day + _index(tree_id)) % 2 == 0          # algumas já amanhecem maduras
	if starts_ripe or minutes >= int(RIPEN_AT[tree_id]):
		return STATE_RIPE
	return STATE_GREEN

func is_ripe(tree_id: StringName, day: int, minutes: int) -> bool:
	return state(tree_id, day, minutes) == STATE_RIPE

func can_harvest(tree_id: StringName, day: int, minutes: int = 24 * 60) -> bool:
	return is_ripe(tree_id, day, minutes) and int(last_harvest.get(tree_id, 0)) != day

## Colhe a manga da árvore no dia `day`. false (sem mudar nada) se já colheu hoje.
func harvest(tree_id: StringName, day: int, minutes: int = 24 * 60) -> bool:
	if not can_harvest(tree_id, day, minutes):
		return false
	last_harvest[tree_id] = day
	return true

func available_today(day: int, minutes: int = 24 * 60) -> int:
	var n := 0
	for id in TREES:
		if can_harvest(id, day, minutes):
			n += 1
	return n

func reset() -> void:
	last_harvest.clear()

func to_dict() -> Dictionary:
	var out := {}
	for id in last_harvest:
		out[String(id)] = last_harvest[id]
	return out

func from_dict(d: Dictionary) -> void:
	last_harvest.clear()
	for id in d:
		last_harvest[StringName(id)] = int(d[id])
