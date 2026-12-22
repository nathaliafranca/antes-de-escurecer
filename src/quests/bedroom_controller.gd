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
const TEX_DETAILS: Texture2D = preload("res://assets/ui/turma/ui_detalhes_quarto.png")
const TEX_WARDROBE_SHUT: Texture2D = preload("res://assets/ui/turma/ui_armario_fechado.png")
const TEX_WARDROBE_OPEN: Texture2D = preload("res://assets/ui/turma/ui_armario_aberto.png")
const TEX_BLANKET: Texture2D = preload("res://assets/ui/turma/ui_cobertor.png")
## Posições dentro do quarto (a arte do Codex dá as de tela; o quarto começa em (110,40)).
const WARDROBE_AT := Vector2(185, 13)
const BLANKET_AT := Vector2(19, 63)
const SLEEPER_AT := Vector2(32, 44)
const SLEEP_FADE_MAX := 0.91
const SLEEP_SECONDS := 3.6
const WAKE_LINE := "Ué... já é amanhã?! Era pra ser só uma soneca!"

var _street: Street
var _inside := false
var _overlay: Node2D
var _player: AudioStreamPlayer
var _wardrobe: Sprite2D
var _busy := false
var _slept := false          # dormiu na cama: ao acordar, a fala da soneca
var _sleeper: Sprite2D
var _blanket: Sprite2D
var _fade: ColorRect
var _fade_layer: CanvasLayer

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
	EventBus.day_started.connect(_on_day_started)

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id == ROOM
	if not _inside:
		_player.stop()
		return
	var interior := (_street.get_node("AreaManager") as AreaManager).interior
	_overlay = _Overlay.new()
	_overlay.z_index = 3
	interior.entities.add_child(_overlay)
	_build_details(interior)
	interior.add_interaction(&"calendario", Rect2(150, 48, 30, 12), "Ver o calendário")
	interior.add_interaction(&"armario", Rect2(185, 70, 59, 12), "Abrir o guarda-roupa")
	interior.add_interaction(&"cama", Rect2(72, 76, 12, 44), "Deitar na cama")
	interior.add_interaction(&"radio", Rect2(76, 67, 28, 12), "Ligar o rádio-relógio")
	_refresh()

## A decoração nova (pôsteres, bandeirinhas, escrivaninha, chinelos, bola) e o guarda-roupa.
func _build_details(interior: Interior) -> void:
	var details := Sprite2D.new()
	details.name = "detalhes_quarto"
	details.texture = TEX_DETAILS
	details.centered = false
	details.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interior.entities.add_child(details)
	interior.entities.move_child(details, 0)
	_wardrobe = Sprite2D.new()
	_wardrobe.name = "guarda_roupa"
	_wardrobe.texture = TEX_WARDROBE_SHUT
	_wardrobe.centered = false
	_wardrobe.position = WARDROBE_AT
	_wardrobe.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interior.entities.add_child(_wardrobe)
	interior.entities.move_child(_wardrobe, 1)

func _refresh() -> void:
	if GameState.house.radio_on and not _player.playing:
		_player.play()
	elif not GameState.house.radio_on:
		_player.stop()
	var node := (_street.get_node("AreaManager") as AreaManager).interior.objects.get_node_or_null("quarto_radio") as Interactable
	if node != null:
		node.data.prompt = "Desligar o rádio" if GameState.house.radio_on else "Ligar o rádio-relógio"

func _on_interaction(id: StringName) -> void:
	if not _inside or _busy:
		return
	match id:
		&"quarto:armario":
			_open_wardrobe()
		&"quarto:cama":
			_lie_down()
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

# --- guarda-roupa ---

func _open_wardrobe() -> void:
	_busy = true
	_wardrobe.texture = TEX_WARDROBE_OPEN
	EventBus.sfx_requested.emit(&"sfx_armario")
	var menu := _street.get_node("ChoiceMenu") as ChoiceMenu
	var names: Array[String] = []
	for i in PlayerLook.OUTFIT_NAMES.size():
		names.append("Camiseta %s%s" % [PlayerLook.OUTFIT_NAMES[i], " (já estou com ela)" if i == GameState.look.outfit else ""])
	names.append("Fechar")
	var pick := await menu.ask(names)
	if pick >= 0 and pick < PlayerLook.OUTFIT_NAMES.size() and pick != GameState.look.outfit:
		var look := GameState.look.copy()
		look.outfit = pick
		GameState.set_look(look)
		EventBus.dialog_requested.emit(PackedStringArray(["Camiseta %s vestida. Combina com as férias!" % PlayerLook.OUTFIT_NAMES[pick]]))
		await EventBus.dialog_finished
	if is_instance_valid(_wardrobe):
		_wardrobe.texture = TEX_WARDROBE_SHUT
	_busy = false

# --- cama: dormir até amanhã ---

const PRAYER := ["Jesus, obrigado por mais um dia de férias.", "Abençoa a mãe, a vó e o bairro todo.", "E que amanhã tenha picolé. Amém."]

func _lie_down() -> void:
	var night := GameState.night
	if GameState.morning.is_active():
		EventBus.dialog_requested.emit(PackedStringArray(["Agora não: primeiro a higiene e o café da manhã."]))
		return
	if night.active:
		var next := night.next_step()
		if next != &"reza":
			EventBus.dialog_requested.emit(PackedStringArray(["Ainda não: antes de dormir, preciso %s." % NightState.STEP_NAMES[next]]))
			return
		_busy = true
		EventBus.dialog_requested.emit(PackedStringArray(PRAYER))       # reza antes de dormir (sem penalidade)
		await EventBus.dialog_finished
		night.do_step(&"reza")
		GameState.save_progress()
		await _sleep_scene()
		_busy = false
		return
	_busy = true
	var menu := _street.get_node("ChoiceMenu") as ChoiceMenu
	var pick := await menu.ask(["Dormir até amanhã", "Agora não"] as Array[String])
	if pick != 0 or GameClock.day_over:
		_busy = false
		return
	await _sleep_scene()
	_busy = false

## A criança deita (some do chão, aparece dormindo atrás do cobertor), a luz escurece e o dia acaba.
## Usa o fim de dia de sempre (`GameClock.end_day`), que já avança o dia uma única vez.
func _sleep_scene() -> void:
	var player := _street.player
	var interior := (_street.get_node("AreaManager") as AreaManager).interior
	player.begin_cutscene()
	player.visible = false
	GameState.sleeping = true
	EventBus.interaction_target_changed.emit(null)
	var appearance := GameState.appearance()
	_sleeper = Sprite2D.new()
	_sleeper.texture = KidSprites.clip_sheet(appearance, &"dormir", [&"body", &"eyes", &"hair_front"])
	_sleeper.hframes = 4
	_sleeper.vframes = 4
	_sleeper.frame = 0
	_sleeper.centered = false
	_sleeper.position = SLEEPER_AT
	_sleeper.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interior.entities.add_child(_sleeper)
	_blanket = Sprite2D.new()
	_blanket.texture = TEX_BLANKET
	_blanket.centered = false
	_blanket.position = BLANKET_AT
	_blanket.z_index = 2
	_blanket.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interior.entities.add_child(_blanket)
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 8
	_fade = ColorRect.new()
	_fade.color = Color(0.08, 0.07, 0.2, 0.0)
	_fade.size = Vector2(480, 270)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade)
	_street.add_child(_fade_layer)
	var scale := maxf(GameSettings.cutscene_time_scale, 0.001)
	var t := 0.0
	var step := 0.1
	while t < SLEEP_SECONDS:
		await get_tree().create_timer(step / scale).timeout
		t += step
		if not is_instance_valid(_sleeper):
			return
		_sleeper.frame = mini(int(t * 5.0), 2) if t < 1.0 else 2 + int(t * 2.0) % 2
		_fade.color.a = minf(SLEEP_FADE_MAX, t * 0.6)
	_slept = true
	GameClock.end_day(&"sleep")

## Um dia novo: desfaz a cena de dormir, a luz volta e a criança acorda dizendo a fala da soneca.
func _on_day_started(_day: int) -> void:
	GameState.sleeping = false
	if _sleeper == null:
		return
	if is_instance_valid(_sleeper):
		_sleeper.queue_free()
	if is_instance_valid(_blanket):
		_blanket.queue_free()
	_sleeper = null
	_blanket = null
	var player := _street.player
	player.visible = true
	player.end_cutscene()
	if _fade_layer != null:
		var layer := _fade_layer
		var fade := _fade
		_fade_layer = null
		_fade = null
		var tween := create_tween()
		tween.tween_property(fade, "color:a", 0.0, 1.2 / maxf(GameSettings.cutscene_time_scale, 0.001))
		tween.tween_callback(layer.queue_free)
	if _slept:
		_slept = false
		await get_tree().process_frame
		EventBus.dialog_requested.emit(PackedStringArray([WAKE_LINE]))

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
