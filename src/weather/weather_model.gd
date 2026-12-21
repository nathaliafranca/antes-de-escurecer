class_name WeatherModel
extends RefCounted
## A chuva de verão (lógica pura). `intensity` (0 a 1) sobe e desce em rampa para a chuva não ligar
## de repente; `wetness` é o chão molhado: sobe com a chuva e seca devagar depois que ela para.
## Avança com o tempo do jogo (`tick`), então para junto com o relógio e continua igual ao voltar de
## um interior (o estado vive em GameState.weather).

signal changed(raining: bool, intensity: float)

const RUNOFF_FROM := 0.3          # a enxurrada corre quando a intensidade passa disto

## Segundos de rampa (provisório; vem de balance.tres).
var ramp_seconds := 5.0
## Segundos para o chão secar depois da chuva (provisório).
var dry_seconds := 40.0

var raining := false
var intensity := 0.0
var wetness := 0.0
var remaining := 0.0

func start(duration_seconds: float) -> void:
	raining = true
	remaining = duration_seconds
	changed.emit(raining, intensity)

func stop() -> void:
	if not raining:
		return
	raining = false
	remaining = 0.0
	changed.emit(raining, intensity)

## Apaga tudo de uma vez (novo dia).
func reset() -> void:
	raining = false
	remaining = 0.0
	intensity = 0.0
	wetness = 0.0
	changed.emit(raining, intensity)

func tick(seconds: float) -> void:
	if raining:
		remaining -= seconds
		if remaining <= 0.0:
			stop()
	var target := 1.0 if raining else 0.0
	var before := intensity
	intensity = move_toward(intensity, target, seconds / maxf(ramp_seconds, 0.001))
	if intensity > 0.0:
		wetness = minf(1.0, maxf(wetness, intensity))
	elif wetness > 0.0:
		wetness = maxf(0.0, wetness - seconds / maxf(dry_seconds, 0.001))
	if not is_equal_approx(before, intensity):
		changed.emit(raining, intensity)

func is_active() -> bool:
	return intensity > 0.0

## A água corre na sarjeta (a enxurrada está na rua).
func runoff_active() -> bool:
	return intensity >= RUNOFF_FROM

## O chão está molhado (poças e reflexos).
func ground_wet() -> bool:
	return wetness > 0.0

## Quando começa a chuva do dia (minutos desde 00:00), ou -1 se hoje não chove.
## `roll` e `pick` são números de 0 a 1 (sorteio da chance e do horário), para testar com valores fixos.
static func plan_day(roll: float, pick: float, chance: float, from_minutes: int, until_minutes: int) -> int:
	if roll >= chance:
		return -1
	return from_minutes + int(pick * float(until_minutes - from_minutes))
