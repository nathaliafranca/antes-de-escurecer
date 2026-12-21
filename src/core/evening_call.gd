class_name EveningCall
extends RefCounted
## O chamado da mãe no fim da tarde (lógica pura). Primeiro chamado às 18h ("Vem pra casa!"),
## outros em intervalos até as 18h30, quando a mãe sai ao portão se a criança ainda está na rua.
## Horários e intervalo vêm de balance.tres (provisórios). Mensagens sem repetir a anterior.

const FIRST_MESSAGE := "Vem pra casa!"
const MESSAGES: Array[String] = ["Tá ficando tarde, meu bem!", "O jantar tá quase pronto!",
		"Já vai escurecer, hein!", "Olha a hora, criatura!"]

var first_minute := 1080
var gate_minute := 1110
var interval := 10
var next_index := 0
var gate_done := false
var _pool: LinePool

func _init(rng: RandomNumberGenerator = null) -> void:
	_pool = LinePool.new(MESSAGES, rng)

func reset() -> void:
	next_index = 0
	gate_done = false

## Minutos de cada chamado (do primeiro até antes do portão).
func call_minutes() -> Array[int]:
	var out: Array[int] = []
	var m := first_minute
	while m < gate_minute:
		out.append(m)
		m += maxi(interval, 1)
	return out

## Quantos chamados já deveriam ter acontecido neste minuto e ainda não foram dados.
## Devolve os textos (o primeiro é sempre "Vem pra casa!").
func due_messages(minutes: int) -> Array[String]:
	var times := call_minutes()
	var out: Array[String] = []
	while next_index < times.size() and minutes >= times[next_index]:
		out.append(FIRST_MESSAGE if next_index == 0 else _pool.next())
		next_index += 1
	return out

## A mãe deve ir ao portão agora? (uma vez por dia, só com a criança fora de casa)
func should_go_to_gate(minutes: int, child_outside: bool) -> bool:
	return not gate_done and child_outside and minutes >= gate_minute
