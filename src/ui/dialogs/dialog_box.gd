class_name DialogBox
extends CanvasLayer
## Caixa de diálogo simples. Abre com EventBus.dialog_requested; avança com "interact".

@onready var label: Label = $Panel/Text

var _lines: PackedStringArray = PackedStringArray()
var _index := 0

func _ready() -> void:
	visible = false
	EventBus.dialog_requested.connect(_open)

func _open(lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	label.text = _lines[0]
	visible = true

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	_index += 1
	if _index >= _lines.size():
		visible = false
		EventBus.dialog_finished.emit()
	else:
		label.text = _lines[_index]
