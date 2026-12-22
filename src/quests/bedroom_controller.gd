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
const TEX_BLANKET: Texture2D = preload("res://assets/fx/pracinha/fx_cobertor.png")
const TEX_MIOLO: Texture2D = preload("res://assets/fx/pracinha/fx_miolo_quarto.png")
const TEX_FLOOR_DESK: Texture2D = preload("res://assets/fx/pracinha/fx_piso_mesa.png")
const TEX_FLOOR_CHEST: Texture2D = preload("res://assets/fx/pracinha/fx_piso_bau.png")
const TEX_FAN: Texture2D = preload("res://assets/fx/pracinha/fx_ventilador_quarto.png")
const TEX_CHEST: Texture2D = preload("res://assets/fx/pracinha/fx_bau.png")
const TEX_SPRING: Texture2D = preload("res://assets/fx/pracinha/fx_mola.png")
const TEX_KITE: Texture2D = preload("res://assets/fx/pracinha/fx_pipa.png")
const TEX_TOP: Texture2D = preload("res://assets/fx/pracinha/fx_piao.png")
const FAN_AT := Vector2(155, 42)               # canto superior esquerdo; 24×30, 6 quadros, 9 fps
const FAN_FPS := 9.0
const CHEST_AT := Vector2(186, 132)            # 56×40, 4 quadros, 7 fps
const CHEST_FPS := 7.0
const SPRING_FPS := 5.0
const TOY_SPOTS := [Vector2(112, 138), Vector2(140, 138), Vector2(160, 138)]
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
var _fan: Sprite2D
var _fan_on := true          # é verão: o ventilador do quarto começa ligado
var _fan_time := 0.0
var _chest: Sprite2D
var _chest_open := false
var _rest_blanket: Sprite2D
var _toys: Array[Sprite2D] = []
var _spring: Sprite2D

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
	interior.add_interaction(&"ventilador", Rect2(152, 72, 30, 12), "Desligar o ventilador" if _fan_on else "Ligar o ventilador")
	interior.add_interaction(&"brinquedos", Rect2(196, 135, 36, 12), "Abrir o baú de brinquedos")
	_refresh()

## A decoração nova (pôsteres, bandeirinhas, escrivaninha, chinelos, bola) e o guarda-roupa.
func _build_details(interior: Interior) -> void:
	_chest_open = false
	_toys.clear()
	# pisos novos por cima dos desenhos antigos (pai em y 0: ordena logo depois do fundo, abaixo dos móveis)
	var floors := Node2D.new()
	floors.name = "pisos_quarto"
	interior.entities.add_child(floors)
	for item in [[TEX_MIOLO, Vector2(88, 122)], [TEX_FLOOR_DESK, Vector2(12, 142)], [TEX_FLOOR_CHEST, Vector2(185, 129)]]:
		var piece := Sprite2D.new()
		piece.texture = item[0]
		piece.centered = false
		piece.position = item[1]
		piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		floors.add_child(piece)
	_rest_blanket = Sprite2D.new()
	_rest_blanket.name = "cobertor_cama"
	_rest_blanket.texture = TEX_BLANKET
	_rest_blanket.centered = false
	_rest_blanket.position = BLANKET_AT
	_rest_blanket.visible = not GameState.sleeping
	_rest_blanket.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interior.entities.add_child(_rest_blanket)
	_fan = _sheet(interior, TEX_FAN, 6, Vector2(FAN_AT.x, FAN_AT.y + 30.0), Vector2(0, -30))
	_fan.name = "ventilador_quarto"
	_chest = _sheet(interior, TEX_CHEST, 4, Vector2(CHEST_AT.x, CHEST_AT.y + 40.0), Vector2(0, -40))
	_chest.name = "bau_brinquedos"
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

func _sheet(interior: Interior, texture: Texture2D, frames: int, feet: Vector2, offset: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.offset = offset
	s.position = feet
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interior.entities.add_child(s)
	return s

func _process(delta: float) -> void:
	if not _inside:
		return
	if _fan != null and is_instance_valid(_fan):
		if _fan_on:
			_fan_time += delta
			_fan.frame = int(_fan_time * FAN_FPS) % 6
	if _spring != null and is_instance_valid(_spring):
		_spring.frame = int(Time.get_ticks_msec() / 1000.0 * SPRING_FPS) % 4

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
		&"quarto:ventilador":
			_fan_on = not _fan_on
			EventBus.sfx_requested.emit(&"sfx_ventilador")
			var node := (_street.get_node("AreaManager") as AreaManager).interior.objects.get_node_or_null("quarto_ventilador") as Interactable
			if node != null:
				node.data.prompt = "Desligar o ventilador" if _fan_on else "Ligar o ventilador"
			EventBus.dialog_requested.emit(PackedStringArray(["O ventilador volta a girar." if _fan_on else "Ventilador desligado. Já já o calor aperta."]))
		&"quarto:brinquedos":
			_open_chest()
		&"quarto:radio":
			GameState.house.toggle_radio()
			EventBus.sfx_requested.emit(&"sfx_radio")
			_refresh()
			if GameState.house.radio_on:
				var hora := ClockModel.format_minutes(GameClock.model.whole_minutes())
				EventBus.dialog_requested.emit(PackedStringArray(["O rádio-relógio marca %s." % hora, "Rádio • " + ClockModel.radio_greeting(GameClock.model.whole_minutes())]))
			else:
				EventBus.dialog_requested.emit(PackedStringArray(["Silêncio de novo."]))

# --- baú de brinquedos ---

const TOY_LINES := {
	"urso": ["O urso de pelúcia e o carrinho de lata. Os tesouros ficam aí, de guarda."],
	"mola": ["A mola mágica! Desce a escada sozinha, tchac, tchac, tchac."],
	"pipa": ["A pipa de papel de seda. Falta só um dia de vento bom."],
	"piao": ["O pião de madeira. Dá pra ficar rodando até a mãe chamar."],
}

## Abre o baú (4 quadros a 7 fps, fica aberto), mostra a mola, a pipa e o pião para olhar e fecha ao final.
func _open_chest() -> void:
	_busy = true
	EventBus.sfx_requested.emit(&"sfx_armario")
	var scale := maxf(GameSettings.cutscene_time_scale, 0.001)
	for f in 4:
		_chest.frame = f
		await get_tree().create_timer(1.0 / CHEST_FPS / scale).timeout
		if not is_instance_valid(_chest):
			_busy = false
			return
	_chest_open = true
	var interior := (_street.get_node("AreaManager") as AreaManager).interior
	_toys.clear()
	_spring = null
	var list := [[TEX_SPRING, 4], [TEX_KITE, 1], [TEX_TOP, 1]]
	for i in 3:
		var toy := Sprite2D.new()
		toy.texture = list[i][0]
		toy.hframes = list[i][1]
		toy.centered = false
		toy.position = TOY_SPOTS[i]
		toy.z_index = 3
		toy.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		interior.entities.add_child(toy)
		_toys.append(toy)
	_spring = _toys[0]
	var menu := _street.get_node("ChoiceMenu") as ChoiceMenu
	while true:
		var pick := await menu.ask(["Olhar a mola", "Olhar a pipa", "Olhar o pião", "Olhar o urso e o carrinho", "Fechar o baú"] as Array[String])
		var keys := ["mola", "pipa", "piao", "urso"]
		if pick < 0 or pick >= keys.size():
			break
		EventBus.dialog_requested.emit(PackedStringArray(TOY_LINES[keys[pick]]))
		await EventBus.dialog_finished
	_close_chest()
	_busy = false

func _close_chest() -> void:
	for toy in _toys:
		if is_instance_valid(toy):
			toy.queue_free()
	_toys.clear()
	_spring = null
	_chest_open = false
	if is_instance_valid(_chest):
		_chest.frame = 0
	EventBus.sfx_requested.emit(&"sfx_armario")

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
	if is_instance_valid(_rest_blanket):
		_rest_blanket.visible = false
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
	if is_instance_valid(_rest_blanket):
		_rest_blanket.visible = true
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
