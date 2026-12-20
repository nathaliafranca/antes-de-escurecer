class_name SummonsSchedule
extends RefCounted
## Sorteia os horários (minutos desde 00:00) dos chamados da mãe no dia. Lógica pura.

## `count` horários entre `from_minute` e `to_minute`, ordenados e com pelo menos `min_gap`
## entre si (sempre que couber no intervalo; senão, espaça por igual o melhor possível).
static func generate(rng: RandomNumberGenerator, count: int, from_minute: int,
		to_minute: int, min_gap: int) -> Array[int]:
	var result: Array[int] = []
	if count <= 0 or to_minute <= from_minute:
		return result
	var span := to_minute - from_minute
	var slack := span - (count - 1) * min_gap
	if slack < 0:
		# Não cabe com esse intervalo mínimo: espaça por igual.
		var step := span / float(count + 1)
		for i in count:
			result.append(from_minute + roundi(step * (i + 1)))
		return result
	# Sorteia dentro da folga e "empurra" cada horário pelo intervalo mínimo: nunca viola o gap.
	var offsets: Array[int] = []
	for i in count:
		offsets.append(rng.randi_range(0, slack))
	offsets.sort()
	for i in count:
		result.append(from_minute + offsets[i] + i * min_gap)
	return result
