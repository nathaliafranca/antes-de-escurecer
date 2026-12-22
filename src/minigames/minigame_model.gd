class_name MinigameModel
extends RefCounted
## As dez brincadeiras do primeiro dia (regras do protótipo art_source/recreio, lógica pura e testável).
## Cada uma tem seu cenário (a tela escolhe a arte). Entradas abstratas: `act(0|1)` (esquerda/direita
## ou o botão principal), `select(±1)` e `confirm()` (jogos de casas e bolhas). Quem decide o tempo é
## `tick(dt)`. Ao acabar, `finished(ok)`.

signal finished(ok: bool)

## Brincadeiras que ficam fora desta versão (a demo): ainda sem a arte e o acabamento finais. O código continua
## no jogo; para liberar uma, é só tirar o número daqui. Índices de NAMES: 4 pedrinha, 5 avião, 6 poças, 7 plástico-bolha, 8 sofá.
const HIDDEN: Array[int] = [4, 5, 6, 7, 8]

## Os índices das brincadeiras que aparecem na lista, na ordem.
static func playable() -> Array[int]:
	var out: Array[int] = []
	for i in NAMES.size():
		if not i in HIDDEN:
			out.append(i)
	return out

const NAMES: Array[String] = ["Gol de chinelo", "Amarelinha", "Corrida até o poste", "Equilíbrio no meio-fio",
		"Chutar pedrinha", "Avião de papel", "Pular poças", "Plástico-bolha", "Bater perna no sofá", "Bolhas de sabão"]
const HINTS: Array[String] = ["Mire, trave a força e chute! Força demais estoura o dedão.", "Ache de 1 a 8, na ordem. Errar custa uma tentativa.",
		"Alterne os pés! Melhor de três contra o amigo.", "Empurre contra o vento e não caia do meio-fio.",
		"Acerte o quadrado três vezes.", "Dobre duas vezes. Lance com força na faixa verde.",
		"Pule no centro de três poças.", "Estoure as 12 bolhas.", "Alterne os pés seis vezes.",
		"Estoure as bolhas em combo. As douradas valem mais!"]
const MEMORY_IDS: Array[StringName] = [&"brincadeira_gol", &"brincadeira_amarelinha", &"brincadeira_corrida",
		&"brincadeira_equilibrio", &"brincadeira_pedrinha", &"brincadeira_aviao", &"brincadeira_pocas",
		&"brincadeira_bolha", &"brincadeira_sofa", &"brincadeira_sabao"]
## Quais brincadeiras sujam o pé (a mãe vai notar).
const DIRTY: Array[int] = [0, 1, 2, 4, 6]
## Tolerância (px) do "acerto" das brincadeiras de mira; o gol é mais folgado.
const AIM_OK := {0: 46.0}
const AIM_DEFAULT := 30.0
const AIM_GAMES: Array[int] = [0, 4, 5, 6]
const CELL_GAMES: Array[int] = [1, 7]
const RACE_SECONDS := 10.0
const RACE_GOAL := 16
const BALANCE_SECONDS := 5.0
const BUBBLES := 5

var game := -1
var running := false
var elapsed := 0.0
var score := 0
var marker := 0.0           # posição da mira (-130 a 130)
var message := ""
var cursor := 0
var cells: Array[int] = []  # casas feitas / bolhas estouradas
var next_cell := 0
var side := 0.0
var foot := -1              # último pé usado (alterna)
var blown := 0
var popped := 0

func start(index: int) -> void:
	game = index
	running = true
	elapsed = 0.0
	score = 0
	marker = 0.0
	cursor = 0
	cells.clear()
	next_cell = 0
	side = 0.0
	foot = -1
	blown = 0
	popped = 0
	message = HINTS[index]

func is_aim() -> bool:
	return game in AIM_GAMES

func cell_count() -> int:
	return 8 if game == 1 else (12 if game == 7 else (BUBBLES if game == 9 else 0))

func tick(dt: float) -> void:
	if not running:
		return
	elapsed += dt
	marker = 130.0 * sin(elapsed * 2.7)
	if game == 3:
		side += dt * (54.0 if fmod(elapsed, 2.0) < 1.0 else -52.0)
		if absf(side) > 39.0:
			_end(false)
		elif elapsed >= BALANCE_SECONDS:
			_end(true)
	elif game == 2 and elapsed >= RACE_SECONDS:
		_end(false)

## Botão principal / esquerda (0) ou direita (1).
func act(button: int) -> void:
	if not running:
		return
	match game:
		0, 4, 6:
			_shoot()
		5:
			if score < 2:
				score += 1                       # as dobras do avião
				message = "Dobra %d de 2." % score
			else:
				_shoot()
		2:
			if button != foot:
				foot = button
				score += 1
				if score >= RACE_GOAL:
					_end(true)
		8:
			if button != foot:
				foot = button
				score += 1
				if score >= 6:
					_end(true)
		3:
			side += -22.0 if button == 0 else 22.0
		9:
			if blown < BUBBLES:
				blown += 1
				message = "Soprou %d de %d bolhas." % [blown, BUBBLES]

func select(step: int) -> void:
	var n := cell_count()
	if running and n > 0:
		cursor = posmod(cursor + step, n)

func confirm() -> void:
	if not running:
		return
	if game == 1:
		if cursor == next_cell:
			cells.append(cursor)
			next_cell += 1
			if next_cell >= 8:
				_end(true)
		else:
			next_cell = 0
			cells.clear()
			message = "Fora de ordem! Recomeça do 1."
	elif game == 7:
		if cursor not in cells:
			cells.append(cursor)
			popped += 1
			if popped >= 12:
				_end(true)
	elif game == 9 and cursor < blown and cursor not in cells:
		cells.append(cursor)
		popped += 1
		if popped >= BUBBLES:
			_end(true)

func _shoot() -> void:
	var ok_range: float = AIM_OK.get(game, AIM_DEFAULT)
	if absf(marker) < ok_range:
		score += 1
		var need := 1 if game in [0, 5] else 3
		if score >= need:
			_end(true)
		else:
			message = "%d de %d!" % [score, need]
	else:
		message = "Quase! Mire na parte verde."

func _end(ok: bool) -> void:
	if not running:
		return
	running = false
	message = ("Goooool! Bem no meio dos chinelos!" if game == 0 else "Consegui!") if ok else "Quase! Bora de novo?"
	finished.emit(ok)
