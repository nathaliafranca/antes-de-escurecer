class_name ChineloGame
extends RefCounted
## Gol de chinelo (lógica pura): 5 chutes. Cada chute tem duas travas: a MIRA (a marca vai e volta)
## e a FORÇA (a barra enche e esvazia). A bola voa e o resultado aparece. Força demais "estoura o
## dedão": o jogo acaba na hora e o pé fica machucado. Números provisórios (docs/DECISOES.md).

signal finished(ok: bool)
signal shot_resolved(outcome: StringName)
## O pé encostou na bola (a força foi travada): hora do som do chute.
signal kicked

const SHOTS := 5
const AIM_RANGE := 130.0
## Distância (px, a partir do centro) da zona: golaço, gol, trave. Além disso a bola vai pra fora.
const ZONE_PERFECT := 18.0
const ZONE_GOAL := 46.0
const ZONE_POST := 58.0
## Força (0 a 1): abaixo de WEAK a bola morre; até SOFT vale no máximo 1 ponto; acima de STRONG
## a bola passa por cima; acima de TOE o dedão estoura.
const POWER_WEAK := 0.25
const POWER_SOFT := 0.5
const POWER_STRONG := 0.85
const POWER_TOE := 0.93
const FLIGHT_SECONDS := 0.7
const HURT_SECONDS := 1.4
## Pontos para as estrelas (máximo possível: 15).
const STARS_AT: Array[int] = [3, 7, 11]

var phase: StringName = &"idle"    # idle, aim, power, flight, hurt, over
var shot := 0                      # chute atual (0 a 4)
var points := 0
var marker := 0.0
var power := 0.0
var aim_locked := 0.0
var outcome: StringName = &""      # perfeito, gol, trave, fora, fraco, forte, dedao
var outcomes: Array[StringName] = []
var message := ""
var hurt := false
var stars := 0
var flight_t := 0.0                # 0 a 1 durante o voo
var _clock := 0.0
var _timer := 0.0
var _gain := 0

func start() -> void:
	phase = &"aim"
	shot = 0
	points = 0
	hurt = false
	stars = 0
	outcome = &""
	outcomes.clear()
	marker = 0.0
	power = 0.0
	flight_t = 0.0
	_clock = 0.0
	_timer = 0.0
	message = "Mire entre os chinelos! [E] trava a mira."

func running() -> bool:
	return phase != &"idle" and phase != &"over"

## A marca anda mais rápido a cada chute.
func aim_speed() -> float:
	return 2.2 + 0.3 * shot

func power_speed() -> float:
	return 1.3 + 0.15 * shot

func tick(dt: float) -> void:
	match phase:
		&"aim":
			_clock += dt
			marker = AIM_RANGE * sin(_clock * aim_speed())
		&"power":
			_clock += dt
			power = absf(sin(_clock * power_speed()))     # sobe e desce entre 0 e 1
		&"flight":
			_timer += dt
			flight_t = clampf(_timer / FLIGHT_SECONDS, 0.0, 1.0)
			if _timer >= FLIGHT_SECONDS:
				_land()
		&"hurt":
			_timer += dt
			if _timer >= HURT_SECONDS:
				_end()

## O botão: trava a mira, depois a força.
func press() -> void:
	match phase:
		&"aim":
			aim_locked = marker
			phase = &"power"
			_clock = 0.0
			power = 0.0
			message = "Agora a força! [E] chuta."
		&"power":
			_resolve()

## Resultado do chute com a mira e a força travadas (pública para os testes).
static func judge(aim: float, force: float) -> Dictionary:
	if force >= POWER_TOE:
		return {"outcome": &"dedao", "points": 0}
	if force < POWER_WEAK:
		return {"outcome": &"fraco", "points": 0}
	if force > POWER_STRONG:
		return {"outcome": &"forte", "points": 0}
	var a := absf(aim)
	var pts := 0
	var out: StringName = &"fora"
	if a < ZONE_PERFECT:
		pts = 3
		out = &"perfeito"
	elif a < ZONE_GOAL:
		pts = 2
		out = &"gol"
	elif a < ZONE_POST:
		pts = 1
		out = &"trave"
	if pts > 1 and force < POWER_SOFT:
		pts = 1
		out = &"trave"        # bola mole: bate fraca e só raspa
	return {"outcome": out, "points": pts}

static func stars_for(p: int) -> int:
	var s := 0
	for need in STARS_AT:
		if p >= need:
			s += 1
	return s

func _resolve() -> void:
	var r := judge(aim_locked, power)
	outcome = r["outcome"]
	_gain = r["points"]
	phase = &"flight"
	_timer = 0.0
	flight_t = 0.0
	message = ""
	kicked.emit()

func _land() -> void:
	points += _gain
	outcomes.append(outcome)
	message = text_for(outcome)
	shot_resolved.emit(outcome)
	if outcome == &"dedao":
		hurt = true
		phase = &"hurt"
		_timer = 0.0
		return
	shot += 1
	if shot >= SHOTS:
		_end()
	else:
		phase = &"aim"
		_clock = 0.0
		marker = 0.0

func _end() -> void:
	phase = &"over"
	stars = stars_for(points)
	finished.emit(stars >= 1)

static func text_for(o: StringName) -> String:
	match o:
		&"perfeito":
			return "Goooool! Bem no meio dos chinelos! (+3)"
		&"gol":
			return "Gol! (+2)"
		&"trave":
			return "Na trave! (+1)"
		&"fora":
			return "Pra fora! (0)"
		&"fraco":
			return "Bola mole, nem chegou lá! (0)"
		&"forte":
			return "Chutou demais, por cima! (0)"
		&"dedao":
			return "AI, O DEDÃO!"
	return ""
