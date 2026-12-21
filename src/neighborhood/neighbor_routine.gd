class_name NeighborRoutine
extends RefCounted
## A rotina da vizinha com a chuva (lógica pura, arte do PR #84): varre → (chuva) caminha até o varal
## sem a vassoura → recolhe as quatro peças, uma de cada vez → caminha até o portão e entra → (tempo
## bom) sai pelo portão e volta a varrer. Nunca teleporta: todo trecho é andado em `SPEED`. Quem
## desenha lê `state`, `pos`, `facing`, `piece` e `piece_frame`; o varal avança pelo sinal `piece_taken`.

signal piece_taken(piece: int)        # a peça `piece` (0 a 3) saiu do varal: o varal passa ao estado piece + 1
signal went_inside
signal came_out

const SWEEP_FEET := Vector2(650, 148)
const GATE_FEET := Vector2(632, 146)
const SPEED := 42.0                    # px por segundo (o protótipo: 2 s até a roupa e pouco mais de 3 s até entrar)
const PIECES := 4
const FRAMES_PER_PIECE := 8
const FPS := 8.0
const TAKE_FRAME := 3                  # no quarto quadro de cada grupo a peça sai do varal
const DRY_WAIT := 9.0                  # segundos de tempo bom, dentro de casa, antes de sair

const SWEEPING := &"varrendo"
const TO_LINE := &"indo_varal"
const GATHERING := &"recolhendo"
const TO_HOME := &"indo_casa"
const INSIDE := &"dentro"
const COMING_OUT := &"saindo"

var state: StringName = SWEEPING
var pos := SWEEP_FEET
var facing := SpriteDirection.DOWN
var piece := 0                         # peça em andamento (0 a 3)
var t := 0.0                           # tempo dentro do estado
var _taken_emitted := false
var _target := SWEEP_FEET

## Onde os pés ficam na peça `i` (a faixa de 24×40 tem o canto em (546 − 17i, 106)).
static func piece_feet(i: int) -> Vector2:
	return Vector2(558.0 - 17.0 * i, 146.0)

func is_walking() -> bool:
	return state in [TO_LINE, TO_HOME, COMING_OUT]

## Quadro da faixa de recolher (0 a 31) enquanto recolhe.
func strip_frame() -> int:
	return FRAMES_PER_PIECE * piece + mini(FRAMES_PER_PIECE - 1, int(t * FPS))

## `raining`: está chovendo; `dry`: parou e o chão já secou; `busy`: a criança está conversando com ela.
func tick(dt: float, raining: bool, dry: bool, busy: bool = false) -> void:
	t += dt
	match state:
		SWEEPING:
			if raining and not busy:
				_walk_to(piece_feet(0), TO_LINE)
		TO_LINE:
			if _step(dt):
				_start_gathering()
		GATHERING:
			if not _taken_emitted and int(t * FPS) >= TAKE_FRAME:
				_taken_emitted = true
				piece_taken.emit(piece)
			if t >= float(FRAMES_PER_PIECE) / FPS:
				if piece < PIECES - 1:
					piece += 1
					_walk_to(piece_feet(piece), TO_LINE)
				else:
					_walk_to(GATE_FEET, TO_HOME)
		TO_HOME:
			if _step(dt):
				state = INSIDE
				t = 0.0
				went_inside.emit()
		INSIDE:
			if not dry:
				t = 0.0
			elif t >= DRY_WAIT:
				pos = GATE_FEET
				_walk_to(SWEEP_FEET, COMING_OUT)
				came_out.emit()
		COMING_OUT:
			if _step(dt):
				state = SWEEPING
				t = 0.0
				facing = SpriteDirection.DOWN
				piece = 0

func _walk_to(target: Vector2, new_state: StringName) -> void:
	_target = target
	state = new_state
	t = 0.0
	facing = SpriteDirection.LEFT if target.x < pos.x else SpriteDirection.RIGHT

func _start_gathering() -> void:
	state = GATHERING
	t = 0.0
	_taken_emitted = false
	pos = piece_feet(piece)
	facing = SpriteDirection.UP

## Anda um passo rumo ao alvo; true ao chegar.
func _step(dt: float) -> bool:
	pos = pos.move_toward(_target, SPEED * dt)
	if pos.is_equal_approx(_target):
		pos = _target
		return true
	return false
