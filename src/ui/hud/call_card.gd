class_name CallCard
extends Control
## O recado da mãe (arte do PR #82, ui_chamado em (122,4)): retrato, título, mensagem em até duas
## linhas (284 px, entrelinha de 13) e, quando o chamado tem prazo, os segundos num selo. Um só cartão
## para todos os chamados; sem prazo ele some sozinho depois de `hold`. Enquanto aparece, o HUD
## esconde a fileira de itens.

const FONT: FontFile = preload("res://assets/fonts/varanda.fnt")
const TEX_CARD: Texture2D = preload("res://assets/ui/recados/ui_chamado.png")
const CARD_AT := Vector2(122, 4)
const PORTRAIT_AT := Vector2(130, 10)
const TITLE_AT := Vector2(179, 10)
const TEXT_AT := Vector2(179, 26)
const TEXT_WIDTH := 284.0
const LINE_HEIGHT := 13.0
const SECONDS_BOX := Rect2(413, 11, 60, 14)      # onde ficam os segundos (centralizados em x 443)
const TITLE := "A mãe está chamando!"
const COLOR_TITLE := Color("FFDA7B")
const COLOR_TEXT := Color("FFF9EA")

var message := ""
var mood: StringName = &"normal"
## Segundos que faltam (-1 = chamado sem prazo, sem selo).
var seconds := -1
var _hold_left := 0.0

func _init() -> void:
	name = "CallCard"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size = Vector2(480, 270)

## Mostra o recado. `hold` > 0: some sozinho depois desse tempo (chamados sem prazo).
func show_call(text: String, left: int = -1, new_mood: StringName = &"normal", hold: float = 0.0) -> void:
	message = text
	seconds = left
	mood = new_mood
	_hold_left = hold
	visible = true
	queue_redraw()

func hide_call() -> void:
	if not visible:
		return
	visible = false
	message = ""
	seconds = -1
	_hold_left = 0.0

func is_active() -> bool:
	return visible

func set_seconds(left: int) -> void:
	if left != seconds:
		seconds = left
		queue_redraw()

func _process(delta: float) -> void:
	if visible and _hold_left > 0.0:
		_hold_left -= delta
		if _hold_left <= 0.0:
			hide_call()

## A mensagem em linhas de `width` px: respeita "\n" e quebra por palavra; no máximo duas linhas.
static func wrap_lines(text: String, width: float = TEXT_WIDTH) -> Array[String]:
	var lines: Array[String] = []
	for part in text.split("\n"):
		var current := ""
		for word in part.split(" "):
			var attempt := word if current == "" else current + " " + word
			if current == "" or FONT.get_string_size(attempt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= width:
				current = attempt
			else:
				lines.append(current)
				current = word
		if current != "":
			lines.append(current)
	if lines.size() > 2:
		lines = lines.slice(0, 2)
	return lines

func _draw() -> void:
	draw_texture(TEX_CARD, CARD_AT)
	var portrait := DialogSpeakers.portrait(&"mae", mood)
	if portrait != null:
		draw_texture_rect_region(portrait, Rect2(PORTRAIT_AT, Vector2(40, 40)), Rect2(4, 4, 40, 40))
	draw_string(FONT, TITLE_AT + Vector2(0, 10), TITLE, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, COLOR_TITLE)
	if seconds >= 0:
		draw_string(FONT, SECONDS_BOX.position + Vector2(0, 10), "%d s" % seconds, HORIZONTAL_ALIGNMENT_CENTER, SECONDS_BOX.size.x, 12, COLOR_TEXT)
	var lines := wrap_lines(message)
	# uma linha só fica no meio da área do texto (altura de duas linhas)
	var top := TEXT_AT.y + (LINE_HEIGHT / 2.0 if lines.size() == 1 else 0.0)
	for i in lines.size():
		draw_string(FONT, Vector2(TEXT_AT.x, top + i * LINE_HEIGHT + 10), lines[i], HORIZONTAL_ALIGNMENT_LEFT, TEXT_WIDTH, 12, COLOR_TEXT)
