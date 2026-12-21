class_name MangoHarvest
extends RefCounted
## Colher manga (lógica pura): uma manga por árvore por dia. Quem colhe leva a fruta; no dia seguinte
## a árvore tem outra. Vai para o save (dia da última colheita de cada árvore).

## As mangueiras do bairro (as árvores grandes do cenário): id → onde a criança fica para colher (pés).
const TREES := {
	&"mangueira_0": Vector2(664, 304), &"mangueira_1": Vector2(248, 320), &"mangueira_2": Vector2(536, 352),
	&"mangueira_3": Vector2(168, 368), &"mangueira_4": Vector2(456, 368),
}

var last_harvest: Dictionary = {}     # id da árvore → dia da última colheita

func can_harvest(tree_id: StringName, day: int) -> bool:
	return TREES.has(tree_id) and int(last_harvest.get(tree_id, 0)) != day

## Colhe a manga da árvore no dia `day`. false (sem mudar nada) se já colheu hoje.
func harvest(tree_id: StringName, day: int) -> bool:
	if not can_harvest(tree_id, day):
		return false
	last_harvest[tree_id] = day
	return true

func available_today(day: int) -> int:
	var n := 0
	for id in TREES:
		if can_harvest(id, day):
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
