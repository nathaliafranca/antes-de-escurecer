class_name SpeechBubble
extends Node2D
## Balão de fala no mundo, preso a um ponto (a casa, um personagem). Texto curto, some sozinho.
## Fica acima das entidades (z alto), sem colisão, e pode mostrar uma setinha apontando para fora
## da tela quando a origem está longe (ver `Street` e o chamado da mãe).

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const PADDING := Vector2(6, 3)
const TAIL := 4

var text := ""
var seconds_left := 0.0
var _label: Label
var _panel: Panel

func _ready() -> void:
	z_index = 50
	visible = false
	_panel = Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("FFF9EA")
	style.set_border_width_all(1)
	style.border_color = Color("38212B")
	style.set_corner_radius_all(3)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	_label = Label.new()
	_label.add_theme_font_override("font", FONT)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color("38212B"))
	_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label.position = PADDING
	_panel.add_child(_label)

## Mostra `new_text` por `duration` segundos; a ponta do balão fica em (0,0) do nó.
func say(new_text: String, duration: float = 3.0) -> void:
	text = new_text
	seconds_left = duration
	_label.text = new_text
	var size := FONT.get_string_size(new_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12) + PADDING * 2 + Vector2(0, 2)
	_panel.size = size
	_panel.position = Vector2(-size.x / 2.0, -size.y - TAIL).floor()
	visible = true
	queue_redraw()

func hide_now() -> void:
	seconds_left = 0.0
	visible = false

func is_showing() -> bool:
	return visible

func _process(delta: float) -> void:
	if visible and not GameClock.is_stopped():
		seconds_left -= delta
		if seconds_left <= 0.0:
			visible = false

func _draw() -> void:
	# a pontinha do balão, apontando para a origem
	draw_colored_polygon(PackedVector2Array([Vector2(-3, -TAIL - 1), Vector2(3, -TAIL - 1), Vector2(0, 0)]), Color("FFF9EA"))
	draw_polyline(PackedVector2Array([Vector2(-3, -TAIL - 1), Vector2(0, 0), Vector2(3, -TAIL - 1)]), Color("38212B"), 1.0)
