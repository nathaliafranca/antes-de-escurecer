class_name HopscotchGame
extends RefCounted
## Amarelinha (lógica pura): as casas de 1 a 8 aparecem EMBARALHADAS; ache e pule na ordem, contra o
## relógio. Errar uma casa custa uma das 3 tentativas, volta ao 1 e embaralha de novo. Pontos pelo
## tempo que sobra; estrelas pelo tempo gasto. Números provisórios (docs/DECISOES.md).

signal finished(ok: bool)
signal hop_result(ok: bool)

const CELLS := 8
const COLUMNS := 4
const LIVES := 3
const TIME_LIMIT := 30.0
## Tempo (s) para 3 e 2 estrelas; terminar dentro do limite vale 1.
const STARS_UNDER: Array[float] = [12.0, 18.0]
const POINTS_PER_SECOND := 10

var layout: Array[int] = []        # número (1 a 8) de cada casa da tela
var cursor := 0
var next_number := 1
var lives := LIVES
var elapsed := 0.0
var points := 0
var stars := 0
var won := false
var running := false
var message := ""
var mistakes := 0
var _rng := RandomNumberGenerator.new()

func start(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	running = true
	won = false
	lives = LIVES
	elapsed = 0.0
	points = 0
	stars = 0
	mistakes = 0
	cursor = 0
	_reshuffle()
	message = "Pule na casa 1!"

func _reshuffle() -> void:
	next_number = 1
	layout.clear()
	for i in CELLS:
		layout.append(i + 1)
	for i in range(CELLS - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var t := layout[i]
		layout[i] = layout[j]
		layout[j] = t

func time_left() -> float:
	return maxf(0.0, TIME_LIMIT - elapsed)

func tick(dt: float) -> void:
	if not running:
		return
	elapsed += dt
	if elapsed >= TIME_LIMIT:
		message = "O tempo acabou!"
		_end(false)

## Move o cursor (colunas de 1; linhas de COLUMNS), dando a volta.
func move(step: int) -> void:
	if running:
		cursor = posmod(cursor + step, CELLS)

func is_done(cell: int) -> bool:
	return layout[cell] < next_number

func confirm() -> void:
	if not running:
		return
	if is_done(cursor):
		return
	if layout[cursor] == next_number:
		next_number += 1
		hop_result.emit(true)
		if next_number > CELLS:
			won = true
			points = int(time_left() * POINTS_PER_SECOND)
			stars = stars_for(elapsed)
			message = "Chegou no céu!"
			_end(true)
		else:
			message = "Agora a casa %d!" % next_number
	else:
		mistakes += 1
		lives -= 1
		hop_result.emit(false)
		if lives <= 0:
			message = "Pisou na linha de novo... acabaram as tentativas!"
			_end(false)
		else:
			_reshuffle()
			message = "Pisou na linha! Volta ao 1 (%d tentativas)." % lives

static func stars_for(seconds: float) -> int:
	if seconds >= TIME_LIMIT:
		return 0
	var s := 1
	for limit in STARS_UNDER:
		if seconds <= limit:
			s += 1
	return s

func _end(ok: bool) -> void:
	if not running:
		return
	running = false
	finished.emit(ok)
