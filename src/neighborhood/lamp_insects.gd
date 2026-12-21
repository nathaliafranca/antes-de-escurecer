class_name LampInsects
extends Node2D
## Insetos voando em volta das lâmpadas dos postes à noite (pontinhos que orbitam, procedural).
## As lâmpadas ficam no alto dos postes (x da base + 2, y 56).

const LAMPS: Array[Vector2] = [Vector2(34, 56), Vector2(242, 56), Vector2(514, 56), Vector2(722, 56)]
const PER_LAMP := 4
var _t := 0.0

func _ready() -> void:
	z_index = 12
	position = Vector2.ZERO

func _process(delta: float) -> void:
	if visible and not GameClock.is_stopped():
		_t += delta
		queue_redraw()

func _draw() -> void:
	for li in LAMPS.size():
		for i in PER_LAMP:
			var a := _t * (1.6 + i * 0.5) + i * 1.7 + li
			var r := 7.0 + 4.0 * sin(_t * 0.9 + i)
			var p := LAMPS[li] + Vector2(cos(a) * r, sin(a * 1.3) * r * 0.6)
			draw_rect(Rect2(p.floor(), Vector2(1, 1)), Color("FFF2CE"))
			draw_rect(Rect2(p.floor() + Vector2(1, 0), Vector2(1, 1)), Color("FFB298", 0.8))
