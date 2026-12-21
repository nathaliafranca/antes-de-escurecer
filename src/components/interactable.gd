class_name Interactable
extends Area2D
## Algo com que o jogador pode interagir. Fica na camada de física 2.

signal interacted(by: Node)
## Emitido quando o item deste objeto vai para o inventário (e o objeto some do mapa).
signal picked_up

var data: InteractableData

func setup(new_data: InteractableData) -> void:
	data = new_data
	name = String(data.id).replace(":", "_") if data.id != &"" else name
	var shape_node := get_node("CollisionShape2D") as CollisionShape2D
	var rect := RectangleShape2D.new()
	rect.size = data.area_size
	shape_node.shape = rect
	if data.visual_rect.size == Vector2.ZERO:
		return   # objetos com arte própria (interiores) não ganham o retângulo provisório
	var visual := ColorRect.new()
	visual.position = data.visual_rect.position
	visual.size = data.visual_rect.size
	visual.color = data.color
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(visual)

func get_prompt() -> String:
	if data == null:
		return "Interagir"
	return InteractionRules.prompt_for(data.id, data.prompt, GameState.chore, GameState.inventory, GameState.chinelo, GameState.house)

func interact(by: Node) -> void:
	interacted.emit(by)
	if data == null:
		return
	EventBus.interaction_performed.emit(data.id)
	if data.give_item != &"":
		if GameState.inventory.add(data.give_item):
			_say(data.lines)
			picked_up.emit()
			queue_free()
		else:
			_say(PackedStringArray(["Seu bolso está cheio."]))
		return
	_say(data.lines)

func _say(lines: PackedStringArray) -> void:
	if not lines.is_empty():
		EventBus.dialog_requested.emit(lines)
