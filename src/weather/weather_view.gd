class_name WeatherView
extends Node
## A chuva na rua (PR #28), só visual: chuva na tela (abaixo do HUD), céu fechado, enxurrada nas
## sarjetas, poças e reflexo da Venda Sol no chão molhado, goteiras nos beirais, respingos e os
## barquinhos de papel. Tudo reage ao WeatherModel (GameState.weather). Sem colisão: nada bloqueia
## portas nem rotas. Some nos interiores e volta igual (o modelo continua contando).
## Camadas: chuva em CanvasLayer (acima do mundo, abaixo do HUD); o resto no chão da rua.

const TEX_RAIN: Texture2D = preload("res://assets/fx/chuva/fx_chuva.png")
const TEX_RUNOFF: Texture2D = preload("res://assets/fx/chuva/fx_enxurrada.png")
const TEX_PUDDLE: Texture2D = preload("res://assets/fx/chuva/fx_poca.png")
const TEX_SPLASH: Texture2D = preload("res://assets/fx/chuva/fx_respingo.png")
const TEX_DRIP: Texture2D = preload("res://assets/fx/garoa/fx_goteira.png")
const TEX_REFLECTION: Texture2D = preload("res://assets/fx/garoa/fx_reflexo_venda.png")
const TEX_BOATS: Array[Texture2D] = [
	preload("res://assets/fx/garoa/fx_barquinho_1.png"),
	preload("res://assets/fx/garoa/fx_barquinho_2.png"),
	preload("res://assets/fx/garoa/fx_barquinho_3.png"),
]
const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

const SCREEN := Vector2(480, 270)
const FPS := 10.0
const COOL_TINT := Color(0.74, 0.82, 0.95)
const RAIN_MAX_ALPHA := 0.7
## Sarjetas (y do topo da faixa de 16 px): a de cima corre em y=160 e a de baixo, espelhada, em y=208.
const RUNOFF_Y := [160.0, 208.0]
const RUNOFF_X := Vector2(16, 752)
## Poças (canto de cima à esquerda), no chão, fora do asfalto e sem colisão.
const PUDDLES := [Vector2(60, 236), Vector2(230, 246), Vector2(330, 232), Vector2(470, 250), Vector2(610, 238), Vector2(700, 262)]
## Goteiras: base (x, y) sob os beirais das três casas.
const DRIPS := [Vector2(76, 147), Vector2(212, 147), Vector2(316, 147), Vector2(484, 147), Vector2(588, 147), Vector2(692, 147)]
const REFLECTION_AT := Vector2(280, 147)
const SPLASH_POOL := 24
const SPLASH_AREA := Rect2(16, 150, 736, 90)
const BOAT_LANE_Y := [170.0, 218.0]
const SARJETA_IDS := [&"sarjeta_cima", &"sarjeta_baixo"]
const PUDDLE_LINES: Array[String] = ["Splash! A água respingou pra todo lado.", "Plof! Os pés ficaram encharcados.", "Pulou na poça de novo. Que delícia!"]
const SARJETA_Y := [153.0, 227.0]

var model: WeatherModel
var boats := PaperBoats.new()
## Cor do entardecer (NeighborhoodController): se combina com o céu frio da chuva.
var extra_tint := Color.WHITE

var _street: Street
var _rain_layer: CanvasLayer
var _rain_rect: TextureRect
var _rain_atlas: AtlasTexture
var _tint: CanvasModulate
var _ground: Node2D
var _runoff: Array[TextureRect] = []
var _runoff_atlas: Array[AtlasTexture] = []
var _puddles: Array[Sprite2D] = []
var _reflection: Sprite2D
var _drips: Array[Sprite2D] = []
var _splashes: Array[Sprite2D] = []
var _boat_nodes: Array[Sprite2D] = []
var _spots: Array[Interactable] = []
var _puddle_spots: Array[Interactable] = []
var _puddle_lines: LinePool
var _splash_until := 0.0
var _clock := 0.0
## Relógio só da animação: a chuva continua caindo mesmo com o relógio do jogo parado (sentar, falar...).
var _vclock := 0.0
var _outdoors := true
var _last_runoff := true     # força a primeira aplicação (começa seca)
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_street = get_parent() as Street
	model = GameState.weather
	_rng.randomize()
	boats.max_boats = BALANCE.boats_max
	boats.speed = BALANCE.boat_speed
	_build()
	EventBus.area_changed.connect(_on_area_changed)
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): boats.clear())
	_apply()

# --- montagem ---

func _build() -> void:
	_rain_layer = CanvasLayer.new()
	_rain_layer.layer = 1                        # igual ao HUD, mas antes dele na árvore: fica abaixo
	_rain_atlas = AtlasTexture.new()
	_rain_atlas.atlas = TEX_RAIN
	_rain_rect = TextureRect.new()
	_rain_rect.texture = _rain_atlas
	_rain_rect.stretch_mode = TextureRect.STRETCH_TILE
	_rain_rect.size = SCREEN
	_rain_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rain_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rain_layer.add_child(_rain_rect)
	_tint = CanvasModulate.new()
	_ground = Node2D.new()
	_ground.name = "WeatherGround"
	_ground.z_index = 0                # depois do chão na árvore (e antes das entidades, que ordenam por y)
	for i in 2:
		var atlas := AtlasTexture.new()
		atlas.atlas = TEX_RUNOFF
		var strip := TextureRect.new()
		strip.texture = atlas
		strip.stretch_mode = TextureRect.STRETCH_TILE
		strip.position = Vector2(RUNOFF_X.x, RUNOFF_Y[i])
		strip.size = Vector2(RUNOFF_X.y - RUNOFF_X.x, 16)
		strip.flip_v = i == 1              # a de baixo é espelhada na vertical
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_ground.add_child(strip)
		_runoff.append(strip)
		_runoff_atlas.append(atlas)
	for p in PUDDLES:
		_puddles.append(_sprite(TEX_PUDDLE, 8, p, Vector2.ZERO))
	_reflection = _sprite(TEX_REFLECTION, 4, REFLECTION_AT, Vector2.ZERO)
	for i in SPLASH_POOL:
		_splashes.append(_sprite(TEX_SPLASH, 8, _random_spot(), Vector2.ZERO))
	var eaves := Node2D.new()          # as goteiras caem sobre a fachada, então ficam acima das entidades
	eaves.z_index = 1
	_ground.add_child(eaves)
	for d in DRIPS:
		var drip := _sprite(TEX_DRIP, 8, d - Vector2(4, 64), Vector2.ZERO)
		_ground.remove_child(drip)
		eaves.add_child(drip)
		_drips.append(drip)
	_attach.call_deferred()

func _sprite(texture: Texture2D, frames: int, pos: Vector2, offset: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = pos
	s.offset = offset
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.visible = false
	_ground.add_child(s)
	return s

func _random_spot() -> Vector2:
	return SPLASH_AREA.position + Vector2(_rng.randf() * SPLASH_AREA.size.x, _rng.randf() * SPLASH_AREA.size.y)

## Põe as camadas na rua (depois que a rua termina de montar): a chuva fica ANTES do HUD, então abaixo dele.
func _attach() -> void:
	_street.add_child(_ground)
	_street.add_child(_tint)
	_street.add_child(_rain_layer)
	var hud := _street.get_node_or_null("HUD")
	if hud != null:
		_street.move_child(_rain_layer, hud.get_index())
	_build_spots()

## Pontos "Colocar um barquinho" ao longo das duas sarjetas (só existem com a água correndo).
func _build_spots() -> void:
	for i in 2:
		var data := InteractableData.new()
		data.id = SARJETA_IDS[i]
		data.prompt = "Colocar um barquinho"
		data.visual_rect = Rect2()
		data.area_size = Vector2(RUNOFF_X.y - RUNOFF_X.x, 12)
		var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		node.position = Vector2((RUNOFF_X.x + RUNOFF_X.y) / 2.0, SARJETA_Y[i])
		_ground.add_child(node)       # no chão da rua (e não em Objects): some junto com o clima nos interiores
		node.setup(data)
		node.monitorable = false           # começa seca; _apply liga com a enxurrada
		_spots.append(node)
	# as poças: dá pra pular nelas quando o chão está molhado
	for i in PUDDLES.size():
		var pdata := InteractableData.new()
		pdata.id = StringName("poca_%d" % i)
		pdata.prompt = "Pular na poça"
		pdata.visual_rect = Rect2()
		pdata.area_size = Vector2(40, 14)
		var pnode: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		pnode.position = PUDDLES[i] + Vector2(24, 8)
		_ground.add_child(pnode)
		pnode.setup(pdata)
		pnode.monitorable = false
		_puddle_spots.append(pnode)
	_last_runoff = false
	_apply()

# --- estado → tela ---

## Janelas das salas (casa e quarto) com a chuva batendo no vidro e o céu fechado lá fora.
const WINDOWS := {&"casa": [Rect2(66, 7, 48, 28), Rect2(225, 7, 50, 28)], &"quarto": [Rect2(105, 8, 48, 38)]}
var _window_glass: Node2D

func _on_area_changed(area_id: StringName) -> void:
	_outdoors = area_id == AreaManager.STREET
	if _window_glass != null and is_instance_valid(_window_glass):
		_window_glass.queue_free()
	_window_glass = null
	if not _outdoors and WINDOWS.has(area_id):
		var interior := (_street.get_node("AreaManager") as AreaManager).interior
		if interior != null:
			_window_glass = _RainGlass.new()
			_window_glass.set("rects", WINDOWS[area_id])
			_window_glass.set("model", model)
			interior.entities.add_child(_window_glass)
	_apply()

func _apply() -> void:
	if _tint == null:
		return
	var k := model.intensity if _outdoors else 0.0
	# dentro de casa a luz também esfria um pouco com a chuva lá fora
	var shade := model.intensity * (1.0 if _outdoors else 0.5)
	_tint.color = Color.WHITE.lerp(COOL_TINT, shade) * (extra_tint if _outdoors else Color.WHITE)
	_rain_rect.modulate.a = k * RAIN_MAX_ALPHA
	_rain_layer.visible = _outdoors and model.is_active()
	_ground.visible = _outdoors
	var wet := model.wetness
	for p in _puddles:
		p.visible = wet > 0.0
		p.modulate.a = clampf(wet * 1.4, 0.0, 1.0)
	_reflection.visible = wet > 0.4
	_reflection.modulate.a = clampf(wet, 0.0, 1.0)
	for r in _runoff:
		r.visible = model.runoff_active()
	for d in _drips:
		d.visible = model.is_active()
	for s in _splashes:
		s.visible = model.is_active()
	var puddles_on := model.wetness >= 0.4 and _outdoors
	for pspot in _puddle_spots:
		if is_instance_valid(pspot) and pspot.monitorable != puddles_on:
			pspot.set_deferred("monitorable", puddles_on)
	var available := model.runoff_active() and _outdoors
	if available != _last_runoff:
		_last_runoff = available
		for spot in _spots:
			if is_instance_valid(spot):
				spot.set_deferred("monitorable", available)     # sarjeta seca (ou dentro de casa): nada para fazer

func is_rain_visible() -> bool:
	return _rain_layer != null and _rain_layer.visible

func _process(delta: float) -> void:
	if _tint == null:
		return
	var stopped := GameClock.is_stopped()
	_vclock += delta
	if not stopped:
		_clock += delta
		_expose(delta)
		var removed := boats.update(delta, model.runoff_active())
		if removed > 0 or boats.count() != _boat_nodes.size():
			_sync_boats()
	_apply()
	var frame := int(_vclock * FPS)
	_rain_atlas.region = Rect2((frame % 8) * 128, 0, 128, 128)
	for i in _runoff_atlas.size():
		var f := (frame + 3 * i) % 8
		_runoff_atlas[i].region = Rect2(f * 64, 0, 64, 16)
	for i in _puddles.size():
		_puddles[i].frame = (frame / 2 + i * 3) % 8
	_reflection.frame = int(_vclock * 5.0) % 4
	for i in _drips.size():
		_drips[i].frame = (frame + i * 2) % 8
	for i in _splashes.size():
		var f := (frame + i * 5) % 8
		if f == 0 and _splashes[i].frame != 0:
			_splashes[i].position = _random_spot()       # um respingo novo, em outro lugar
		_splashes[i].frame = f
	for i in _boat_nodes.size():
		_boat_nodes[i].frame = int(_vclock * 5.0 + i) % 4
		_boat_nodes[i].position.x = boats.boats[i]["x"]

## Na rua, debaixo de chuva, a roupa vai molhando; a condição é da criança e continua depois.
func _expose(delta: float) -> void:
	if _outdoors and model.intensity >= 0.3:
		GameState.condition.rain_exposure(delta, BALANCE.wet_after_rain_seconds)

# --- barquinhos ---

func _on_interaction(id: StringName) -> void:
	if String(id).begins_with("poca_"):
		_jump_in_puddle()
		return
	var lane := SARJETA_IDS.find(id)
	if lane < 0:
		return
	var player := _street.player
	if not model.runoff_active():
		EventBus.dialog_requested.emit(PackedStringArray(["A sarjeta está seca. Falta chover."]))
		return
	if boats.place(player.global_position.x, lane, model.runoff_active()):
		_sync_boats()
		EventBus.sfx_requested.emit(&"sfx_barquinho_agua")
		EventBus.dialog_requested.emit(PackedStringArray(["Lá vai o barquinho, levado pela enxurrada!"]))
	else:
		EventBus.dialog_requested.emit(PackedStringArray(["Já tem barquinho demais na água. Espera um sair."]))

func _sync_boats() -> void:
	while _boat_nodes.size() > boats.count():
		_boat_nodes.pop_back().queue_free()
	while _boat_nodes.size() < boats.count():
		var s := Sprite2D.new()
		s.hframes = 4
		s.centered = false
		s.offset = Vector2(-12, -16)
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_ground.add_child(s)
		_boat_nodes.append(s)
	for i in _boat_nodes.size():
		var b: Dictionary = boats.boats[i]
		_boat_nodes[i].texture = TEX_BOATS[int(b["variant"])]
		_boat_nodes[i].position = Vector2(b["x"], BOAT_LANE_Y[int(b["lane"])])

func boat_count() -> int:
	return boats.count()

## Pular na poça: respinga, molha a criança (a mãe vai notar) e diverte sem repetir a fala.
func _jump_in_puddle() -> void:
	if not model.ground_wet():
		return
	GameState.condition.rain_exposure(1000.0, BALANCE.wet_after_rain_seconds)
	EventBus.sfx_requested.emit(&"sfx_poca")
	_splash_until = _clock + 0.8
	_animate_jump()
	if _puddle_lines == null:
		_puddle_lines = LinePool.new(PUDDLE_LINES, _rng)
	EventBus.dialog_requested.emit(PackedStringArray([_puddle_lines.next()]))

## A criança dá um pulinho (sobe e desce) e aparecem respingos nos pés por uns instantes.
func _animate_jump() -> void:
	var player := _street.player
	var splash := Sprite2D.new()
	splash.texture = TEX_SPLASH
	splash.hframes = 8
	splash.centered = false
	splash.offset = Vector2(-8, -6)
	splash.position = player.global_position
	splash.z_index = 5
	splash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_street.add_child(splash)
	var tween := create_tween()
	tween.tween_method(func(t: float): splash.frame = mini(int(t * 8.0), 7), 0.0, 1.0, 0.7)
	tween.tween_callback(splash.queue_free)
	var hop := create_tween()
	hop.tween_method(func(t: float): player.visual.position.y = -sin(t * PI) * 7.0, 0.0, 1.0, 0.35)
	hop.tween_callback(func(): player.visual.position.y = 0.0)

## O vidro da janela com chuva: céu cinza-azulado por cima do sol da arte e fiozinhos escorrendo.
class _RainGlass extends Node2D:
	var rects: Array = []
	var model: WeatherModel
	var _t := 0.0

	func _ready() -> void:
		z_index = 2

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	## As três faixas de vidro com chuva (PR #89: já incluem o fundo da janela; 8 quadros a 8/s). As
	## texturas ficam em constantes (referência forte), nunca carregadas dentro de _draw: era a causa do
	## quadrado branco quando o recurso ainda não estava pronto.
	const GLASS := {
		Vector2i(48, 28): preload("res://assets/fx/pracinha/fx_janela_48x28.png"),
		Vector2i(50, 28): preload("res://assets/fx/pracinha/fx_janela_50x28.png"),
		Vector2i(48, 38): preload("res://assets/fx/pracinha/fx_janela_48x38.png"),
	}

	func _draw() -> void:
		if model == null or model.intensity <= 0.05:
			return
		var frame := int(_t * 8.0) % 8
		for r in rects:
			var key := Vector2i(int(r.size.x), int(r.size.y))
			var tex: Texture2D = GLASS.get(key)
			if tex == null:
				continue                  # janela sem arte própria: não desenha nada (nunca um bloco sólido)
			draw_texture_rect_region(tex, r, Rect2(frame * key.x, 0, key.x, key.y), Color(1, 1, 1, clampf(model.intensity, 0.0, 1.0)))
