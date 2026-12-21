class_name CoinsController
extends Node
## Poucas moedas espalhadas pelo bairro, em pontos interessantes (coleta única por local, no save).
## Acumulam na carteira da criança (em centavos). A de R$ 1,00 é a mais rara e a mais valiosa: uma só,
## num canto escondido. Locais e valores PROVISÓRIOS (a autora ajusta).

## {id, item, onde (pés)}: perto da cadeira, do orelhão, da bola, da bicicleta, do varal e no canto escondido.
const SPOTS: Array[Dictionary] = [
	{"id": &"moeda_cadeira", "item": &"moeda_10", "at": Vector2(104, 160)},
	{"id": &"moeda_orelhao", "item": &"moeda_10", "at": Vector2(282, 160)},
	{"id": &"moeda_bola", "item": &"moeda_50", "at": Vector2(300, 274)},
	{"id": &"moeda_bicicleta", "item": &"moeda_10", "at": Vector2(520, 160)},
	{"id": &"moeda_varal", "item": &"moeda_50", "at": Vector2(420, 360)},
	{"id": &"moeda_canto", "item": &"moeda_100", "at": Vector2(742, 362)},
]
const VALUES := {&"moeda_10": 10, &"moeda_50": 50, &"moeda_100": 100}

var pickups: Dictionary = {}      # id do local → {sprite, area}
var _street: Street

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.interaction_performed.connect(_on_interaction)
	_populate.call_deferred()

func _populate() -> void:
	for spot in SPOTS:
		var id: StringName = spot["id"]
		if GameState.collectibles.is_taken(id):
			continue
		var sprite := Sprite2D.new()
		sprite.texture = ItemDB.find(spot["item"]).icon
		sprite.centered = false
		sprite.offset = Vector2(-8, -12)
		sprite.position = spot["at"]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_street.add_child(sprite)
		_street.scenery_nodes.append(sprite)
		var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		var data := InteractableData.new()
		data.id = id
		data.prompt = "Pegar a moeda"
		data.visual_rect = Rect2()
		data.area_size = Vector2(18, 14)
		node.position = spot["at"] + Vector2(0, -5)
		_street.add_child(node)
		_street.scenery_nodes.append(node)
		node.setup(data)
		pickups[id] = {"sprite": sprite, "area": node}

func _on_interaction(id: StringName) -> void:
	if not pickups.has(id):
		return
	_collect(id)

func _spot(id: StringName) -> Dictionary:
	for s in SPOTS:
		if s["id"] == id:
			return s
	return {}

## Pega a moeda do local: só uma vez; entra na carteira (a mochila precisa ter espaço).
func _collect(id: StringName) -> void:
	var spot := _spot(id)
	if spot.is_empty() or GameState.collectibles.is_taken(id):
		return
	var item: StringName = spot["item"]
	if not GameState.inventory.add(item):
		EventBus.dialog_requested.emit(PackedStringArray(["Sua mochila está cheia."]))
		return
	GameState.collectibles.take(id)
	var p: Dictionary = pickups.get(id, {})
	for key in ["sprite", "area"]:
		var node = p.get(key)
		if node != null and is_instance_valid(node):
			_street.scenery_nodes.erase(node)
			node.queue_free()
	pickups.erase(id)
	var value: int = VALUES[item]
	var lines: Array[String] = ["Você achou %s!" % Money.format(value),
			"Na carteira: %s." % Money.format(Money.wallet_value(GameState.inventory))]
	if item == &"moeda_100":
		lines.insert(1, "Uma moeda de um real! Essa é rara.")
		GameState.note_event(&"moeda_de_um_real")
	EventBus.dialog_requested.emit(PackedStringArray(lines))
