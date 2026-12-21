class_name BalanceGame
extends RefCounted
## Equilíbrio no meio-fio (lógica pura): aguente o máximo que der. Um vento muda de lado e fica mais
## forte com o tempo, e o corpo tende a tombar para fora do centro. Esquerda e direita dão um empurrão
## de volta. Passou da borda, cai: são 3 quedas. Pontos = décimos de segundo em pé. Provisório.

signal finished(ok: bool)
signal fell(lives_left: int)

const LIMIT := 40.0                 # px do centro até cair
const LIVES := 3
const MAX_SECONDS := 60.0
const PUSH := 46.0                  # velocidade (px/s) de cada empurrão
const LEAN := 1.6                   # 1/s²: quanto o corpo tomba para fora do centro
const WIND_BASE := 22.0             # px/s² no começo
const WIND_PER_SECOND := 1.0        # quanto o vento cresce por segundo em pé
const WIND_FLIP_MIN := 0.8
const WIND_FLIP_MAX := 1.6
const FALL_SECONDS := 1.2
const DAMPING := 0.6                # atrito por segundo
## Segundos em pé para 1, 2 e 3 estrelas.
const STARS_AT: Array[float] = [15.0, 30.0, 45.0]

var phase: StringName = &"idle"     # idle, play, fall, over
var side := 0.0
var vel := 0.0
var elapsed := 0.0                  # só conta em pé
var lives := LIVES
var wind_dir := 1.0
var points := 0
var stars := 0
var message := ""
var _flip_in := 1.0
var _fall_t := 0.0
var _rng := RandomNumberGenerator.new()

func start(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	phase = &"play"
	side = 0.0
	vel = 0.0
	elapsed = 0.0
	lives = LIVES
	points = 0
	stars = 0
	wind_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	_flip_in = _rng.randf_range(WIND_FLIP_MIN, WIND_FLIP_MAX)
	message = "Empurre para o outro lado do vento!"

func running() -> bool:
	return phase == &"play" or phase == &"fall"

func wind_strength() -> float:
	return WIND_BASE + WIND_PER_SECOND * elapsed

## Vento com sinal (positivo empurra para a direita).
func wind() -> float:
	return wind_dir * wind_strength()

func tick(dt: float) -> void:
	if phase == &"fall":
		_fall_t += dt
		if _fall_t >= FALL_SECONDS:
			if lives <= 0:
				_end()
			else:
				phase = &"play"
				side = 0.0
				vel = 0.0
				message = "De novo! Segure firme."
		return
	if phase != &"play":
		return
	elapsed += dt
	_flip_in -= dt
	if _flip_in <= 0.0:
		wind_dir = -wind_dir if _rng.randf() < 0.75 else wind_dir
		_flip_in = _rng.randf_range(WIND_FLIP_MIN, WIND_FLIP_MAX)
	vel += (wind() + side * LEAN) * dt
	vel *= maxf(0.0, 1.0 - DAMPING * dt)
	side += vel * dt
	if absf(side) > LIMIT:
		_fall()
	elif elapsed >= MAX_SECONDS:
		message = "Chegou ao fim do meio-fio!"
		_end()

## 0 empurra para a esquerda; 1, para a direita.
func push(button: int) -> void:
	if phase == &"play":
		vel += -PUSH if button == 0 else PUSH

func _fall() -> void:
	lives -= 1
	phase = &"fall"
	_fall_t = 0.0
	message = "Caiu do meio-fio!" if lives > 0 else "Caiu de novo... acabaram as tentativas!"
	fell.emit(lives)

static func stars_for(seconds: float) -> int:
	var s := 0
	for need in STARS_AT:
		if seconds >= need:
			s += 1
	return s

func _end() -> void:
	phase = &"over"
	points = int(elapsed * 10.0)
	stars = stars_for(elapsed)
	finished.emit(stars >= 1)
