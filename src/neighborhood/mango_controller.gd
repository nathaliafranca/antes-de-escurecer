class_name MangoController
extends Node
## As mangueiras do bairro: uma manga por árvore por dia (MangoHarvest). A copa de cada mangueira mostra
## o estado com a arte do PR #84: verde, madura ou vazia (também depois da colheita do dia). Colher uma
## manga madura toca o gesto: a criança de frente para a árvore dá um pulinho, estica o braço, os galhos
## balançam e a manga cai na mão; só no fim a fruta vai para a mochila e a colheita é registrada (uma
## vez só). A criança mantém gênero, cabelo, roupa e tom de pele (o braço é pintado com o tom dela).

const TEX_CANOPY := {
	&"madura": preload("res://assets/fx/varal/fx_copa_madura.png"),
	&"verde": preload("res://assets/fx/varal/fx_copa_verde.png"),
	&"vazia": preload("res://assets/fx/varal/fx_copa_vazia.png"),
}
const TEX_BRANCHES: Texture2D = preload("res://assets/fx/varal/fx_galhos.png")           # 6 quadros de 36×48
const TEX_ARM: Texture2D = preload("res://assets/fx/varal/fx_braco_colher.png")         # 6 quadros de 24×32 (só o braço)
const TEX_FALLING: Texture2D = preload("res://assets/fx/varal/fx_manga_caindo.png")     # 6 quadros de 24×32
const FRAMES := 6
const FPS := 9.0
## Quanto a criança (e as duas camadas) sobe em cada quadro, em px.
const JUMP: Array[int] = [0, 2, 5, 3, 1, 0]
const SFX_FRAME := 4                              # no quadro em que a manga cai na mão
const SKIN_KEY := Color("EFA979")
const SKIN_LIGHT_KEY := Color("FFCCA0")

var _street: Street
var _nodes: Dictionary = {}
var _crowns: Dictionary = {}             # id da árvore → sprite da copa (do cenário)
var _token := 0
## Há uma colheita acontecendo (bloqueia repetir o gesto).
var harvesting := false
var _arm_cache: Dictionary = {}

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): _abort())
	_populate.call_deferred()

func _populate() -> void:
	for i in MangoHarvest.TREES.size():
		var id: StringName = MangoHarvest.TREES.keys()[i]
		var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		var data := InteractableData.new()
		data.id = id
		data.prompt = "Colher uma manga"
		data.visual_rect = Rect2()
		data.area_size = Vector2(30, 18)
		node.position = MangoHarvest.TREES[id] + Vector2(0, -6)
		_street.add_child(node)
		_street.scenery_nodes.append(node)
		node.setup(data)
		_nodes[id] = node
		# a copa da mangueira (cenário "overhead", mesma base): a arte nova troca a copa com frutas pintadas
		_crowns[id] = _street.find_child("veg_arvore_grande_%d_copa" % i, true, false)

## A copa pelo estado da árvore: madura, verde ou vazia (sem fruta ou já colhida hoje).
func canopy_for(id: StringName) -> StringName:
	var m := GameState.mango
	var minutes := int(GameClock.model.minutes)
	var st := m.state(id, GameState.day, minutes)
	if st == MangoHarvest.STATE_EMPTY:
		return &"vazia"
	if st == MangoHarvest.STATE_GREEN:
		return &"verde"
	return &"madura" if m.can_harvest(id, GameState.day, minutes) else &"vazia"

func crown(id: StringName) -> Sprite2D:
	return _crowns.get(id) as Sprite2D

# --- colher ---

func _on_interaction(id: StringName) -> void:
	if not MangoHarvest.TREES.has(id) or harvesting:
		return
	var m := GameState.mango
	var minutes := int(GameClock.model.minutes)
	var st := m.state(id, GameState.day, minutes)
	if st == MangoHarvest.STATE_EMPTY:
		EventBus.dialog_requested.emit(PackedStringArray(["Essa mangueira tá sem fruta por uns dias. Quem sabe as outras?"]))
		return
	if st == MangoHarvest.STATE_GREEN:
		EventBus.dialog_requested.emit(PackedStringArray(["A manga ainda tá verde. Só dá pra colher madura: volta mais tarde."]))
		return
	if not m.can_harvest(id, GameState.day, minutes):
		EventBus.dialog_requested.emit(PackedStringArray(["Essa mangueira já deu a manga de hoje. Amanhã tem mais."]))
		return
	if not GameState.inventory.can_fit({&"manga": 1}, {}):
		EventBus.dialog_requested.emit(PackedStringArray(["Sua mochila está cheia."]))
		return
	await _harvest(id)

## O gesto inteiro e, no fim, a recompensa (uma única vez).
func _harvest(id: StringName) -> void:
	harvesting = true
	_token += 1
	var token := _token
	var player := _street.player
	var base: Vector2 = player.global_position
	player.begin_cutscene()
	player.facing = Vector2.UP                         # de frente para a árvore (para cima)
	player.visual.set_pose(false, Vector2.UP)
	var crown_sprite := crown(id)
	var branches := _make_layer(TEX_BRANCHES, crown_sprite.position if crown_sprite != null else MangoHarvest.TREES[id], Vector2(-18, -48),
			StreetScenery.OVERHEAD_Z)
	if crown_sprite != null:
		crown_sprite.visible = false
	var arm := _make_layer(arm_texture(), base, Vector2(-12, -32), 20)
	var fruit := _make_layer(TEX_FALLING, base, Vector2(-12, -32), 20)
	var scale := maxf(GameSettings.cutscene_time_scale, 0.001)
	for f in FRAMES:
		if token != _token:
			return                                      # um dia novo no meio: tudo foi desfeito em _abort
		var dy := float(JUMP[f])
		for layer in [branches, arm, fruit]:
			layer.frame = f
		arm.position = base + Vector2(0, -dy)
		fruit.position = base + Vector2(0, -dy)
		player.visual.move_to(Vector2(0, -dy))
		if f == SFX_FRAME:
			EventBus.sfx_requested.emit(&"sfx_manga")
		await get_tree().create_timer(1.0 / FPS / scale).timeout
	if token != _token:
		return
	player.visual.move_to(Vector2.ZERO)
	for layer in [branches, arm, fruit]:
		layer.queue_free()
	player.end_cutscene()
	harvesting = false
	var m := GameState.mango
	var minutes := int(GameClock.model.minutes)
	# a recompensa: só depois do gesto e só se a manga ainda for colhível (uma por árvore por dia)
	if m.can_harvest(id, GameState.day, minutes) and GameState.inventory.add(&"manga"):
		m.harvest(id, GameState.day, minutes)
		GameState.save_progress()
		_refresh_canopy(id)
		EventBus.dialog_requested.emit(PackedStringArray(["Você colheu uma manga madura! Tá na mochila (B)."]))
	else:
		_refresh_canopy(id)

## Desfaz o gesto no meio (dia novo): a criança volta ao chão e as camadas somem.
func _abort() -> void:
	if not harvesting:
		return
	_token += 1
	harvesting = false
	var player := _street.player
	player.visual.move_to(Vector2.ZERO)
	player.end_cutscene()
	for n in _street.get_children():
		if n.has_meta(&"colheita"):
			n.queue_free()
	for id in _crowns:
		var c := crown(id)
		if c != null:
			c.visible = true

func _make_layer(texture: Texture2D, at: Vector2, offset: Vector2, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = FRAMES
	s.centered = false
	s.offset = offset
	s.position = at
	s.z_index = z
	s.set_meta(&"colheita", true)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_street.add_child(s)
	return s

## A faixa do braço com o tom de pele da criança escolhida (EFA979 e FFCCA0 viram a rampa dela).
func arm_texture() -> Texture2D:
	var look := GameState.look
	var key := "%d" % look.skin
	if _arm_cache.has(key):
		return _arm_cache[key]
	var img: Image = TEX_ARM.get_image().duplicate()      # cópia: get_image() devolve a imagem em cache
	img.convert(Image.FORMAT_RGBA8)
	var ramp := look.skin_ramp()
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a == 0.0:
				continue
			if p.is_equal_approx(SKIN_KEY):
				img.set_pixel(x, y, Color(ramp[1], 1.0))
			elif p.is_equal_approx(SKIN_LIGHT_KEY):
				img.set_pixel(x, y, Color(ramp[0], 1.0))
	_arm_cache[key] = ImageTexture.create_from_image(img)
	return _arm_cache[key]

func _refresh_canopy(id: StringName) -> void:
	var c := crown(id)
	if c != null:
		c.visible = true
		c.texture = TEX_CANOPY[canopy_for(id)]

## O prompt e a copa mostram o estado da árvore: madura, verde, sem fruta ou já colhida hoje.
func _process(_delta: float) -> void:
	var minutes := int(GameClock.model.minutes)
	var m := GameState.mango
	for id in _nodes:
		var node: Interactable = _nodes[id]
		if not is_instance_valid(node):
			continue
		var st := m.state(id, GameState.day, minutes)
		var picked := not m.can_harvest(id, GameState.day, minutes) and st == MangoHarvest.STATE_RIPE
		match st:
			MangoHarvest.STATE_EMPTY:
				node.data.prompt = "Olhar a mangueira (sem fruta)"
			MangoHarvest.STATE_GREEN:
				node.data.prompt = "Olhar a manga (verde)"
			_:
				node.data.prompt = "Olhar a mangueira" if picked else "Colher a manga (madura)"
		var c := crown(id)
		if c != null and not harvesting:
			c.texture = TEX_CANOPY[canopy_for(id)]
