class_name BedroomController
extends Node
## O quarto da criança: o rádio-relógio da mesinha marca a mesma hora do jogo e funciona como o da sala
## (mesmo estado, mesma moda e a mesma fala), e o calendário da parede marca o dia de hoje (a partir de
## 12/12/2005, com o Natal marcado no dia 25). Interações extras do quarto (janela, brinquedos...) são
## do MorningController. Os números do relógio são desenhados em pixel 3×5 por cima do relógio da arte.

const ROOM := &"quarto"
const CLOCK_AT := Vector2(79, 33)          # relógio digital da mesinha (19×11)
const CALENDAR_AT := Vector2(156, 21)      # a folha do calendário (parte dos números)
const ORANGE := Color("EB7451")
const DARK := Color("20334B")
const RADIO_HZ := [330, 392, 440, 392, 494, 440, 330, 294]

var _street: Street
var _inside := false
var _overlay: Node2D
var _player: AudioStreamPlayer

func _ready() -> void:
	_street = get_parent() as Street
	_player = AudioStreamPlayer.new()
	_player.stream = Tune.melody(RADIO_HZ, 0.29)
	_player.volume_db = -14.0
	add_child(_player)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.time_changed.connect(func(_m): if _overlay != null and is_instance_valid(_overlay): _overlay.queue_redraw())
	EventBus.day_started.connect(func(_d): if _overlay != null and is_instance_valid(_overlay): _overlay.queue_redraw())

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id == ROOM
	if not _inside:
		_player.stop()
		return
	var interior := (_street.get_node("AreaManager") as AreaManager).interior
	_overlay = _Overlay.new()
	_overlay.z_index = 3
	interior.entities.add_child(_overlay)
	interior.add_interaction(&"calendario", Rect2(150, 48, 30, 12), "Ver o calendário")
	interior.add_interaction(&"radio", Rect2(76, 67, 28, 12), "Ligar o rádio-relógio")
	_refresh()

func _refresh() -> void:
	if GameState.house.radio_on and not _player.playing:
		_player.play()
	elif not GameState.house.radio_on:
		_player.stop()
	var node := (_street.get_node("AreaManager") as AreaManager).interior.objects.get_node_or_null("quarto_radio") as Interactable
	if node != null:
		node.data.prompt = "Desligar o rádio" if GameState.house.radio_on else "Ligar o rádio-relógio"

func _on_interaction(id: StringName) -> void:
	if not _inside:
		return
	match id:
		&"quarto:calendario":
			EventBus.dialog_requested.emit(PackedStringArray(GameCalendar.lines(GameState.day)))
		&"quarto:radio":
			GameState.house.toggle_radio()
			EventBus.sfx_requested.emit(&"sfx_radio")
			_refresh()
			if GameState.house.radio_on:
				var hora := ClockModel.format_minutes(GameClock.model.whole_minutes())
				EventBus.dialog_requested.emit(PackedStringArray(["O rádio-relógio marca %s." % hora, "Rádio • " + ClockModel.radio_greeting(GameClock.model.whole_minutes())]))
			else:
				EventBus.dialog_requested.emit(PackedStringArray(["Silêncio de novo."]))

func _exit_tree() -> void:
	_player.stop()

## Desenho por cima da arte: o relógio com a hora do jogo e o número do dia no calendário.
class _Overlay extends Node2D:
	const DIGITS := {
		"0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
		"2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "111", "001", "111"],
		"4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
		"6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
		"8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
	}

	func _draw() -> void:
		draw_rect(Rect2(CLOCK_AT, Vector2(19, 11)), DARK)
		var text := ClockModel.format_minutes(GameClock.model.whole_minutes())      # "08:15"
		var x := CLOCK_AT.x + 2.0
		for ch in text:
			if ch == ":":
				draw_rect(Rect2(x, CLOCK_AT.y + 3.0, 1, 1), ORANGE)
				draw_rect(Rect2(x, CLOCK_AT.y + 5.0, 1, 1), ORANGE)
				x += 2.0
			else:
				var rows: Array = DIGITS[ch]
				for ry in 5:
					for rx in 3:
						if rows[ry][rx] == "1":
							draw_rect(Rect2(x + rx, CLOCK_AT.y + 3.0 + ry, 1, 1), ORANGE)
				x += 4.0
		# calendário: a folha mostra o dia de hoje; no Natal ganha um aro vermelho
		draw_rect(Rect2(CALENDAR_AT, Vector2(16, 11)), Color("FFF9EA"))
		var number := str(GameCalendar.day_of_month(GameState.day))
		var nx := CALENDAR_AT.x + (16.0 - (number.length() * 4.0 - 1.0)) / 2.0
		for ch in number:
			var rows: Array = DIGITS[ch]
			for ry in 5:
				for rx in 3:
					if rows[ry][rx] == "1":
						draw_rect(Rect2(nx + rx, CALENDAR_AT.y + 3.0 + ry, 1, 1), Color("38212B"))
			nx += 4.0
		if GameCalendar.is_christmas(GameState.day):
			draw_rect(Rect2(CALENDAR_AT, Vector2(16, 11)), Color("D35640"), false, 1.0)
