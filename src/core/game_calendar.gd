class_name GameCalendar
extends RefCounted
## O calendário das férias (lógica pura). O dia 1 do jogo é 12 de dezembro de 2005 (segunda-feira);
## o Natal (25/12) cai no dia 14. A partir de 23/12 as ruas e a casa ficam com clima de Natal.

const START_DAY_OF_MONTH := 12
const START_WEEKDAY := 1                 # segunda-feira (0 = domingo)
const WEEKDAYS: Array[String] = ["domingo", "segunda-feira", "terça-feira", "quarta-feira", "quinta-feira", "sexta-feira", "sábado"]
const CHRISTMAS := 25
const CHRISTMAS_DECOR_FROM := 23

## Dia do mês (dezembro) do dia de jogo `day`. Depois de 31 volta a contar em janeiro: `month` diz qual.
static func day_of_month(day: int) -> int:
	var d := START_DAY_OF_MONTH + day - 1
	return d if d <= 31 else d - 31

static func month_name(day: int) -> String:
	return "dezembro" if START_DAY_OF_MONTH + day - 1 <= 31 else "janeiro"

static func weekday(day: int) -> String:
	return WEEKDAYS[(START_WEEKDAY + day - 1) % 7]

static func is_christmas(day: int) -> bool:
	return month_name(day) == "dezembro" and day_of_month(day) == CHRISTMAS

static func days_to_christmas(day: int) -> int:
	return CHRISTMAS - day_of_month(day) if month_name(day) == "dezembro" else -1

## A decoração de Natal (árvore, pisca-pisca) vale de 23 a 31 de dezembro.
static func christmas_decor(day: int) -> bool:
	return month_name(day) == "dezembro" and day_of_month(day) >= CHRISTMAS_DECOR_FROM

## Texto do calendário: "Hoje é segunda-feira, 12 de dezembro de 2005." e o Natal.
static func lines(day: int) -> Array[String]:
	var out: Array[String] = []
	var year := 2005 if month_name(day) == "dezembro" else 2006
	out.append("Hoje é %s, %d de %s de %d." % [weekday(day), day_of_month(day), month_name(day), year])
	if is_christmas(day):
		out.append("Hoje é NATAL! Feliz Natal!")
	elif days_to_christmas(day) > 0:
		var n := days_to_christmas(day)
		out.append("Falta%s %d dia%s pro Natal." % ["m" if n > 1 else "", n, "s" if n > 1 else ""])
	return out
