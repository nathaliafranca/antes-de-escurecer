class_name Interactable
extends Area2D
## Algo com que o jogador pode interagir. Fica na camada de física 2.

signal interacted(by: Node)

var data: InteractableData

func setup(new_data: InteractableData) -> void:
	data = new_data
	name = String(data.id) if data.id != &"" else name
	var visual := ColorRect.new()
	visual.position = data.visual_rect.position
	visual.size = data.visual_rect.size
	visual.color = data.color
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(visual)

func get_prompt() -> String:
	return data.prompt if data else "Interagir"

func interact(by: Node) -> void:
	interacted.emit(by)
	if data and not data.lines.is_empty():
		EventBus.dialog_requested.emit(data.lines)
