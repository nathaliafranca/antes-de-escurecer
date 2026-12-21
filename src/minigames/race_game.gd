class_name RaceGame
extends RefCounted
## Corrida até o poste (lógica pura): melhor de 3 contra o amigo. Aperte esquerda e direita
## alternando (ou [E], que alterna sozinho); repetir o mesmo pé faz tropeçar. Depois de cada vitória
## sua o amigo fica mais rápido. Largou antes da hora? Não vale. Números provisórios (DECISOES).

signal finished(ok: bool)
signal race_ended(player_won: bool)

const STEPS_TO_FINISH := 16
const RACES := 3
const WINS_NEEDED := 2
const COUNT_STEP := 0.8             # segundos por número da contagem (3, 2, 1)
const BETWEEN_SECONDS := 1.4
const STUMBLE_SECONDS := 0.35
const RIVAL_BASE := 8.5             # segundos do amigo na 1ª corrida
const RIVAL_FASTER_PER_WIN := 1.2   # quanto ele melhora a cada vitória sua
const POINTS_PER_WIN := 10

var phase: StringName = &"idle"     # idle, ready, run, between, over
var race_index := 0
var wins := 0
var losses := 0
var steps := 0
var foot := -1
var run_time := 0.0
var rival_time := RIVAL_BASE
var stun := 0.0
var points := 0
var stars := 0
var message := ""
var last_won := false
var _timer := 0.0

func start() -> void:
	race_index = 0
	wins = 0
	losses = 0
	points = 0
	stars = 0
	_begin_race()

func running() -> bool:
	return phase != &"idle" and phase != &"over"

func _begin_race() -> void:
	phase = &"ready"
	steps = 0
	foot = -1
	run_time = 0.0
	stun = 0.0
	_timer = 0.0
	rival_time = RIVAL_BASE - RIVAL_FASTER_PER_WIN * wins
	message = "Corrida %d de %d" % [race_index + 1, RACES]

## 3, 2, 1 (0 = já!).
func countdown() -> int:
	return maxi(0, ceili(3.0 - _timer / COUNT_STEP)) if phase == &"ready" else 0

func player_progress() -> float:
	return clampf(float(steps) / STEPS_TO_FINISH, 0.0, 1.0)

func rival_progress() -> float:
	if phase == &"ready":
		return 0.0
	return clampf(run_time / rival_time, 0.0, 1.0)

func tick(dt: float) -> void:
	match phase:
		&"ready":
			_timer += dt
			if _timer >= COUNT_STEP * 3.0:
				phase = &"run"
				run_time = 0.0
				message = "JÁ!"
		&"run":
			run_time += dt
			stun = maxf(0.0, stun - dt)
			if run_time >= rival_time:
				_finish_race(false)
		&"between":
			_timer += dt
			if _timer >= BETWEEN_SECONDS:
				if wins >= WINS_NEEDED or losses >= WINS_NEEDED:
					_end()
				else:
					race_index += 1
					_begin_race()

## `button`: 0 esquerda, 1 direita, -1 alterna sozinho.
func press(button: int) -> void:
	if phase == &"ready":
		message = "Calma, ainda não!"
		return
	if phase != &"run" or stun > 0.0:
		return
	var b := button if button >= 0 else (1 - foot if foot >= 0 else 0)
	if b == foot:
		stun = STUMBLE_SECONDS
		message = "Tropeçou! Alterne os pés."
		return
	foot = b
	steps += 1
	if steps >= STEPS_TO_FINISH:
		_finish_race(true)

func _finish_race(player_won: bool) -> void:
	last_won = player_won
	phase = &"between"
	_timer = 0.0
	if player_won:
		wins += 1
		points += POINTS_PER_WIN + maxi(0, int((rival_time - run_time) * 10.0))
		message = "Você ganhou a corrida %d!" % (race_index + 1)
	else:
		losses += 1
		message = "O amigo chegou primeiro!"
	race_ended.emit(player_won)

static func stars_for(w: int, l: int) -> int:
	if w >= WINS_NEEDED:
		return 3 if l == 0 else 2
	return 1 if w == 1 else 0

func _end() -> void:
	phase = &"over"
	stars = stars_for(wins, losses)
	message = "Ganhou a disputa!" if wins >= WINS_NEEDED else "O amigo levou dessa vez."
	finished.emit(wins >= WINS_NEEDED)
