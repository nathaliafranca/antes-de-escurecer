class_name MangoController
extends Node
## As mangueiras do bairro: uma manga por árvore por dia (MangoHarvest). A manga recupera energia
## pela mochila (B). Ainda sem arte da manga e da árvore carregada (pedido ao Codex): a fruta usa
## um ícone provisório de cor.

var _street: Street
var _nodes: Dictionary = {}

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

func _on_interaction(id: StringName) -> void:
	if not MangoHarvest.TREES.has(id):
		return
	var m := GameState.mango
	var minutes := int(GameClock.model.minutes)
	if not m.is_ripe(id, minutes):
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

## O prompt mostra se a manga está madura ou verde (e se já foi colhida hoje).
func _process(_delta: float) -> void:
	var minutes := int(GameClock.model.minutes)
	for id in _nodes:
		var node: Interactable = _nodes[id]
		if not is_instance_valid(node):
			continue
		var m := GameState.mango
		if not m.is_ripe(id, minutes):
			node.data.prompt = "Olhar a manga (verde)"
		elif not m.can_harvest(id, GameState.day, minutes):
			node.data.prompt = "Olhar a mangueira"
		else:
			node.data.prompt = "Colher a manga (madura)"
