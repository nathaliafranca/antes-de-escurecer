class_name InteractionDetector
extends Area2D
## Fica no jogador. Descobre qual Interactable está mais perto e aciona-o.

var target: Interactable
var _candidates: Array[Interactable] = []

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

func _physics_process(_delta: float) -> void:
	if not _candidates.is_empty():
		_refresh()

## Escolhe o candidato mais próximo de `origin` (null se não houver nenhum).
static func closest(origin: Vector2, candidates: Array[Interactable]) -> Interactable:
	var best: Interactable = null
	var best_dist := INF
	for c in candidates:
		if not is_instance_valid(c):
			continue
		var d := origin.distance_squared_to(c.global_position)
		if d < best_dist:
			best_dist = d
			best = c
	return best

func interact() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	target.interact(owner)
	return true

func _on_area_entered(area: Area2D) -> void:
	if area is Interactable:
		_candidates.append(area)
		_refresh()

func _on_area_exited(area: Area2D) -> void:
	if area is Interactable:
		_candidates.erase(area)
		_refresh()

func _refresh() -> void:
	# objetos removidos (ex.: item pego do chão) saem da lista
	var alive: Array[Interactable] = []
	for c in _candidates:
		if is_instance_valid(c):
			alive.append(c)
	_candidates = alive
	var best := closest(global_position, _candidates)
	if best != target:
		target = best
		EventBus.interaction_target_changed.emit(target)
