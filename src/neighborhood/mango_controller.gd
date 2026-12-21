class_name MangoController
extends Node
## As mangueiras do bairro: uma manga por árvore por dia (MangoHarvest). A manga recupera energia
## pela mochila (B). Ainda sem arte da manga e da árvore carregada (pedido ao Codex): a fruta usa
## um ícone provisório de cor.

var _street: Street
var _nodes: Dictionary = {}
var fruits: Dictionary = {}       # id da árvore → frutas na copa (verde, madura ou nenhuma)
const TEX_RIPE: Texture2D = preload("res://assets/items/item_manga.png")
const TEX_GREEN: Texture2D = preload("res://assets/items/item_manga_verde.png")

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.interaction_performed.connect(_on_interaction)
	_populate.call_deferred()

func _populate() -> void:
	for id in MangoHarvest.TREES:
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
		# duas frutinhas na copa: a cor mostra o estado (verde ou madura); sem fruta, somem
		var pair: Array[Sprite2D] = []
		for dx in [-9, 7]:
			var fruit := Sprite2D.new()
			fruit.position = MangoHarvest.TREES[id] + Vector2(dx, -40 + (4 if dx > 0 else 0))
			fruit.z_index = 11                       # acima da copa (cenário "overhead")
			fruit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_street.add_child(fruit)
			_street.scenery_nodes.append(fruit)
			pair.append(fruit)
		fruits[id] = pair

func _on_interaction(id: StringName) -> void:
	if not MangoHarvest.TREES.has(id):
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
	if not GameState.inventory.add(&"manga"):
		EventBus.dialog_requested.emit(PackedStringArray(["Sua mochila está cheia."]))
		return
	m.harvest(id, GameState.day, minutes)
	GameState.save_progress()
	EventBus.sfx_requested.emit(&"sfx_manga")
	EventBus.dialog_requested.emit(PackedStringArray(["Você colheu uma manga madura! Tá na mochila (B)."]))

## O prompt e as frutinhas mostram o estado da árvore: madura, verde, sem fruta ou já colhida hoje.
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
		for fruit in fruits.get(id, []):
			fruit.visible = st != MangoHarvest.STATE_EMPTY and not picked
			fruit.texture = TEX_GREEN if st == MangoHarvest.STATE_GREEN else TEX_RIPE
