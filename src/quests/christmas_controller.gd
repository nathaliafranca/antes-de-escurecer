class_name ChristmasController
extends Node
## O Natal de 2005 dentro de casa (PR #90): a mãe pede a árvore, a caixa de enfeites fica em cima do guarda-roupa do
## quarto, a criança leva a caixa até a sala e monta a árvore no minigame (TreeDecorScreen); a árvore personalizada
## fica na sala, salva no progresso, e dá para redecorar sem repetir a recompensa. O pisca-pisca toca a música
## "Pisca de Dezembro" (só dentro de casa, e não com o rádio ligado). Depois a mãe pede as compras da ceia (a
## Venda Sol é com ChristmasShopScreen). Presentes aparecem aos poucos; o panetone fica na mesa fora das refeições.
## As regras estão em ChristmasState, ChristmasShopping e ChristmasProgress. Textos provisórios.

const TEX_TREE: Texture2D = preload("res://assets/fx/natal/fx_arvore_montagem.png")
const TEX_GARLAND: Texture2D = preload("res://assets/fx/natal/fx_festao.png")
const TEX_ORN: Texture2D = preload("res://assets/fx/natal/fx_enfeites.png")
const TEX_LIGHTS: Texture2D = preload("res://assets/fx/natal/fx_pisca_arvore.png")
const TEX_STAR: Texture2D = preload("res://assets/fx/natal/fx_estrela_topo.png")
const TEX_BOX: Texture2D = preload("res://assets/fx/natal/fx_caixa_natal.png")
const TEX_GIFTS: Texture2D = preload("res://assets/fx/natal/fx_presentes.png")
const TEX_PANETTONE: Texture2D = preload("res://assets/fx/natal/fx_panetone_mesa.png")
const MUSIC: AudioStreamWAV = preload("res://assets/audio/natal/pisca_de_dezembro.wav")
const MUSIC_DB := -17.0
const TREE_FEET := Vector2(161, 116)           # pés da árvore na sala (o protótipo: (129,28) de canto, 64×88)
const TREE_SIZE := Vector2(64, 88)
const BOX_FLOOR_AT := Vector2(8, 100)          # a caixa vazia no tapete da sala (canto superior esquerdo)
const BOX_FLOOR_SORT := 118.0
const GIFTS_AT := Vector2(126, 94)             # 68×26
const GIFTS_SORT := 121.0
const GIFT_REVEAL: Array[int] = [18, 31, 68]   # largura mostrada com 1, 2 e 3 presentes (da esquerda para a direita)
const PANETTONE_AT := Vector2(267, 97)
const PANETTONE_SORT := 134.6                  # logo depois da mesa xadrez (base 134)
const WARDROBE_BOX_AT := Vector2(190, -19)     # em cima do guarda-roupa (185,13): base da caixa em y 17
const WARDROBE_BOX_SORT := 14.0
const LIGHT_FPS := 4.0
const REWARD_ID := &"arvore_de_natal"
const SHOP_REWARD_ID := &"compras_da_ceia"

## O que a mãe quer falar de Natal agora (&"" = nada: segue o papo de sempre).
static func mother_topic() -> StringName:
	if GameState.morning.is_active() or GameState.night.active:
		return &""
	var tree := GameState.christmas
	var shop := GameState.christmas_shop
	match tree.quest:
		ChristmasState.NOT_ASKED:
			return &"pedir_arvore" if ChristmasProgress.tree_available(GameState.day, GameState.chore.state == ChoreQuest.REWARDED) else &""
		ChristmasState.DONE:
			match shop.state:
				ChristmasShopping.NOT_STARTED:
					return &"pedir_compras" if ChristmasProgress.shop_available(GameState.day, true) else &""
				ChristmasShopping.ASKED:
					return &"lembrar_compras"
				ChristmasShopping.PURCHASED:
					return &"receber_compras"
			return &""
	return &"lembrar_arvore"

static func takes_over(id: StringName) -> bool:
	return id == &"casa:mae" and mother_topic() != &""

var _street: Street
var _manager: AreaManager
var _menu: ChoiceMenu
var _audio: AudioDirector
var screen: TreeDecorScreen
var shop_screen: ChristmasShopScreen
var _area: StringName = &""
var _busy := false
var _token := 0
var _tree_node: Node2D
var _tree_light: Sprite2D
var _tree_sig := ""
var _room_box: Sprite2D
var _gifts: Sprite2D
var _panettone: Sprite2D
var _wardrobe_box: Sprite2D
var _music: AudioStreamPlayer
var _t := 0.0

func _ready() -> void:
	_street = get_parent() as Street
	_manager = _street.get_node("AreaManager") as AreaManager
	_menu = _street.get_node("ChoiceMenu") as ChoiceMenu
	_audio = _street.get_node_or_null("AudioDirector") as AudioDirector
	screen = TreeDecorScreen.new()
	screen.name = "TreeDecorScreen"
	shop_screen = ChristmasShopScreen.new()
	shop_screen.name = "ChristmasShopScreen"
	_street.add_child.call_deferred(screen)
	_street.add_child.call_deferred(shop_screen)
	_music = AudioStreamPlayer.new()
	_music.stream = SfxBank.looped(MUSIC)
	_music.volume_db = MUSIC_DB
	add_child(_music)
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.area_changed.connect(func(a): _area = a; _update_music())
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): _cancel(); _refresh())
	GameState.christmas.changed.connect(_refresh)
	GameState.christmas_shop.changed.connect(_refresh)

func _exit_tree() -> void:
	if _audio != null and is_instance_valid(_audio):
		_audio.external_duck = false

func _cancel() -> void:
	_token += 1
	_busy = false

# --- as salas ---

func _on_area_entered(area_id: StringName) -> void:
	_area = area_id
	_tree_node = null
	_tree_light = null
	_tree_sig = ""
	_room_box = null
	_gifts = null
	_panettone = null
	_wardrobe_box = null
	if area_id == &"casa":
		_build_living_room()
	elif area_id == &"quarto":
		_build_bedroom()
	_refresh()
	_update_music()

func _interior() -> Interior:
	return _manager.interior

func _build_living_room() -> void:
	var e := _interior().entities
	_room_box = _flat(TEX_BOX, 3, BOX_FLOOR_AT, BOX_FLOOR_SORT)
	_room_box.name = "caixa_natal_vazia"
	e.add_child(_room_box)
	_gifts = Sprite2D.new()
	_gifts.name = "presentes_natal"
	_gifts.texture = TEX_GIFTS
	_gifts.centered = false
	_gifts.region_enabled = true
	_gifts.position = Vector2(GIFTS_AT.x, GIFTS_SORT)
	_gifts.offset = Vector2(0, GIFTS_AT.y - GIFTS_SORT)
	_gifts.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	e.add_child(_gifts)
	_panettone = Sprite2D.new()
	_panettone.name = "panetone_mesa"
	_panettone.texture = TEX_PANETTONE
	_panettone.centered = false
	_panettone.position = Vector2(PANETTONE_AT.x, PANETTONE_SORT)
	_panettone.offset = Vector2(0, PANETTONE_AT.y - PANETTONE_SORT)
	_panettone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	e.add_child(_panettone)

func _build_bedroom() -> void:
	_wardrobe_box = _flat(TEX_BOX, 3, WARDROBE_BOX_AT, WARDROBE_BOX_SORT)
	_wardrobe_box.name = "caixa_natal_armario"
	_wardrobe_box.frame = 0
	_interior().entities.add_child(_wardrobe_box)

## Uma folha de `frames` quadros (48×36): o canto superior esquerdo em `top_left`, ordenada por `sort_y`.
func _flat(texture: Texture2D, frames: int, top_left: Vector2, sort_y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = Vector2(top_left.x, sort_y)
	s.offset = Vector2(0, top_left.y - sort_y)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s

## Põe a sala em dia com o estado: árvore, caixa vazia, presentes, panetone, caixa do armário e o ponto de interação.
func _refresh() -> void:
	var tree := GameState.christmas
	if _area == &"quarto" and _wardrobe_box != null and is_instance_valid(_wardrobe_box):
		_wardrobe_box.visible = tree.quest == ChristmasState.ASKED
	if _area == &"casa" and _room_box != null and is_instance_valid(_room_box):
		_room_box.frame = 2
		_room_box.visible = tree.quest == ChristmasState.IN_ROOM or tree.quest == ChristmasState.DONE
		var seen := ChristmasProgress.presents_visible(GameState.day, tree.quest == ChristmasState.DONE, tree.done_day)
		_gifts.visible = seen > 0
		if seen > 0:
			_gifts.region_rect = Rect2(0, 0, GIFT_REVEAL[seen - 1], 26)
		_panettone.visible = ChristmasProgress.street_decorated(GameState.day) and not GameState.morning.is_active() and not GameState.night.active
		_rebuild_tree()
	_update_music()

func gifts_visible_count() -> int:
	return ChristmasProgress.presents_visible(GameState.day, GameState.christmas.quest == ChristmasState.DONE, GameState.christmas.done_day)

func tree_node() -> Node2D:
	return _tree_node

func _rebuild_tree() -> void:
	var tree := GameState.christmas
	var show := tree.quest == ChristmasState.IN_ROOM or tree.quest == ChristmasState.DONE
	var sig := "" if not show else JSON.stringify([tree.stage, tree.ornaments, tree.topper, tree.garland])
	if sig == _tree_sig and (_tree_node != null) == show:
		return
	_tree_sig = sig
	var interior := _interior()
	if _tree_node != null and is_instance_valid(_tree_node):
		_tree_node.get_parent().remove_child(_tree_node)
		_tree_node.free()
	_tree_node = null
	_tree_light = null
	_clear_tree_interaction()
	if not show and not (tree.quest == ChristmasState.HAS_BOX):
		return
	if show:
		_tree_node = Node2D.new()
		_tree_node.name = "arvore_natal"
		_tree_node.position = TREE_FEET
		var base := _flat(TEX_TREE, 3, -Vector2(TREE_SIZE.x / 2.0, TREE_SIZE.y), 0.0)
		base.frame = tree.stage
		_tree_node.add_child(base)
		if tree.stage >= ChristmasState.STAGE_MAX:
			if tree.garland:
				_tree_node.add_child(_flat(TEX_GARLAND, 1, -Vector2(TREE_SIZE.x / 2.0, TREE_SIZE.y), 0.0))
			for o in tree.ornaments:
				var s := Sprite2D.new()
				s.texture = TEX_ORN
				s.centered = false
				s.region_enabled = true
				s.region_rect = Rect2(12 * int(o[2]), 0, 12, 12)
				s.position = Vector2(o[0] - 6 - TREE_SIZE.x / 2.0, o[1] - 6 - TREE_SIZE.y)
				s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				_tree_node.add_child(s)
			_tree_light = _flat(TEX_LIGHTS, 9, -Vector2(TREE_SIZE.x / 2.0, TREE_SIZE.y), 0.0)
			_tree_node.add_child(_tree_light)
			if tree.topper:
				var star := Sprite2D.new()
				star.texture = TEX_STAR
				star.centered = false
				star.position = Vector2(23 - TREE_SIZE.x / 2.0, -TREE_SIZE.y)
				star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				_tree_node.add_child(star)
		_tree_node.add_child(_foot_body())
		interior.entities.add_child(_tree_node)
	var action := interior.add_interaction(&"arvore", Rect2(TREE_FEET.x - 26, TREE_FEET.y + 2, 52, 14),
			"Montar a árvore" if tree.quest != ChristmasState.DONE else "Árvore de Natal")
	action.name = "casa_arvore"

## Colisão só no pé da árvore (a copa não bloqueia a circulação).
func _foot_body() -> StaticBody2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = Vector2(18, 6)
	shape.shape = box
	shape.position = Vector2(0, -3)
	body.add_child(shape)
	return body

func _clear_tree_interaction() -> void:
	var node := _interior().objects.get_node_or_null("casa_arvore")
	if node != null:
		node.get_parent().remove_child(node)
		node.free()

func _process(delta: float) -> void:
	if not GameClock.is_stopped():
		_t += delta
	if music_wanted() != is_music_playing():
		_update_music()          # o rádio ligou ou desligou, o dia acabou...
	if _tree_light != null and is_instance_valid(_tree_light):
		_tree_light.frame = TreeDecorScreen.light_frame(GameState.christmas.light, _t)

# --- música do pisca-pisca ---

func music_wanted() -> bool:
	var tree := GameState.christmas
	return _area == &"casa" and tree.stage >= ChristmasState.STAGE_MAX and tree.light > 0 and tree.quest in [ChristmasState.IN_ROOM, ChristmasState.DONE] \
			and not GameState.house.radio_on and not GameClock.day_over

func _update_music() -> void:
	if _music == null:
		return
	var want := music_wanted()
	if want and not _music.playing:
		_music.play()
	elif not want and _music.playing:
		_music.stop()
	if _audio != null and is_instance_valid(_audio):
		_audio.external_duck = want

func is_music_playing() -> bool:
	return _music != null and _music.playing

# --- interações ---

func _on_interaction(id: StringName) -> void:
	if _busy:
		return
	match id:
		&"casa:mae":
			if takes_over(id):
				_talk_to_mother()
		&"casa:arvore":
			_use_tree()
		&"mercearia:vendeiro", &"mercearia:mercearia":
			if shop_turn():
				_shop_with_seu_ze()

func say_mother(lines: Array, mood: StringName = &"normal") -> void:
	EventBus.dialog_requested.emit(DialogLine.speech_lines(lines, &"mae", mood))

func _talk_to_mother() -> void:
	var tree := GameState.christmas
	var shop := GameState.christmas_shop
	match mother_topic():
		&"pedir_arvore":
			tree.ask()
			GameState.save_progress()
			say_mother(["\"Meu bem, o Natal tá chegando e a árvore ainda tá guardada!\"",
					"\"Sobe no quarto e pega a caixa de enfeites que tá em cima do guarda-roupa.\"",
					"\"Depois traz pra sala que a gente monta junto!\""], &"alegre")
		&"lembrar_arvore":
			match tree.quest:
				ChristmasState.ASKED:
					say_mother(["\"A caixa de enfeites tá em cima do guarda-roupa, no seu quarto.\""])
				ChristmasState.HAS_BOX:
					say_mother(["\"Pode deixar a caixa aqui na sala, perto do tapete, e montar a árvore.\""])
				_:
					say_mother(["\"A caixa já tá aqui! Monta a árvore, filho, do jeito que você quiser.\""], &"alegre")
		&"pedir_compras":
			_ask_shopping()
		&"lembrar_compras":
			say_mother(["\"A lista da ceia tá com você, meu bem. A Venda Sol tem tudo; é só ler com o L.\"",
					"\"E o troco é meu, hein!\""])
		&"receber_compras":
			_deliver_shopping()

# --- a caixa e a árvore ---

## O guarda-roupa do quarto chama isto: pega a caixa de enfeites de cima dele.
func take_box() -> bool:
	var tree := GameState.christmas
	if tree.quest != ChristmasState.ASKED:
		return false
	if not GameState.inventory.can_fit({&"caixa_natal": 1}, {}):
		EventBus.dialog_requested.emit(PackedStringArray(["O bolso está cheio. Esvazie um pouco e volte para pegar a caixa."]))
		return false
	GameState.inventory.add(&"caixa_natal")
	tree.take_box()
	GameState.save_progress()
	EventBus.sfx_requested.emit(&"sfx_armario")
	EventBus.dialog_requested.emit(PackedStringArray(["Você pegou a caixa de enfeites. Agora é só levar até a sala."]))
	return true

func _use_tree() -> void:
	var tree := GameState.christmas
	if _area != &"casa":
		return
	if tree.quest == ChristmasState.HAS_BOX:
		GameState.inventory.remove(&"caixa_natal")
		tree.leave_box()
		GameState.save_progress()
		EventBus.dialog_requested.emit(PackedStringArray(["Deixei a caixa aqui, no tapete.", "Hora de montar a árvore!"]))
		_busy = true
		await EventBus.dialog_finished
		_busy = false
		open_decorator()
		return
	if not tree.can_decorate():
		return
	_busy = true
	var token := _token
	var options: Array[String] = ["Decorar a árvore"]
	if tree.stage >= ChristmasState.STAGE_MAX:
		options.append("Pisca-pisca: %s (trocar)" % ChristmasState.LIGHT_NAMES[tree.light])
	options.append("Deixar como está")
	var pick: int = await _menu.ask(options)
	if token != _token:
		return
	_busy = false
	if pick == 0:
		open_decorator()
	elif pick == 1 and tree.stage >= ChristmasState.STAGE_MAX and options.size() == 3:
		tree.cycle_light()
		GameState.save_progress()

func open_decorator() -> void:
	screen.open()
	if not screen.closed.is_connected(_on_decorator_closed):
		screen.closed.connect(_on_decorator_closed, CONNECT_ONE_SHOT)

func _on_decorator_closed(finished: bool) -> void:
	GameState.save_progress()
	if not finished:
		return
	var first := GameState.christmas.finish(GameState.day)
	GameState.save_progress()
	if not first:
		EventBus.dialog_requested.emit(PackedStringArray(["A árvore ficou ainda mais linda!"]))
		return
	_busy = true
	var token := _token
	var lines: Array[DialogLine] = []
	lines.append_array(DialogLine.speech_lines(["\"Que linda, meu bem! Ficou melhor que a da vizinha!\""], &"mae", &"alegre"))
	lines.append_array(DialogLine.speech_lines(["\"Liga o pisca-pisca! Em 2005 ninguém vive sem a música dele.\""], &"avo", &"alegre"))
	EventBus.dialog_requested.emit(lines)
	await EventBus.dialog_finished
	if token != _token:
		return
	EventBus.reward_requested.emit(_tree_reward())
	while token == _token:
		var closed: StringName = await EventBus.reward_closed
		if closed == REWARD_ID:
			break
	if token != _token:
		return
	GameState.note_event(&"natal_arvore")
	_busy = false

func _tree_reward() -> RewardData:
	var reward := RewardData.new()
	reward.id = REWARD_ID
	reward.card = true
	reward.title = "Missão concluída!"
	reward.message = "Árvore de Natal montada.\nLembrança e adesivo no caderno."
	reward.icons.append(ItemDB.find(&"caixa_natal").icon)
	return reward

# --- as compras da ceia ---

func _ask_shopping() -> void:
	var shop := GameState.christmas_shop
	if shop.ask(GameState.inventory):
		GameState.save_progress()
		say_mother(["\"Meu bem, vai na Venda Sol pra mim buscar as coisas da ceia?\"",
				"\"Toma a lista. O dinheiro é meu: R$ 10,00 pro Seu Zé, e o troco volta pra mim.\"",
				"\"Se não tiver a gelatina de morango, pode ser de uva.\"",
				"Você ganhou a lista da mãe. (Aperte L para ler.)"], &"alegre")
	else:
		say_mother(["\"Esvazia o bolso e volta aqui que eu te dou a lista da ceia.\""])

## O Seu Zé trata do balcão da ceia quando a lista da mãe está ativa e a compra da vó não está.
static func shop_turn() -> bool:
	return GameState.christmas_shop.state == ChristmasShopping.ASKED and GameState.shopping.state != ShoppingMission.ASKED

func _shop_with_seu_ze() -> void:
	_busy = true
	var token := _token
	EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"Ô, freguesia! A lista é da ceia da sua mãe? Deixa eu ver o que tenho.\""], &"vendeiro"))
	await EventBus.dialog_finished
	if token != _token:
		return
	shop_screen.open()
	var paid: bool = await shop_screen.closed
	if token != _token:
		return
	_busy = false
	GameState.save_progress()
	if paid:
		EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"Tá aqui a sacolinha, e o troco é de %s. Entrega pra sua mãe, viu?\"" % Money.format(GameState.christmas_shop.change_cents)], &"vendeiro", &"alegre"))
	else:
		EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"Pega com calma. Falta alguma coisa? Volta quando quiser, tá guardado.\""], &"vendeiro"))

func _deliver_shopping() -> void:
	var shop := GameState.christmas_shop
	var change := shop.change_cents
	var flavor := "uva" if shop.grape else "morango"
	if not shop.deliver(GameState.inventory):
		return
	GameState.save_progress()
	_busy = true
	var token := _token
	say_mother(["\"Trouxe tudo? Que bom, meu bem!\"", "\"E o troco de %s... certinho, devolvido pra minha carteira.\"" % Money.format(change),
			"\"Gelatina de %s pra ceia, então. Vai ficar uma delícia!\"" % flavor], &"alegre")
	await EventBus.dialog_finished
	if token != _token:
		return
	var reward := RewardData.new()
	reward.id = SHOP_REWARD_ID
	reward.card = true
	reward.title = "Missão concluída!"
	reward.message = "Compras da ceia entregues.\nTroco devolvido: %s" % Money.format(change)
	reward.icons.append(ItemDB.find(ChristmasShopping.BAG_ITEM).icon)
	reward.icons.append(ItemDB.find(ChristmasShopping.LIST_ITEM).icon)
	EventBus.reward_requested.emit(reward)
	while token == _token:
		var closed: StringName = await EventBus.reward_closed
		if closed == SHOP_REWARD_ID:
			break
	if token != _token:
		return
	GameState.note_event(&"natal_compras")
	_busy = false
