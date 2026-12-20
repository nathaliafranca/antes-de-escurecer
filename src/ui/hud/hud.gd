class_name Hud
extends CanvasLayer
## HUD. Por enquanto só mostra o prompt "E: <ação>" do objeto interagível mais próximo.

@onready var prompt: Label = $Prompt

var _target: Interactable
var _dialog_open := false

func _ready() -> void:
	EventBus.interaction_target_changed.connect(_on_target_changed)
	EventBus.dialog_requested.connect(func(_l): _set_dialog_open(true))
	EventBus.dialog_finished.connect(func(): _set_dialog_open(false))
	_update()

func _on_target_changed(target: Interactable) -> void:
	_target = target
	_update()

func _set_dialog_open(value: bool) -> void:
	_dialog_open = value
	_update()

func _update() -> void:
	var show_prompt := _target != null and is_instance_valid(_target) and not _dialog_open
	prompt.visible = show_prompt
	if show_prompt:
		prompt.text = "E: %s" % _target.get_prompt()
