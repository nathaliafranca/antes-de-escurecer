class_name NeighborhoodController
extends Node
## O bairro ao entardecer (PR #29): cachorro atrás do portão, vizinha varrendo, galinhas, carrinho de
## picolé, varal ao vento, amigos chamando no portão e o acender das luzes (cor do mundo + luzes das
## casas e dos postes). Tudo no mundo da rua (some nos interiores junto com o cenário), sem bloquear
## as rotas: só a vizinha tem os pés sólidos, e fora da faixa de passagem da calçada.
## Coordenadas = as da rua (as do protótipo art_source/bairro). Textos provisórios.

const TEX_VARAL: Texture2D = preload("res://assets/fx/bairro/fx_bairro_varal.png")
const TEX_DOG: Texture2D = preload("res://assets/fx/bairro/fx_bairro_cao.png")
const TEX_CHICKEN: Texture2D = preload("res://assets/fx/bairro/fx_bairro_galinha.png")
const TEX_CART: Texture2D = preload("res://assets/fx/sorveteiro/fx_sorveteiro_carrinho.png")   # 4 quadros 68×40 (já com o sorveteiro)
const TEX_LIGHTS: Texture2D = preload("res://assets/fx/bairro/fx_bairro_luzes.png")
const TEX_SWEEPER: Texture2D = preload("res://assets/sprites/npcs/vizinha/npc_vizinha_varrer.png")
const TEX_TALKING: Texture2D = preload("res://assets/sprites/npcs/vizinha/npc_vizinha_conversa.png")
const TEX_WALK: Texture2D = preload("res://assets/sprites/npcs/vizinha/npc_vizinha_walk.png")            # 4 quadros × 4 direções, sem vassoura
const TEX_GATHER: Texture2D = preload("res://assets/sprites/npcs/varal/npc_vizinha_recolher.png")       # 32 quadros de 24×40: 4 peças × 8
const TEX_VARAL_RAIN: Texture2D = preload("res://assets/fx/varal/fx_varal_recolher.png")                # 5 estados de 72×34
const TEX_SNEAKERS: Texture2D = preload("res://assets/fx/varal/fx_tenis_no_fio.png")                    # 8 quadros de 32×32
const SNEAKERS_AT := Vector2(261, 64)                       # canto do tênis, no fio entre a casa e a Venda Sol
const SNEAKERS_FPS_BREEZE := 4.0
const SNEAKERS_FPS_WIND := 10.0
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

const FPS := 5.0
## O varal da vizinha, ao lado da casa dela (o varal estático do quintal fica como está).
const VARAL_AT := Vector2(503, 110)
const DOG_AT := Vector2(186, 123)                 # canto de cima à esquerda do cachorro
const GATE_BARS := [188, 193, 198, 203, 208]      # grades do portão (1 px), por cima do cachorro
const GATE_COLOR := Color("24516A")
const DOG_SORT_Y := 144.1                         # logo depois da base da fachada
## A vizinha varre a calçada da casa do VIZINHO (à direita; 'v' do mapa), não a da família.
const SWEEPER_FEET := Vector2(650, 148)
const CHICKEN_X := [245.0, 262.0, 279.0]
const CHICKEN_TOP := 150.0
const CHICKEN_BOTTOM := 238.0
const CHICKEN_SPEED := 18.0
## Onde as galinhas se abrigam na chuva (pés): sob o toldo da Venda Sol.
const SHELTER: Array[Vector2] = [Vector2(352, 152), Vector2(382, 154), Vector2(414, 152)]
const SHELTER_SPEED := 34.0
const CHICKEN_LINES: Array[String] = ["Có, có, có! A galinha deu um pulo e saiu ciscando.", "Cocoricóóó! Ela não gostou do susto.",
		"A galinha te olhou de lado e continuou o passeio.", "Có-có! Quase que ela te bica!"]
const CART_Y := 205.0                             # pés do carrinho (a pista)
const CART_SPEED := 31.0
## O sorveteiro só passa depois das 13h (de manhã ninguém toma sorvete).
const CART_FROM_MINUTES := 13 * 60
const CART_FRAME_W := 68.0                        # largura de um quadro da folha do sorveteiro
const STREET_W := 768.0
const LIGHTS_AT := Vector2(0, 48)
## Os amigos no portão da casa (pés) e quando aparecem (minutos do jogo).
## Longe da porta de casa (x 136) e do cachorro (x 206), para a interação não competir com elas.
const KIDS_FEET := [Vector2(40, 157), Vector2(56, 158)]
const KIDS_FROM := 14 * 60 + 30
const KIDS_UNTIL := 16 * 60 + 30
const KIDS_STAY := 30.0

var dusk := 0.0
var lights_alpha := 0.0
var cart_active := false
var kids_present := false
var _insects: LampInsects
var _flicker_until := 0.0
var _next_flicker := 3.0

var _street: Street
var _weather: WeatherView
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _varal: Sprite2D
var _dog: Node2D
var _dog_sprite: Sprite2D
var _dog_bark_until := 0.0
var _dog_calm_at := 0.0
var _sweeper: Sprite2D
## A vizinha parou de varrer para conversar (pose de conversa com a vassoura).
var neighbor_talking := false
## A rotina da vizinha com a chuva (NeighborRoutine): varrendo → indo_varal → recolhendo (4 peças) →
## indo_casa → dentro → saindo → varrendo.
var routine := NeighborRoutine.new()
var neighbor_state: StringName:
	get:
		return routine.state
var _varal_rain: Sprite2D
var _sneakers: Sprite2D
const SWEEP_SOUND_EVERY := 2.6      # segundos entre as vassouradas ouvidas
const SWEEP_HEARING := 240.0        # até onde dá para ouvir (px)
var _next_sweep := 0.0
var _sweeper_talk: Interactable
var _sweeper_body: StaticBody2D
var _chickens: Array[Dictionary] = []
var chickens_sheltering := false
var _chicken_lines: LinePool
var _cart: Sprite2D
var _cart_talk: Interactable
var _vendor: VendorScreen
var _next_cart := 40.0
var _cart_bell := 0.0
var _lights: Sprite2D
var _lights_on := false
var _kids: Array[NpcActor] = []
var _kid_bubbles: Array[SpeechBubble] = []
var _kids_day := 0
var _kids_until := 0.0
var _kids_at := -1
var _kids_talk: Interactable

func _ready() -> void:
	_street = get_parent() as Street
	_rng.randomize()
	_populate.call_deferred()
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(_on_day_started)

func _on_day_started(_day: int) -> void:
	_lights_on = false
	_kids_at = _rng.randi_range(KIDS_FROM, KIDS_UNTIL)
	kids_present = false
	_set_kids(false)

# --- montagem ---

## Põe um nó na rua e o registra como cenário (some junto nos interiores e volta ao sair).
func _add(node: Node) -> void:
	_street.add_child(node)
	_street.scenery_nodes.append(node)

## Quadro animado ordenado por y: `top_left` é o canto de cima; `sort_y`, onde a base fica.
func _sprite(texture: Texture2D, frames: int, top_left: Vector2, sort_y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = Vector2(top_left.x, sort_y)
	s.offset = Vector2(0, top_left.y - sort_y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s

func _populate() -> void:
	_weather = _street.get_node_or_null("WeatherView") as WeatherView
	_kids_at = _rng.randi_range(KIDS_FROM, KIDS_UNTIL)
	_varal = _sprite(TEX_VARAL, 4, VARAL_AT, VARAL_AT.y + 34.0)
	_add(_varal)
	# o varal da chuva: cinco estados (cheio → vazio) escolhidos à mão conforme ela recolhe as peças
	_varal_rain = _sprite(TEX_VARAL_RAIN, 5, VARAL_AT, VARAL_AT.y + 34.0)
	_varal_rain.visible = false
	_add(_varal_rain)
	routine.piece_taken.connect(func(i: int): _varal_rain.frame = i + 1)
	routine.came_out.connect(_on_neighbor_out)
	# o tênis pendurado no fio entre a casa e a Venda Sol: só balança, sem colisão
	_sneakers = Sprite2D.new()
	_sneakers.texture = TEX_SNEAKERS
	_sneakers.hframes = 8
	_sneakers.centered = false
	_sneakers.position = SNEAKERS_AT
	_sneakers.z_index = 10
	_sneakers.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_add(_sneakers)
	# cachorro atrás do portão: as grades ficam por cima dele
	_dog = Node2D.new()
	_dog.name = "Cachorro"
	_dog.position = Vector2(0, DOG_SORT_Y)
	_dog_sprite = _sprite(TEX_DOG, 4, DOG_AT, 0.0)
	_dog_sprite.position = Vector2(DOG_AT.x, 0)
	_dog_sprite.offset = Vector2(0, DOG_AT.y - DOG_SORT_Y)
	_dog.add_child(_dog_sprite)
	for x in GATE_BARS:
		var bar := ColorRect.new()
		bar.color = GATE_COLOR
		bar.position = Vector2(x, 122.0 - DOG_SORT_Y)
		bar.size = Vector2(1, 20)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dog.add_child(bar)
	_add(_dog)
	_add_talk(&"cachorro", Vector2(206, 152), Vector2(26, 14), "Chamar o cachorro",
			PackedStringArray(["Au! Au!", "Ele conhece até o barulho da sua bicicleta."]))
	# vizinha varrendo a calçada (pés sólidos só em cima da faixa de passagem)
	_sweeper = _sprite(TEX_SWEEPER, 4, SWEEPER_FEET - Vector2(12, 40), SWEEPER_FEET.y)
	_add(_sweeper)
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = NpcActor.FEET_SIZE
	shape.shape = rect
	shape.position = Vector2(12, -NpcActor.FEET_SIZE.y / 2.0)
	body.add_child(shape)
	_sweeper.add_child(body)
	_sweeper_body = body
	_sweeper_talk = _add_talk(&"vizinha", SWEEPER_FEET + Vector2(0, -14), Vector2(36, 40), "Falar com a vizinha", PackedStringArray())
	# galinhas
	for i in CHICKEN_X.size():
		var c := _sprite(TEX_CHICKEN, 4, Vector2.ZERO, 0.0)
		_add(c)
		var talk: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		var chicken_data := InteractableData.new()
		chicken_data.id = StringName("galinha_%d" % i)
		chicken_data.prompt = "Chamar a galinha"
		chicken_data.visual_rect = Rect2()
		chicken_data.area_size = Vector2(20, 18)
		talk.position = Vector2(0, -8)
		c.add_child(talk)
		talk.setup(chicken_data)
		_chickens.append({"node": c, "y": lerpf(CHICKEN_TOP, CHICKEN_BOTTOM, float(i) / 3.0), "dir": 1.0,
				"peck_until": _rng.randf_range(1.0, 4.0), "x": CHICKEN_X[i], "scare_until": 0.0})
	# carrinho de picolé (começa fora da tela)
	_cart = _sprite(TEX_CART, 4, Vector2.ZERO, CART_Y)
	_cart.visible = false
	_add(_cart)
	# o sorveteiro vem junto com o carrinho: falar/comprar quando ele está perto
	_cart_talk = Street.INTERACTABLE_SCENE.instantiate()
	var cart_data := InteractableData.new()
	cart_data.id = &"sorveteiro"
	cart_data.prompt = "Falar com o sorveteiro"
	cart_data.visual_rect = Rect2()
	cart_data.area_size = Vector2(64, 36)
	_cart_talk.position = Vector2(34, -18)
	_cart.add_child(_cart_talk)
	_cart_talk.setup(cart_data)
	_cart_talk.monitorable = false
	_vendor = _street.get_node("VendorScreen") as VendorScreen
	# insetos voando em volta das lâmpadas dos postes
	_insects = LampInsects.new()
	_add(_insects)
	# luzes das casas e dos postes
	_lights = _sprite(TEX_LIGHTS, 4, LIGHTS_AT, 400.0)
	_lights.z_index = 3
	_lights.modulate.a = 0.0
	_add(_lights)
	# amigos no portão (aparecem uma vez por dia, à tarde)
	for feet in KIDS_FEET:
		var kid := NpcActor.new()
		kid.position = feet
		_add(kid)
		kid.setup(_kid_texture(_kids.size()), Vector2i(24, 32), SpriteDirection.DOWN)
		kid.visible = false
		for child in kid.get_children():
			if child is StaticBody2D:
				(child.get_child(0) as CollisionShape2D).disabled = true    # os amigos não bloqueiam a calçada
		var bubble := SpeechBubble.new()
		bubble.position = Vector2(0, -34)
		kid.add_child(bubble)
		_kids.append(kid)
		_kid_bubbles.append(bubble)
	_kids_talk = _add_talk(&"amigos", Vector2(48, 152), Vector2(44, 18), "Falar com os amigos", PackedStringArray())
	_kids_talk.monitorable = false

## Bia (esquerda) e Dudu (direita): a arte própria da turma (PR #66), não mais o visual do jogador.
const KID_SHEETS := ["res://assets/sprites/npcs/turma/npc_bia_idle.png", "res://assets/sprites/npcs/turma/npc_dudu_idle.png"]

func _kid_texture(index: int) -> Texture2D:
	return load(KID_SHEETS[index % KID_SHEETS.size()]) as Texture2D

func _add_talk(key: StringName, center: Vector2, size: Vector2, prompt: String, lines: PackedStringArray) -> Interactable:
	var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
	var data := InteractableData.new()
	data.id = key
	data.prompt = prompt
	data.lines = lines
	data.visual_rect = Rect2()
	data.area_size = size
	node.position = center
	_add(node)
	node.setup(data)
	return node

# --- a cada quadro ---

func _process(delta: float) -> void:
	if _cart == null:
		return
	if not GameClock.is_stopped():
		_t += delta
	var frame := int(_t * FPS)
	_varal.frame = frame % 4
	_sneakers.frame = int(_t * _sneakers_fps()) % 8
	_update_neighbor(delta)
	_update_dog(frame)
	_update_chickens(delta, frame)
	_update_cart(delta, frame)
	_update_dusk(frame)
	_update_kids()

func _update_dog(frame: int) -> void:
	var hop := absf(sin(_t * 12.0)) * 5.0 if _t < _dog_bark_until else 0.0
	_dog_sprite.frame = frame % 4
	_dog_sprite.offset.y = DOG_AT.y - DOG_SORT_Y - hop
	# reage a quem chega perto do portão
	var player := _street.player
	if _t >= _dog_calm_at and absf(player.global_position.x - 198.0) < 36.0 and player.global_position.y < 165.0 \
			and player.get_parent() == _street:
		bark()

## O cachorro late (pula por 1 s). `quiet` evita latir sem parar.
func bark() -> void:
	_dog_bark_until = _t + 1.0
	_dog_calm_at = _t + 5.0
	EventBus.sfx_requested.emit(&"sfx_latido")

func _update_chickens(delta: float, frame: int) -> void:
	if GameClock.is_stopped():
		return
	chickens_sheltering = GameState.weather.is_active()       # com chuva, as galinhas procuram abrigo
	for i in _chickens.size():
		var c: Dictionary = _chickens[i]
		var node: Sprite2D = c["node"]
		if chickens_sheltering:
			var target := SHELTER[i] - Vector2(0, 16)          # c["y"] é o topo; os pés ficam 16 abaixo
			var here := Vector2(c["x"], c["y"])
			var step := SHELTER_SPEED * delta
			var next := here.move_toward(target, step)
			c["x"] = next.x
			c["y"] = next.y
		elif _t >= float(c["peck_until"]):
			c["y"] += float(c["dir"]) * CHICKEN_SPEED * delta
			if c["y"] >= CHICKEN_BOTTOM or c["y"] <= CHICKEN_TOP:
				c["y"] = clampf(c["y"], CHICKEN_TOP, CHICKEN_BOTTOM)
				c["dir"] = -float(c["dir"])
				c["peck_until"] = _t + _rng.randf_range(3.0, 7.0)    # ciscando um pouco antes de atravessar
			elif _rng.randf() < 0.002:
				c["peck_until"] = _t + _rng.randf_range(1.5, 3.0)     # pára para ciscar no meio do caminho
		node.frame = (frame + i) % 4
		node.position = Vector2(c["x"], c["y"] + 16.0)
		var hop := absf(sin(_t * 14.0)) * 4.0 if _t < float(c["scare_until"]) else 0.0
		node.offset = Vector2(0, -16 - hop)

## Onde estão os pés da galinha `index` (os pintinhos vão atrás da primeira).
func hen_feet(index: int) -> Vector2:
	if index < 0 or index >= _chickens.size():
		return Vector2.ZERO
	return (_chickens[index]["node"] as Sprite2D).position

## Mexeu com uma galinha: ela pula, cacareja e segue a vida (falas que não repetem em seguida).
func _chicken_react(index: int) -> void:
	_chickens[index]["scare_until"] = _t + 1.2
	EventBus.sfx_requested.emit(&"sfx_galinha")
	if _chicken_lines == null:
		_chicken_lines = LinePool.new(CHICKEN_LINES, _rng)
	EventBus.dialog_requested.emit(PackedStringArray([_chicken_lines.next()]))

func _update_cart(delta: float, frame: int) -> void:
	if GameClock.is_stopped():
		return
	if not cart_active:
		if _t >= _next_cart and not GameState.weather.is_active() and GameClock.model.minutes >= CART_FROM_MINUTES:
			cart_active = true
			_cart.visible = true
			_cart.position.x = -CART_FRAME_W
			_cart_talk.monitorable = true
			_cart_bell = 0.0
		return
	_cart.position.x += CART_SPEED * delta
	_cart.offset = Vector2(0, -40)
	_cart.frame = frame % 4
	_cart_bell -= delta
	if _cart_bell <= 0.0:
		_cart_bell = 6.0
		EventBus.sfx_requested.emit(&"sfx_sininho_picole")
	if _cart.position.x > STREET_W + CART_FRAME_W:
		cart_active = false
		_cart.visible = false
		_cart_talk.monitorable = false
		_next_cart = _t + _rng.randf_range(60.0, 120.0)

func _update_dusk(frame: int) -> void:
	dusk = DuskModel.progress(GameClock.model.minutes)
	lights_alpha = DuskModel.lights(dusk)
	_lights.modulate.a = lights_alpha * _flicker()
	if _insects != null:
		_insects.visible = lights_alpha > 0.3
	_lights.frame = frame % 4
	if _weather != null:
		_weather.extra_tint = DuskModel.tint(dusk)
	if lights_alpha > 0.0 and not _lights_on:
		_lights_on = true
		EventBus.sfx_requested.emit(&"sfx_poste_acende")

func _update_kids() -> void:
	if kids_present and GameState.summons.active:
		for b in _kid_bubbles:
			if b.is_showing():
				b.hide_now()          # o recado da mãe tem prioridade: o convite flutuante espera
	var minutes := int(GameClock.model.minutes)
	if not kids_present and _kids_day != GameState.day and _kids_at >= 0 and minutes >= _kids_at \
			and minutes < KIDS_UNTIL + 30 and not GameState.weather.is_active():
		_kids_day = GameState.day
		kids_present = true
		_kids_until = _t + KIDS_STAY
		_set_kids(true)
		if not GameState.summons.active:
			_kid_bubbles[0].say("Ô de casa!", 3.5)
			_kid_bubbles[1].say("Bora brincar?", 3.5)
	elif kids_present and _t >= _kids_until:
		kids_present = false
		_set_kids(false)

func _set_kids(on: bool) -> void:
	GameState.friends_nearby = on
	for kid in _kids:
		kid.visible = on
	if _kids_talk != null:
		_kids_talk.set_deferred("monitorable", on)
	for b in _kid_bubbles:
		b.hide_now()

# --- conversa ---

func _on_interaction(id: StringName) -> void:
	match id:
		&"cachorro":
			bark()
		&"vizinha":
			_neighbor_talk()
		&"sorveteiro":
			_vendor.counter_title = ""
			_vendor.open()
		&"amigos":
			await _invite_to_play()
			var menu := _street.get_node("ChoiceMenu") as ChoiceMenu
			var pick := await menu.ask(["Brincar", "Trocar figurinhas", "Agora não"] as Array[String])
			if pick == 0:
				(_street.get_node("MinigameScreen") as MinigameScreen).open()
			elif pick == 1:
				var album := _street.get_node("AlbumScreen") as AlbumScreen
				album.open(0)
				album.trade()
		_:
			if String(id).begins_with("galinha_"):
				_chicken_react(int(String(id).substr(8)))

var _neighbor_turn := 0

## Bia e Dudu chamam para brincar (cada um com o seu retrato).
func _invite_to_play() -> void:
	var bia: Array[String] = ["\"Ô de casa! Bora brincar antes de escurecer?\"", "\"Duvido você ganhar de mim na amarelinha!\""]
	var dudu: Array[String] = ["\"Eu trouxe a bola! Bora pro campinho?\""]
	EventBus.dialog_requested.emit(DialogLine.speech_lines(bia, &"bia", &"alegre"))
	await EventBus.dialog_finished
	EventBus.dialog_requested.emit(DialogLine.speech_lines(dudu, &"dudu", &"alegre"))
	await EventBus.dialog_finished

func _neighbor_talk() -> void:
	var lines: Array[String] = []
	var mood: StringName = &"normal"
	if neighbor_state in [NeighborRoutine.TO_LINE, NeighborRoutine.GATHERING, NeighborRoutine.TO_HOME]:
		lines = ["\"Chuva! Vou recolher a roupa do varal!\""]
		mood = &"serio"
	elif GameState.condition.wet and GameState.weather.ground_wet():
		lines = ["\"Tá encharcado, hein! Vai se secar antes que a sua mãe veja.\""]
		mood = &"serio"
	elif GameState.mother_calls_today >= 3:
		lines = ["\"Sua mãe já chamou umas três vezes!\""]
		mood = &"serio"
	else:
		var pool := [[["\"Pisa aqui não, que eu acabei de varrer!\""], &"serio"],
				[["\"Esse calor, hein? Daqui a pouco vem chuva.\""], &"normal"],
				[["\"Manda lembrança pra sua mãe!\""], &"alegre"]]
		var turn: Array = pool[_neighbor_turn % pool.size()]
		lines.assign(turn[0])
		mood = turn[1]
		_neighbor_turn += 1
	_set_talking(true)
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"vizinha", mood))

## A vizinha e a chuva: ao começar a chover ela para de varrer, recolhe a roupa do varal e entra em
## casa; quando a chuva passa e o chão seca um pouco, volta a varrer (e as roupas voltam ao varal).
## O som da vassoura enquanto a vizinha varre e a criança está na rua, por perto.
func _sweep_sound() -> void:
	if neighbor_talking or _t < _next_sweep:
		return
	_next_sweep = _t + SWEEP_SOUND_EVERY
	var player := _street.player
	if player.get_parent() == _street and player.global_position.distance_to(SWEEPER_FEET) < SWEEP_HEARING:
		EventBus.sfx_requested.emit(&"sfx_vassoura")

## Os tênis balançam devagar na brisa e mais depressa com chuva ou vento.
func _sneakers_fps() -> float:
	var level := GameState.weather.intensity if GameState.weather != null else 0.0
	return lerpf(SNEAKERS_FPS_BREEZE, SNEAKERS_FPS_WIND, clampf(level, 0.0, 1.0))

func _update_neighbor(delta: float) -> void:
	if GameClock.is_stopped() or _sweeper == null:
		return
	var rain := GameState.weather.is_active()
	var dry := not rain and GameState.weather.wetness < 0.15
	var before := routine.state
	if routine.state == NeighborRoutine.SWEEPING:
		_sweep_sound()
	routine.tick(delta, rain, dry, neighbor_talking)
	if routine.state != before:
		_on_neighbor_state(before)
	_draw_neighbor()

## A mudança de estado da vizinha: o varal da chuva entra quando ela vai recolher; ela some ao entrar.
func _on_neighbor_state(before: StringName) -> void:
	var state := routine.state
	if before == NeighborRoutine.SWEEPING:
		_varal.visible = false
		_varal_rain.visible = true
		_varal_rain.frame = 0             # cheio, molhando
	_set_neighbor_solid(state == NeighborRoutine.SWEEPING)
	if state == NeighborRoutine.INSIDE:
		_sweeper.visible = false
		_sweeper_talk.set_deferred("monitorable", false)
	elif before == NeighborRoutine.INSIDE:
		_sweeper.visible = true

## Ela voltou para a calçada: o varal retoma o balanço, com as roupas, e a rotina normal recomeça.
func _on_neighbor_out() -> void:
	_varal_rain.visible = false
	_varal.visible = true

## Só varrendo ela tem os pés sólidos e dá para conversar; andando, ela passa sem obstáculo invisível.
func _set_neighbor_solid(solid: bool) -> void:
	if _sweeper_body != null:
		(_sweeper_body.get_child(0) as CollisionShape2D).set_deferred("disabled", not solid)
	if _sweeper_talk != null:
		_sweeper_talk.set_deferred("monitorable", solid)

## Pose e posição da vizinha conforme a rotina: varrer, andar sem vassoura ou recolher a peça.
func _draw_neighbor() -> void:
	if routine.state == NeighborRoutine.INSIDE:
		return
	if routine.state == NeighborRoutine.SWEEPING:
		if not neighbor_talking:
			_sweeper.texture = TEX_SWEEPER
			_sweeper.hframes = 4
			_sweeper.vframes = 1
			_sweeper.frame = int(_t * FPS) % 4
		_sweeper.position = Vector2(routine.pos.x - 12.0, routine.pos.y)
		_sweeper.offset = Vector2(0, -40)
		return
	_sweeper.position = Vector2(routine.pos.x - 12.0, routine.pos.y)
	_sweeper.offset = Vector2(0, -40)
	if routine.state == NeighborRoutine.GATHERING:
		_sweeper.texture = TEX_GATHER
		_sweeper.hframes = 32
		_sweeper.vframes = 1
		_sweeper.frame = routine.strip_frame()
	else:
		_sweeper.texture = TEX_WALK
		_sweeper.hframes = 4
		_sweeper.vframes = 4
		_sweeper.frame = routine.facing * 4 + int(routine.t * 8.0) % 4

## Para de varrer e usa a pose de conversa (vassoura na mão); ao fechar o diálogo volta a varrer.
func _set_talking(on: bool) -> void:
	neighbor_talking = on
	if _sweeper == null:
		return
	if on:
		_sweeper.texture = TEX_TALKING
		_sweeper.hframes = 1
		_sweeper.frame = 0
		if not EventBus.dialog_finished.is_connected(_on_neighbor_done):
			EventBus.dialog_finished.connect(_on_neighbor_done, CONNECT_ONE_SHOT)
	else:
		_sweeper.texture = TEX_SWEEPER
		_sweeper.hframes = 4

func _on_neighbor_done() -> void:
	_set_talking(false)

## O poste pisca de vez em quando: uma rajada curta em que a luz cai e volta (1.0 = luz firme).
func _flicker() -> float:
	if _t >= _next_flicker and _t >= _flicker_until:
		_flicker_until = _t + _rng.randf_range(0.25, 0.6)
		_next_flicker = _flicker_until + _rng.randf_range(4.0, 11.0)
	if _t < _flicker_until:
		return 0.35 if int(_t * 18.0) % 2 == 0 else 0.8
	return 1.0
