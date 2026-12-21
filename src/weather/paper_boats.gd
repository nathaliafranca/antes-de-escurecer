class_name PaperBoats
extends RefCounted
## Barquinhos de papel na enxurrada (lógica pura). Cada barco fica numa faixa da sarjeta (lane),
## é levado para a direita pela correnteza e sai da lista ao passar do fim da rua ou quando a
## enxurrada para. Só se coloca barquinho com água correndo, e há um limite de barcos ao mesmo tempo.

const LANES := 2            # 0 = sarjeta de cima, 1 = sarjeta de baixo
const VARIANTS := 3         # fx_barquinho_1, _2, _3

## Cada barco: {x: float, lane: int, variant: int}.
var boats: Array[Dictionary] = []
var max_boats := 3
var speed := 22.0
var right_edge := 752.0
var left_edge := 16.0
var _placed := 0

func count() -> int:
	return boats.size()

func can_place(runoff_active: bool) -> bool:
	return runoff_active and boats.size() < max_boats

## Põe um barco em `x` na `lane`. Devolve false (sem mudar nada) se a sarjeta está seca ou se
## já há barcos demais.
func place(x: float, lane: int, runoff_active: bool) -> bool:
	if not can_place(runoff_active) or lane < 0 or lane >= LANES:
		return false
	boats.append({"x": clampf(x, left_edge, right_edge - 1.0), "lane": lane, "variant": _placed % VARIANTS})
	_placed += 1
	return true

## Anda com a correnteza. Sem enxurrada, os barcos somem. Devolve quantos saíram da lista.
func update(seconds: float, runoff_active: bool) -> int:
	var removed := 0
	var keep: Array[Dictionary] = []
	for boat in boats:
		if runoff_active:
			boat["x"] += speed * seconds
		if runoff_active and boat["x"] < right_edge:
			keep.append(boat)
		else:
			removed += 1
	boats = keep
	return removed

func clear() -> void:
	boats.clear()
