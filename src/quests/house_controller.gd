class_name HouseController
extends Node
## A casa interativa (PR #27): TV de tubo, rádio-relógio, ventilador, geladeira e congelador (com o
## pote de sorvete), filtro de barro, sofá, telefone fixo e a cortina ao vento. O estado fica em
## GameState.house (HouseState); aqui há as telas, os quadros animados por cima do cenário da casa
## (posições em coordenadas da sala = canvas do protótipo menos o deslocamento 64,40) e as falas.
## Textos provisórios, aguardando aprovação da autora.

const CLIPS: ClipSet = preload("res://data/character/player_clips.tres")
const TEX_TV: Texture2D = preload("res://assets/fx/casa/fx_tv_casa.png")
const TEX_RADIO: Texture2D = preload("res://assets/fx/casa/fx_radio_casa.png")
const TEX_CURTAIN: Texture2D = preload("res://assets/fx/casa/fx_cortina_casa.png")
const TEX_PHONE: Texture2D = preload("res://assets/fx/casa/fx_fone_casa.png")
const TEX_FILTER: Texture2D = preload("res://assets/fx/casa/fx_filtro_casa.png")
const TEX_DOORS: Texture2D = preload("res://assets/sprites/props/casa/prop_geladeira_portas.png")
const TEX_FAN: Texture2D = preload("res://assets/sprites/props/casa/prop_ventilador.png")

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")
const ROOM := &"casa"
const FAN_FPS := 18.0
const CURTAIN_FPS := 5.0
const WATER_SECONDS := 1.0
const SOFA_SEAT := Vector2(84, 58)
## Moda do rádio-relógio (provisória, como no protótipo).
const RADIO_HZ := [330, 392, 440, 392, 494, 440, 330, 294]
const MODAL_MENU := "menu"

## Ids tratados aqui (a fala dinâmica do rádio sai do InteriorTalk, por isso ele não entra).
static func takes_over(id: StringName) -> bool:
	return id == &"casa:radio_relogio"

var _street: Street
var _interior: Interior
var _menu: ChoiceMenu
var _inspect: InspectView
var _token := 0
var _busy := false
var _sitting := false
var _inside := false
var _clock := 0.0
var _next_water := 0.0
var _water_until := 0.0
var _gust_until := 0.0
var _next_gust := 6.0
var _tv: Sprite2D
var _radio: Sprite2D
var _curtain: Sprite2D
var _phone: Sprite2D
var _filter: Sprite2D
var _doors: Sprite2D
var _fan: Sprite2D
var _fan_base := Vector2.ZERO
var _radio_player: AudioStreamPlayer
var _phone_player: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_street = get_parent() as Street
	_menu = _street.get_node("ChoiceMenu") as ChoiceMenu
	_inspect = _street.get_node("InspectView") as InspectView
	_rng.randomize()
	_radio_player = _make_player(Tune.melody(RADIO_HZ, 0.29))
	_phone_player = _make_player(Tune.tone(425.0))
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): _cancel())
	GameState.house.changed.connect(_refresh)
	EventBus.player_walked.connect(func(seconds: float): if not _inside: GameState.condition.walk_outdoors(seconds, BALANCE.dirty_feet_after_seconds))

func _make_player(stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -14.0
	add_child(player)
	return player

func _on_area_entered(area_id: StringName) -> void:
	if area_id == ROOM:
		_build()
	elif _inside:
		_leave()

# --- montagem (a sala é refeita a cada entrada) ---

func _build() -> void:
	_interior = (_street.get_node("AreaManager") as AreaManager).interior
	if _interior == null:
		return
	_inside = true
	var e := _interior.entities
	_tv = _overlay(e, TEX_TV, 3, Vector2(16, 38), 74.01)
	_radio = _overlay(e, TEX_RADIO, 2, Vector2(19, 133), 156.01)
	_curtain = _overlay(e, TEX_CURTAIN, 4, Vector2(68, 8), 20.0)
	_phone = _overlay(e, TEX_PHONE, 2, Vector2(127, 36), 62.01)
	_filter = _overlay(e, TEX_FILTER, 2, Vector2(194, 26), 65.01)
	_doors = _overlay(e, TEX_DOORS, 3, Vector2(314, 17), 65.02)
	_fan_base = Vector2(56, 71)
	_fan = _overlay(e, TEX_FAN, 6, _fan_base, 111.0)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(12, 6)
	shape.shape = box
	shape.position = Vector2(16, 37)
	body.add_child(shape)
	_fan.add_child(body)
	# objetos que antes só falavam: agora o controle é daqui
	for key in ["tv", "telefone", "geladeira"]:
		var node := _interior.objects.get_node_or_null("casa_%s" % key) as Interactable
		if node != null:
			node.data.lines = PackedStringArray()
	_interior.add_interaction(&"ventilador", Rect2(60, 113, 24, 14), "Ligar o ventilador")
	_interior.add_interaction(&"sofa", Rect2(65, 69, 40, 12), "Sentar no sofá")
	_refresh()

## Quadro animado por cima de um objeto: ordena (y-sort) logo depois da base do objeto.
func _overlay(parent: Node2D, texture: Texture2D, frames: int, top_left: Vector2, sort_y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = Vector2(top_left.x, sort_y)
	s.offset = Vector2(0, top_left.y - sort_y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(s)
	return s

func _leave() -> void:
	_stop_sounds()
	if _sitting:
		_stand()
	GameState.house.leave()
	_inside = false
	_interior = null

func _stop_sounds() -> void:
	_radio_player.stop()
	_phone_player.stop()

# --- estado → tela ---

func _refresh() -> void:
	if not _inside or not is_instance_valid(_tv):
		return
	var h := GameState.house
	_tv.visible = h.tv_is_on()
	_tv.frame = h.tv_channel
	_radio.visible = h.radio_on
	_radio.frame = 1
	_phone.visible = h.phone_off_hook
	_phone.frame = 1
	_doors.visible = h.fridge_door != HouseState.DOOR_CLOSED
	_doors.frame = h.fridge_door
	_filter.visible = _clock < _water_until
	_filter.frame = 1
	if h.radio_on and not _radio_player.playing:
		_radio_player.play()
	elif not h.radio_on:
		_radio_player.stop()
	if h.phone_off_hook and not _phone_player.playing:
		_phone_player.play()
	elif not h.phone_off_hook:
		_phone_player.stop()

func _process(delta: float) -> void:
	if not _inside or not is_instance_valid(_fan):
		return
	_clock += delta
	var h := GameState.house
	if h.fan_on:
		_fan.frame = int(_clock * FAN_FPS) % 6
		_fan.position.x = _fan_base.x + sin(_clock * 3.0) * 2.0
	else:
		_fan.frame = 0
		_fan.position.x = _fan_base.x
	# rajada de vento: a cortina balança por uns segundos de tempos em tempos (e sempre com o ventilador)
	if _clock > _next_gust:
		_gust_until = _clock + _rng.randf_range(2.5, 4.0)
		_next_gust = _gust_until + _rng.randf_range(6.0, 14.0)
	var windy := _clock < _gust_until or h.fan_on
	_curtain.frame = int(_clock * CURTAIN_FPS) % 4 if windy else 0
	if _filter.visible and _clock >= _water_until:
		_filter.visible = false

# --- interações ---

func _on_interaction(id: StringName) -> void:
	if _busy or not _inside or (_sitting and id != &"casa:sofa"):
		return
	match id:
		&"casa:tv": _tv_menu()
		&"casa:radio_relogio": _radio_toggle()
		&"casa:geladeira": _fridge_menu()
		&"casa:telefone": _phone_toggle()
		&"casa:ventilador": _fan_interact()
		&"casa:sofa": _sofa()
		&"casa:filtro_barro":
			if _clock >= _next_water:           # beber água devolve energia (com espera, para não virar truque)
				GameState.energy.recover(BALANCE.energy_water)
				_next_water = _clock + BALANCE.energy_water_cooldown_seconds
				if GameSettings.snack_animations:
					(_street.get_node("SnackAnimator") as SnackAnimator).play(&"agua")      # só a bebida que valeu
			_water_until = _clock + WATER_SECONDS
			EventBus.sfx_requested.emit(&"sfx_agua_filtro")
			_refresh()

func _narrate(lines: Array) -> void:
	EventBus.dialog_requested.emit(PackedStringArray(lines))

func _tv_menu() -> void:
	var h := GameState.house
	_busy = true
	var token := _token
	var options: Array[String] = []
	if h.tv_is_on():
		options = ["Mudar de canal", "Desligar a TV", "Olhar a estante"]
	else:
		options = ["Ligar a TV", "Olhar a estante"]
	var choice := await _menu.ask(options)
	if token != _token:
		return
	_busy = false
	if choice < 0:
		return
	match options[choice]:
		"Ligar a TV", "Mudar de canal":
			h.next_channel()
			EventBus.sfx_requested.emit(&"sfx_tv_canal")
			_narrate([["TV desligada.", "Canal 2 • Desenho da tarde!", "Canal 5 • Já começou o jornal?"][h.tv_channel]])
		"Desligar a TV":
			h.turn_tv_off()
			_narrate(["Pronto. A tela apagou e deixou um estalinho."])
		"Olhar a estante":
			_photo()

func _photo() -> void:
	_busy = true
	var token := _token
	_inspect.show_photo()
	_narrate_speech(&"avo", ["\"Essa foto foi no seu aniversário. Você dormiu antes do parabéns!\""])
	await _inspect.closed
	if token == _token:
		_busy = false

func _narrate_speech(who: StringName, lines: Array) -> void:
	var typed: Array[String] = []
	for l in lines:
		typed.append(l)
	EventBus.dialog_requested.emit(DialogLine.speech_lines(typed, who))

func _radio_toggle() -> void:
	var h := GameState.house
	h.toggle_radio()
	EventBus.sfx_requested.emit(&"sfx_radio")
	if h.radio_on:
		var hora := ClockModel.format_minutes(GameClock.model.whole_minutes())
		_narrate(["O rádio-relógio marca %s." % hora, "Rádio • " + ClockModel.radio_greeting(GameClock.model.whole_minutes())])
	else:
		_narrate(["Silêncio de novo."])

func _phone_toggle() -> void:
	var h := GameState.house
	h.toggle_phone()
	if h.phone_off_hook:
		_narrate(["Alô? Ih, só tem sinal de linha.", "Melhor pôr de volta antes que a mãe veja."])
	else:
		_narrate(["No gancho."])

func _fan_interact() -> void:
	var h := GameState.house
	if not h.fan_on:
		h.toggle_fan()
		EventBus.sfx_requested.emit(&"sfx_ventilador")
		_narrate(["O ventilador começou a girar. Que ventinho bom!"])
		return
	_busy = true
	var token := _token
	var options: Array[String] = ["Falar no ventilador", "Desligar"]
	var choice := await _menu.ask(options)
	if token != _token:
		return
	_busy = false
	if choice == 0:
		_narrate(["Aaaaaa… minha voz fica engraçada!", "Aaaa-aaa-aaaa! Você riu sozinho."])
	elif choice == 1:
		h.toggle_fan()
		_narrate(["Parou. Que calor!"])

func _fridge_menu() -> void:
	var h := GameState.house
	_busy = true
	var token := _token
	var options: Array[String] = []
	match h.fridge_door:
		HouseState.DOOR_CLOSED:
			options = ["Abrir a geladeira", "Abrir o congelador"]
		HouseState.DOOR_FRIDGE:
			options = ["Abrir o congelador", "Fechar a porta"]
		_:
			options = ["Olhar o pote", "Abrir a geladeira", "Fechar a porta"]
	var choice := await _menu.ask(options)
	if token != _token:
		return
	_busy = false
	if choice < 0:
		return
	match options[choice]:
		"Abrir a geladeira":
			h.open_door(HouseState.DOOR_FRIDGE)
			_narrate(["Tem tomate, leite e uma panela de ontem.", "Ímãs de abacaxi e de pizzaria na porta."])
		"Abrir o congelador":
			h.open_door(HouseState.DOOR_FREEZER)
			_freezer()
		"Olhar o pote":
			_pote()
		"Fechar a porta":
			h.close_door()
			_narrate(["Fechei direitinho."])

## Abriu o congelador: o pote branco de tampa vermelha. Na primeira vez a criança se anima.
func _freezer() -> void:
	var first := not GameState.house.beans_discovered
	_narrate(["NOSSA! Tem sorvete!"] if first else ["Nem vou me iludir."])
	_busy = true
	var token := _token
	await EventBus.dialog_finished
	if token != _token:
		return
	_busy = false
	_pote()

func _pote() -> void:
	_busy = true
	var token := _token
	var options: Array[String] = ["Abrir o pote", "Guardar"]
	var choice := await _menu.ask(options)
	if token != _token:
		return
	if choice != 0:
		_busy = false
		GameState.house.close_door()
		_narrate(["Você guardou o pote e fechou o congelador."])
		return
	var first := GameState.house.discover_beans()
	_inspect.show_pote()
	var finished := await _inspect.play_open()
	if token != _token or not finished:
		_busy = false
		return
	EventBus.sfx_requested.emit(&"sfx_tampa_pote")
	_narrate(["…", "Ah, mãe... de novo?!"] if first else ["Feijão congelado. Como sempre."])
	await EventBus.dialog_finished
	if token != _token:
		return
	await _menu.ask(["Guardar o pote"] as Array[String])
	if token != _token:
		return
	_inspect.close()
	GameState.house.close_door()
	_busy = false

# --- sofá ---

func _sofa() -> void:
	if _sitting:
		_stand()
	else:
		_sit()

func _sit() -> void:
	var player := _street.player
	_sitting = true
	GameState.house.sitting_on_sofa = true
	_token += 0
	var token := _token
	player.begin_cutscene()
	var from := player.global_position
	for column in CLIPS.order(&"sentar"):
		if token != _token or not _sitting:
			return
		player.visual.move_to(_interior.entities.to_global(SOFA_SEAT + CLIPS.offset_for(&"sentar", int(column))) - from)
		player.visual.play_clip_frame(&"sentar", int(column), CLIPS.row)
		await get_tree().create_timer(CLIPS.frame_seconds(&"sentar") / maxf(GameSettings.cutscene_time_scale, 0.001)).timeout
	GameState.house.changed.emit()
	if GameState.condition.feet_dirty and token == _token and _sitting:
		# só reclama se os pés realmente sujaram (andou na rua); depois a criança tira o pé do sofá
		GameState.condition.clean_feet()
		EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"%s\"" % ContextLines.MAE_SOFA], &"mae", &"serio"))
		await EventBus.dialog_finished
		if token == _token:
			_stand()

func _stand() -> void:
	if not _sitting:
		return
	_sitting = false
	GameState.house.sitting_on_sofa = false
	var player := _street.player
	player.visual.end_clip()
	player.visual.move_to(Vector2.ZERO)
	player.end_cutscene()
	GameState.house.changed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not _sitting or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right") \
			or event.is_action_pressed("move_up") or event.is_action_pressed("move_down"):
		get_viewport().set_input_as_handled()
		_stand()

## Novo dia (ou saída): fecha tudo o que estiver aberto e devolve o controle.
func _cancel() -> void:
	_token += 1
	_busy = false
	if _sitting:
		_stand()
	_menu.cancel()
	_inspect.close()

func _exit_tree() -> void:
	_stop_sounds()
