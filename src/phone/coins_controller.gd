class_name CoinsController
extends Node
## Poucas moedas espalhadas pelo bairro, em pontos interessantes (coleta única por local, no save).
## Acumulam na carteira da criança (em centavos). A de R$ 1,00 é a mais rara e a mais valiosa: uma só,
## num canto escondido. Locais e valores PROVISÓRIOS (a autora ajusta).

## {id, item, onde (pés)}: poucas e ESCONDIDAS (atrás do hibisco da esquina, da lixeira, de um arbusto, de um tronco e num
## canto do mapa). A moeda só aparece quando a criança chega perto; um brilho tímido denuncia a poucos passos.
const SPOTS: Array[Dictionary] = [
	{"id": &"moeda_hibisco", "item": &"moeda_10", "at": Vector2(31, 152)},
	{"id": &"moeda_lixeira", "item": &"moeda_10", "at": Vector2(210, 246)},
	{"id": &"moeda_arbusto", "item": &"moeda_50", "at": Vector2(346, 264)},
	{"id": &"moeda_tronco", "item": &"moeda_10", "at": Vector2(66, 264)},
	{"id": &"moeda_canto", "item": &"moeda_100", "at": Vector2(742, 362)},
]
## A moeda só fica visível a este alcance (px); o brilho aparece um pouco antes.
const SHOW_RANGE := 22.0
const GLINT_RANGE := 46.0
const TEX_GLINT: Texture2D = preload("res://assets/fx/fx_brilho_conserto.png")
const VALUES := {&"moeda_10": 10, &"moeda_50": 50, &"moeda_100": 100}

var pickups: Dictionary = {}      # id do local → {sprite, area, glint}
var _clock := 0.0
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
		sprite.visible = false
		_street.add_child(sprite)
		_street.scenery_nodes.append(sprite)
		var node: Interactable = Street.INTERACTABLE_SCENE.instantiate()
		var data := InteractableData.new()
		data.id = id
		data.prompt = "Pegar a moeda"
		data.visual_rect = Rect2()
		data.area_size = Vector2(12, 10)
		node.position = spot["at"] + Vector2(0, -5)
		_street.add_child(node)
		_street.scenery_nodes.append(node)
		node.setup(data)
		var glint := Sprite2D.new()
		glint.texture = TEX_GLINT
		glint.hframes = 4
		glint.centered = false
		glint.offset = Vector2(-8, -16)
		glint.position = spot["at"]
		glint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		glint.visible = false
		glint.modulate.a = 0.7
		_street.add_child(glint)
		_street.scenery_nodes.append(glint)
		pickups[id] = {"sprite": sprite, "area": node, "glint": glint}

func _process(delta: float) -> void:
	_clock += delta
	if pickups.is_empty() or _street == null or not is_instance_valid(_street.player):
		return
	var from := _street.player.global_position
	for id in pickups:
		var p: Dictionary = pickups[id]
		var at: Vector2 = _spot(id)["at"]
		var d := from.distance_to(at)
		(p["sprite"] as Sprite2D).visible = d <= SHOW_RANGE
		var glint: Sprite2D = p["glint"]
		glint.visible = d <= GLINT_RANGE and d > SHOW_RANGE
		glint.frame = int(_clock * 6.0) % 4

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
	for key in ["sprite", "area", "glint"]:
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
	if GameSettings.snack_animations:
		# a criança levanta a moeda; a conversa vem depois (o valor e o saldo já estão certos)
		await (_street.get_node("SnackAnimator") as SnackAnimator).play(&"moeda")
	EventBus.dialog_requested.emit(PackedStringArray(lines))
