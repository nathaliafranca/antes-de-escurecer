class_name ClockModel
extends RefCounted
## Relógio do dia (lógica pura). Avança em minutos de jogo a partir de segundos reais.

var start_minute: float
var end_minute: float
## Minutos de jogo que passam por segundo real.
var rate: float
var minutes: float

static func from_config(cfg: BalanceConfig) -> ClockModel:
	var m := ClockModel.new()
	m.start_minute = cfg.day_start_hour * 60.0
	m.end_minute = cfg.day_end_hour * 60.0
	m.rate = (m.end_minute - m.start_minute) / cfg.real_seconds_per_day
	m.minutes = m.start_minute
	return m

func reset() -> void:
	minutes = start_minute

func advance(real_seconds: float) -> void:
	minutes = minf(minutes + real_seconds * rate, end_minute)

func is_over() -> bool:
	return minutes >= end_minute

func whole_minutes() -> int:
	return int(minutes)

## 0.0 (início do dia) a 1.0 (fim).
func progress() -> float:
	return (minutes - start_minute) / (end_minute - start_minute)

## Saudação do rádio pela hora: bom dia até as 12h, boa tarde até as 18h e boa noite depois.
static func radio_greeting(minutes: int) -> String:
	if minutes < 12 * 60:
		return "Bom dia, pessoal de casa!"
	if minutes < 18 * 60:
		return "Boa tarde, pessoal de casa!"
	return "Boa noite, pessoal de casa!"

static func format_minutes(total_minutes: int) -> String:
	return "%02d:%02d" % [total_minutes / 60, total_minutes % 60]
