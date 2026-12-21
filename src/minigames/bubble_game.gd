class_name BubbleGame
extends RefCounted
## Bolhas de sabão (lógica pura): 30 s. Bolhas sobem balançando; mova a mira e estoure com [E].
## Estourar em sequência faz COMBO (multiplicador até x4); errar o estouro ou deixar a bolha fugir
## zera o combo. Bolha dourada é mais rápida e vale 5. Pontos e números provisórios (DECISOES).

signal finished(ok: bool)
signal popped(at: Vector2, golden: bool)
signal missed(at: Vector2)

const AREA := Rect2(60, 98, 360, 140)      # onde a mira anda e as bolhas voam
const SECONDS := 30.0
const CURSOR_SPEED := 170.0
const HIT_RADIUS := 17.0                   # alcance do estouro (raio da mira + da bolha)
const SPAWN_FIRST := 1.0
const SPAWN_START := 0.85                  # intervalo (s) no começo
const SPAWN_END := 0.5                     # e no fim
const MAX_BUBBLES := 9
const RISE_MIN := 24.0
const RISE_MAX := 40.0
const GOLDEN_CHANCE := 0.15
const GOLDEN_RISE := 1.5                   # a dourada sobe mais rápido
const GOLDEN_POINTS := 5
const COMBO_STEP := 3                      # a cada 3 seguidas sobe o multiplicador
const MAX_MULT := 4
## Pontos para 1, 2 e 3 estrelas.
const STARS_AT: Array[int] = [40, 90, 150]

var running := false
var elapsed := 0.0
var cursor := Vector2(240, 170)
var bubbles: Array[Dictionary] = []        # {pos, base_x, rise, phase, golden}
var points := 0
var combo := 0
var best_combo := 0
var pops := 0
var escaped := 0
var stars := 0
var message := ""
var _spawn_in := SPAWN_FIRST
var _rng := RandomNumberGenerator.new()

func start(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	running = true
	elapsed = 0.0
	cursor = Vector2(240, 170)
	bubbles.clear()
	points = 0
	combo = 0
	best_combo = 0
	pops = 0
	escaped = 0
	stars = 0
	_spawn_in = SPAWN_FIRST
	message = "Estoure as bolhas! [E]"

func multiplier() -> int:
	return mini(MAX_MULT, 1 + combo / COMBO_STEP)

func time_left() -> float:
	return maxf(0.0, SECONDS - elapsed)

func spawn(golden: bool = false) -> void:
	if bubbles.size() >= MAX_BUBBLES:
		return
	var x := _rng.randf_range(AREA.position.x + 20.0, AREA.end.x - 20.0)
	bubbles.append({"pos": Vector2(x, AREA.end.y + 12.0), "base_x": x, "phase": _rng.randf_range(0.0, TAU),
			"rise": _rng.randf_range(RISE_MIN, RISE_MAX) * (GOLDEN_RISE if golden else 1.0), "golden": golden})

func tick(dt: float) -> void:
	if not running:
		return
	elapsed += dt
	_spawn_in -= dt
	if _spawn_in <= 0.0:
		spawn(_rng.randf() < GOLDEN_CHANCE)
		_spawn_in = lerpf(SPAWN_START, SPAWN_END, clampf(elapsed / SECONDS, 0.0, 1.0))
	var i := bubbles.size() - 1
	while i >= 0:
		var b: Dictionary = bubbles[i]
		var pos: Vector2 = b["pos"]
		pos.y -= float(b["rise"]) * dt
		pos.x = float(b["base_x"]) + 12.0 * sin(elapsed * 2.0 + float(b["phase"]))
		b["pos"] = pos
		if pos.y < AREA.position.y - 6.0:
			bubbles.remove_at(i)
			escaped += 1
			combo = 0
			missed.emit(pos)
		i -= 1
	if elapsed >= SECONDS:
		_end()

## Anda com a mira na direção `dir` (de -1 a 1 em cada eixo) por `dt` segundos.
func move(dir: Vector2, dt: float) -> void:
	if not running:
		return
	cursor += dir * CURSOR_SPEED * dt
	cursor.x = clampf(cursor.x, AREA.position.x, AREA.end.x)
	cursor.y = clampf(cursor.y, AREA.position.y, AREA.end.y)

## [E]: estoura a bolha mais perto da mira (se estiver ao alcance).
func pop() -> void:
	if not running:
		return
	var best := -1
	var best_d := HIT_RADIUS
	for i in bubbles.size():
		var d := cursor.distance_to(bubbles[i]["pos"])
		if d <= best_d:
			best_d = d
			best = i
	if best < 0:
		combo = 0
		message = "Errou! O combo zerou."
		missed.emit(cursor)
		return
	var b: Dictionary = bubbles[best]
	bubbles.remove_at(best)
	var golden: bool = b["golden"]
	combo += 1
	best_combo = maxi(best_combo, combo)
	pops += 1
	points += (GOLDEN_POINTS if golden else 1) * multiplier()
	message = "Combo x%d!" % multiplier() if multiplier() > 1 else "Plim!"
	popped.emit(b["pos"], golden)

static func stars_for(p: int) -> int:
	var s := 0
	for need in STARS_AT:
		if p >= need:
			s += 1
	return s

func _end() -> void:
	if not running:
		return
	running = false
	stars = stars_for(points)
	message = "Acabou o sabão!"
	finished.emit(stars >= 1)
