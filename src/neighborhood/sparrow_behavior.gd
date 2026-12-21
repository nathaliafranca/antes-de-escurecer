class_name SparrowBehavior
extends RefCounted
## O pardal do fio (lógica pura, arte do PR #86): pousado no poleiro; quando a criança chega perto
## levanta voo para cima e para longe dela; fica fora de vista um tempo e, com a criança longe, volta
## voando e pousa no mesmo lugar. Tempos com um pouco de sorteio para não ficar mecânico.

const PERCH := Vector2(376, 59)              # os pés, no ponto mais baixo do fio entre a casa e a Venda Sol
const NEAR := 56.0                           # distância horizontal que assusta
const FAR := 110.0                           # distância em que ele se sente seguro para voltar
const FLY_SECONDS := 2.4
const FLY_SPEED := Vector2(46.0, -38.0)      # px/s (o x vai para o lado oposto ao da criança)
const AWAY_MIN := 5.0
const AWAY_MAX := 9.0
const RETURN_SECONDS := 1.6

const PERCHED := &"pousado"
const FLYING := &"voando"
const AWAY := &"longe"
const RETURNING := &"voltando"

var state: StringName = PERCHED
var pos := PERCH
var facing := 1.0                            # 1 = para a direita
var t := 0.0
var _away_for := AWAY_MIN
var _from := PERCH
var _rng := RandomNumberGenerator.new()

func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()

func is_flying() -> bool:
	return state == FLYING or state == RETURNING

func is_visible() -> bool:
	return state != AWAY

## `player_x`: onde a criança está; `on_street`: ela está na rua (e não dentro de casa).
func tick(dt: float, player_x: float, on_street: bool) -> void:
	t += dt
	var distance := absf(player_x - PERCH.x) if on_street else 9999.0
	match state:
		PERCHED:
			if distance < NEAR:
				facing = 1.0 if player_x < PERCH.x else -1.0         # foge para longe dela
				_go(FLYING)
		FLYING:
			pos += Vector2(FLY_SPEED.x * facing, FLY_SPEED.y) * dt
			if t >= FLY_SECONDS:
				_away_for = _rng.randf_range(AWAY_MIN, AWAY_MAX)
				_go(AWAY)
		AWAY:
			if t >= _away_for and distance > FAR:
				_from = PERCH + Vector2(FLY_SPEED.x * facing * FLY_SECONDS * 0.6, FLY_SPEED.y * FLY_SECONDS * 0.6)
				pos = _from
				facing = -facing                                       # volta no sentido contrário
				_go(RETURNING)
		RETURNING:
			pos = _from.lerp(PERCH, clampf(t / RETURN_SECONDS, 0.0, 1.0))
			if t >= RETURN_SECONDS:
				pos = PERCH
				_go(PERCHED)

func _go(new_state: StringName) -> void:
	state = new_state
	t = 0.0
