class_name ChristmasState
extends RefCounted
## A árvore de Natal (lógica pura): o pedido da mãe, a caixa de enfeites e a árvore personalizada da sala
## (estágio da montagem, enfeites com posição, fita, estrela e pisca-pisca). A árvore é salva no progresso;
## a recompensa e a lembrança só valem UMA vez, mesmo redecorando depois. O desfazer vale só na sessão.

signal changed

const NOT_ASKED := &"not_asked"
const ASKED := &"asked"          # a mãe pediu: a caixa está em cima do guarda-roupa
const HAS_BOX := &"has_box"      # a caixa está com a criança
const IN_ROOM := &"in_room"      # a caixa foi deixada na sala: dá para montar
const DONE := &"done"            # árvore concluída (recompensa dada)

const STAGE_MAX := 2
const MAX_ORNAMENTS := 64
const MIN_ORNAMENTS := 3         # para concluir: pelo menos três enfeites (além da estrela e das luzes)
const KINDS := 9
const NAMES: Array[String] = ["Vermelha", "Dourada", "Azul", "Prateada", "Verde", "Laço", "Algodão", "Estrelinha", "Bengala"]
const LIGHT_NAMES: Array[String] = ["Desligado", "Colorido", "Dourado"]
const UNDO_LIMIT := 64

var quest: StringName = NOT_ASKED
var stage := 0                   # 0 suporte, 1 ramos inferiores, 2 árvore completa
var ornaments: Array = []        # cada um: [x, y, tipo] relativo à árvore (64×88)
var topper := false
var garland := false
var light := 0                   # 0 desligado, 1 colorido, 2 dourado
var rewarded := false
var done_day := 0
var undo_stack: Array = []

func reset() -> void:
	quest = NOT_ASKED
	stage = 0
	ornaments = []
	topper = false
	garland = false
	light = 0
	rewarded = false
	done_day = 0
	undo_stack.clear()
	changed.emit()

# --- o pedido e a caixa ---

func ask() -> bool:
	if quest != NOT_ASKED:
		return false
	quest = ASKED
	changed.emit()
	return true

func take_box() -> bool:
	if quest != ASKED:
		return false
	quest = HAS_BOX
	changed.emit()
	return true

func leave_box() -> bool:
	if quest != HAS_BOX:
		return false
	quest = IN_ROOM
	changed.emit()
	return true

func can_decorate() -> bool:
	return quest == IN_ROOM or quest == DONE

# --- a montagem ---

func _remember() -> void:
	undo_stack.append(JSON.stringify([stage, ornaments, topper, garland, light]))
	if undo_stack.size() > UNDO_LIMIT:
		undo_stack.pop_front()

## Começa uma árvore nova (abre a caixa): tudo volta ao suporte, sem enfeites.
func restart() -> void:
	_remember()
	stage = 0
	ornaments = []
	topper = false
	garland = false
	light = 0
	changed.emit()

func advance_stage() -> bool:
	if stage >= STAGE_MAX:
		return false
	_remember()
	stage += 1
	changed.emit()
	return true

## O ponto (relativo à árvore) está dentro dos galhos?
static func valid_spot(x: int, y: int) -> bool:
	return y >= 16 and y <= 71 and absi(x - 32) <= mini(24, int(floor((y - 8) * 0.44)))

func place(x: int, y: int, kind: int) -> bool:
	if stage < STAGE_MAX or kind < 0 or kind >= KINDS or not valid_spot(x, y) or ornaments.size() >= MAX_ORNAMENTS:
		return false
	_remember()
	ornaments.append([x, y, kind])
	changed.emit()
	return true

## O enfeite mais recente perto de (x, y), ou -1.
func find_at(x: int, y: int, radius: float = 5.0) -> int:
	for i in range(ornaments.size() - 1, -1, -1):
		var o: Array = ornaments[i]
		if Vector2(o[0] - x, o[1] - y).length() <= radius:
			return i
	return -1

## Muda o enfeite de lugar (sem registrar um desfazer por pixel: use `remember_move` ao começar a arrastar).
func move(index: int, x: int, y: int) -> bool:
	if index < 0 or index >= ornaments.size() or not valid_spot(x, y):
		return false
	ornaments[index] = [x, y, ornaments[index][2]]
	changed.emit()
	return true

func remember_move() -> void:
	_remember()

func remove_at(index: int) -> bool:
	if index < 0 or index >= ornaments.size():
		return false
	_remember()
	ornaments.remove_at(index)
	changed.emit()
	return true

func toggle_topper() -> void:
	if stage < STAGE_MAX:
		return
	_remember()
	topper = not topper
	changed.emit()

func toggle_garland() -> void:
	if stage < STAGE_MAX:
		return
	_remember()
	garland = not garland
	changed.emit()

func cycle_light() -> void:
	if stage < STAGE_MAX:
		return
	_remember()
	light = (light + 1) % 3
	changed.emit()

func set_light(mode: int) -> void:
	light = clampi(mode, 0, 2)
	changed.emit()

func can_undo() -> bool:
	return not undo_stack.is_empty()

func undo() -> bool:
	if undo_stack.is_empty():
		return false
	var snap: Array = JSON.parse_string(undo_stack.pop_back())
	stage = int(snap[0])
	ornaments = []
	for o in snap[1]:
		ornaments.append([int(o[0]), int(o[1]), int(o[2])])
	topper = bool(snap[2])
	garland = bool(snap[3])
	light = int(snap[4])
	changed.emit()
	return true

## Montou, personalizou, pôs a estrela e acendeu as luzes?
func can_finish() -> bool:
	return stage >= STAGE_MAX and ornaments.size() >= MIN_ORNAMENTS and topper and light > 0

## Conclui a árvore. Devolve true só na PRIMEIRA vez (a recompensa e a lembrança não se repetem).
func finish(day: int) -> bool:
	if not can_finish():
		return false
	quest = DONE
	if rewarded:
		changed.emit()
		return false
	rewarded = true
	done_day = day
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"quest": String(quest), "stage": stage, "ornaments": ornaments.duplicate(true), "topper": topper,
			"garland": garland, "light": light, "rewarded": rewarded, "done_day": done_day}

func from_dict(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return
	quest = StringName(str(d.get("quest", "not_asked")))
	if not quest in [NOT_ASKED, ASKED, HAS_BOX, IN_ROOM, DONE]:
		quest = NOT_ASKED
	stage = clampi(int(d.get("stage", 0)), 0, STAGE_MAX)
	for o in d.get("ornaments", []):
		if o is Array and o.size() == 3 and ornaments.size() < MAX_ORNAMENTS:
			var kind := int(o[2])
			if kind >= 0 and kind < KINDS:
				ornaments.append([int(o[0]), int(o[1]), kind])
	topper = bool(d.get("topper", false))
	garland = bool(d.get("garland", false))
	light = clampi(int(d.get("light", 0)), 0, 2)
	rewarded = bool(d.get("rewarded", false))
	done_day = int(d.get("done_day", 0))
	changed.emit()
