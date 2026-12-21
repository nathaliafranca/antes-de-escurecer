class_name PhoneController
extends Node
## O orelhão no jogo: abre a interface ao interagir, espalha os seis cartões pelo mapa (coleta única
## por local, guardada no save) e liga o achado à mochila (Inventory, item cartao_telefonico).
## O primeiro achado e o primeiro trote concluído vão para a lista de eventos do caderno.
## Pontos dos cartões: PROPOSTA (calçadas acessíveis, fora das rotas); a autora confirma no mapa.

const ICON: Texture2D = preload("res://assets/items/item_cartao_telefonico.png")
const ITEM := &"cartao_telefonico"
## Onde cada cartão fica (pés), na ordem de PhoneCards.NAMES. Todos longe da saída de casa (a criança
## começa sem cartão e precisa explorar o bairro).
const SPOTS: Array[Vector2] = [Vector2(330, 232), Vector2(480, 153), Vector2(570, 232),
		Vector2(690, 153), Vector2(705, 232), Vector2(430, 250)]

var screen: PhoneScreen
var pickups: Dictionary = {}      # índice do cartão → {sprite, area}

var _street: Street

func _ready() -> void:
	_street = get_parent() as Street
	screen = _street.get_node("PhoneScreen") as PhoneScreen
	EventBus.interaction_performed.connect(_on_interaction)
	_populate.call_deferred()

func _populate() -> void:
	for i in SPOTS.size():
		if GameState.phone.discovered[i]:
			continue
		var sprite := Sprite2D.new()
		sprite.texture = ICON
		sprite.centered = false
		sprite.offset = Vector2(-8, -14)
		sprite.position = SPOTS[i]
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_street.add_child(sprite)
		_street.scenery_nodes.append(sprite)
		var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		var data := InteractableData.new()
		data.id = StringName("cartao_%d" % i)
		data.prompt = "Pegar o cartão"
		data.visual_rect = Rect2()
		data.area_size = Vector2(20, 16)
		node.position = SPOTS[i] + Vector2(0, -6)
		_street.add_child(node)
		_street.scenery_nodes.append(node)
		node.setup(data)
		pickups[i] = {"sprite": sprite, "area": node}

func _on_interaction(id: StringName) -> void:
	if id == &"orelhao":
		screen.open()
		return
	var s := String(id)
	if s.begins_with("cartao_"):
		_collect(int(s.substr(7)))

## Pega o cartão `index`: vai para a mochila e para a coleção; só vale uma vez.
func _collect(index: int) -> void:
	var phone := GameState.phone
	if phone.discovered[index]:
		return
	# a mochila tem espaço? (o primeiro cartão ocupa um espaço; os outros empilham)
	if not GameState.inventory.add(ITEM):
		EventBus.dialog_requested.emit(PackedStringArray(["Seu bolso está cheio."]))
		return
	var first := not phone.has_any()
	phone.collect(index)
	if first:
		GameState.note_event(&"primeira_descoberta_cartao")     # para o caderno (ainda não integrado)
	_remove_pickup(index)
	EventBus.dialog_requested.emit(PackedStringArray([
		"Você achou um cartão telefônico: %s." % PhoneCards.NAMES[index],
		"Dá pra usar no orelhão." if first else "Mais um pro orelhão."]))

func _remove_pickup(index: int) -> void:
	var p: Dictionary = pickups.get(index, {})
	for key in ["sprite", "area"]:
		var node = p.get(key)
		if node != null and is_instance_valid(node):
			_street.scenery_nodes.erase(node)
			node.queue_free()
	pickups.erase(index)
