class_name RoutineController
extends Node
## A rotina da casa ao longo do dia (com a arte que já existe): às 10h30 a mãe cozinha no fogão; às 12h30
## a vó vê a novela no sofá com a TV ligada; às 14h a vó tira uma soneca ("Zzz...") e às 15h30 toma o
## café da tarde na mesa. Fora desses horários cada uma fica no lugar de sempre. Entrar em casa aplica
## a rotina do horário e ela muda sozinha enquanto o tempo passa. As falas de cada situação trocam o
## rodízio de conversas. Horários e situações são propostas (a autora ajusta); poses novas (soneca
## deitada, mãe mexendo a panela) ficam para o Codex.

const COOKING := &"cozinhando"
const SOAP := &"novela"
const NAP := &"soneca"
const TEA := &"cafe_tarde"
## {id, quem, de (min), até (min)}
const SLOTS: Array[Dictionary] = [
	{"id": COOKING, "who": &"mae", "from": 630, "to": 750},
	{"id": SOAP, "who": &"avo", "from": 750, "to": 810},
	{"id": NAP, "who": &"avo", "from": 840, "to": 900},
	{"id": TEA, "who": &"avo", "from": 930, "to": 1020},
]
const STOVE := Vector2(292, 84)
const SOFA_SEAT := Vector2(92, 67)
const TABLE_SEAT := Vector2(241, 131)
## As poses animadas do Codex (PR #70): quatro quadros em uma linha, parada na rotina.
const TEX_COOK: Texture2D = preload("res://assets/sprites/npcs/rotinas/npc_mae_panela.png")       # 24×40, 4 quadros/s
const TEX_SOAP: Texture2D = preload("res://assets/sprites/npcs/rotinas/npc_avo_novela.png")       # 24×40, 2 quadros/s
const TEX_LYING: Texture2D = preload("res://assets/sprites/npcs/rotinas/npc_avo_soneca.png")      # 40×24, 2 quadros/s
const TEX_TEA: Texture2D = preload("res://assets/sprites/npcs/rotinas/npc_avo_xicara.png")        # 24×40, 2 quadros/s
const TEX_STEAM: Texture2D = preload("res://assets/fx/rotinas/fx_vapor_panela.png")               # 16×14, 4 quadros, 5/s
const TEX_FIRE: Texture2D = preload("res://assets/fx/rotinas/fx_panela_fogo.png")                 # 28×20, 4 quadros, 4/s
const FIRE_AT := Vector2(269, 28)
const STEAM_AT := Vector2(276, 20)
const POSE_FRAME := Vector2i(24, 40)
const NAP_FRAME := Vector2i(40, 24)
const SOFA_LYING := Vector2(86, 62)             # onde ficam a conversa e a colisão da soneca
## Na soneca a âncora vai para y 68 (na frente do sofá, que está em y 67) e o desenho sobe 6 px
## (deslocamento (-20,-30)): a imagem fica no mesmo lugar (topo em (66,38)) mas aparece SOBRE o sofá.
const SOFA_LYING_ANCHOR := Vector2(86, 68)
const NAP_VISUAL_OFFSET := Vector2(-20, -30)
const TV_SIDE := Vector2(64, 84)      # de pé ao lado do sofá, virada para a TV de tubo (à esquerda)
## Reação junto ao retrato (fx_reacoes), pela revisão do Codex: sono só no cochilo, música com o
## rádio ligado, carinho nos agradecimentos e nos cumprimentos (DialogLine/DailyGreetings).
const LINES := {
	COOKING: ["\"Tô no meio do almoço, meu bem. Daqui a pouco chamo!\"", "\"Cuidado, que a panela tá quente!\""],
	SOAP: ["\"Shhh, é a hora da novela!\"", "\"Ai, esse vilão... nem pra falar agora.\""],
	NAP: ["\"Zzz... hã? Ah, meu bem... deixa a vó só mais um cochilo.\""],
	TEA: ["\"Senta aí, toma um cafezinho com a vó.\"", "\"Esse bolo de fubá tá uma beleza.\""],
}

## A reação do retrato de `who` agora (vazia fora de uma rotina).
static func reaction_for(who: StringName, minutes: int) -> StringName:
	if slot_for(who, minutes) == NAP:
		return &"sono"
	if GameState.house != null and GameState.house.radio_on:
		return &"musica"
	return &""

## Em que situação `who` está neste horário (&"" = no lugar de sempre).
static func slot_for(who: StringName, minutes: int) -> StringName:
	for s in SLOTS:
		if s["who"] == who and minutes >= int(s["from"]) and minutes < int(s["to"]):
			return s["id"]
	return &""

var _street: Street
var _interior: Interior
var _inside := false
var _bubble: SpeechBubble
var _next_zzz := 0.0
var _clock := 0.0
const POT_SOUND_EVERY := 3.4        # segundos entre as mexidas na panela ouvidas
var _next_pot := 0.0
var _fx: Array[Sprite2D] = []          # fogo e vapor da panela (só enquanto a mãe cozinha)
var _applied: Dictionary = {}          # quem → situação aplicada agora
var _defaults: Dictionary = {}         # quem → {position, pools}
## As falas originais (guardadas uma vez; o rodízio é trocado por situação e restaurado ao sair).
static var _original: Dictionary = {}

func _ready() -> void:
	_street = get_parent() as Street
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.time_changed.connect(func(_m): _apply())

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id == &"casa"
	if _inside:
		_interior = (_street.get_node("AreaManager") as AreaManager).interior
		_applied.clear()
		_defaults.clear()
		for who in [&"mae", &"avo"]:
			var actor := _interior.npc(who)
			if actor != null:
				if not _original.has(who):
					_original[who] = InteriorTexts.pools(&"casa", who).duplicate(true)
				_defaults[who] = {"position": actor.position, "pools": _original[who]}
		_bubble = SpeechBubble.new()
		_bubble.position = Vector2(0, -40)
		_apply()
	else:
		_interior = null
		_restore_pools()

## Devolve o rodízio de falas original (ao sair de casa).
func _restore_pools() -> void:
	for who in _original:
		var pools := InteriorTexts.pools(&"casa", who)
		pools.clear()
		for p in _original[who]:
			pools.append(p)

func _apply() -> void:
	if not _inside or _interior == null or not is_instance_valid(_interior) or GameState.morning.is_active():
		return
	var minutes := int(GameClock.model.minutes)
	for who in [&"mae", &"avo"]:
		var slot := slot_for(who, minutes)
		if _applied.get(who, &"x") == slot:
			continue
		_applied[who] = slot
		_set_slot(who, slot)

func _set_slot(who: StringName, slot: StringName) -> void:
	var actor := _interior.npc(who)
	if actor == null:
		return
	var talk := _interior.objects.get_node_or_null("casa_%s" % who) as Node2D
	var home: Vector2 = _defaults[who]["position"]
	var where := home
	match slot:
		COOKING:
			where = STOVE
		SOAP:
			where = TV_SIDE
		NAP:
			where = SOFA_LYING_ANCHOR
		TEA:
			where = TABLE_SEAT
	actor.position = where
	actor.reset_body()
	if talk != null:
		talk.position = (SOFA_LYING if slot == NAP else where) + Vector2(0, -14)
	if slot == &"":
		actor.set_animation(NpcCatalog.breathe(who), NpcCatalog.walk(who))      # volta a respirar no lugar de sempre
		actor.reset_facing()
	elif slot == COOKING:
		actor.set_one_row(TEX_COOK, 4.0, POSE_FRAME)       # de costas, mexendo a panela
	elif slot == SOAP:
		actor.set_one_row(TEX_SOAP, 2.0, POSE_FRAME)       # de pé, virada para a TV
	elif slot == NAP:
		actor.set_one_row(TEX_LYING, 2.0, NAP_FRAME)       # deitada no sofá, respirando
		actor.set_visual_offset(NAP_VISUAL_OFFSET, SOFA_LYING - SOFA_LYING_ANCHOR)      # colisão no ponto de sempre
	else:
		actor.set_one_row(TEX_TEA, 2.0, POSE_FRAME)        # tomando café, de xícara na mão
	if who == &"mae":
		_set_pot_fx(slot == COOKING)
	# as falas da situação trocam o rodízio normal
	var pools := InteriorTexts.pools(&"casa", who)
	pools.clear()
	var source: Array = LINES[slot] if slot != &"" else _defaults[who]["pools"]
	for line in source:
		pools.append(line if line is Array else [line])
	# TV ligada na novela; soneca com "Zzz..." sobre a vó
	if slot == SOAP and not GameState.house.tv_is_on():
		GameState.house.tv_channel = 1
		GameState.house.changed.emit()
		EventBus.sfx_requested.emit(&"sfx_tv_canal")
	elif slot == NAP and GameState.house.tv_is_on():
		GameState.house.turn_tv_off()
	if _bubble != null and _bubble.get_parent() != null:
		_bubble.get_parent().remove_child(_bubble)
	if slot == NAP:
		actor.add_child(_bubble)
		_bubble.say("Zzz...", 4.0)
		_next_zzz = _clock + 5.0

## Fogo e vapor da panela: só enquanto a mãe cozinha (ficam sobre o fogão da cozinha).
func _set_pot_fx(on: bool) -> void:
	for s in _fx:
		if is_instance_valid(s):
			s.queue_free()
	_fx.clear()
	if not on or _interior == null:
		return
	for spec in [[TEX_FIRE, FIRE_AT, Vector2i(28, 20)], [TEX_STEAM, STEAM_AT, Vector2i(16, 14)]]:
		var s := Sprite2D.new()
		s.texture = spec[0]
		s.centered = false
		s.position = spec[1]
		s.hframes = 4
		s.z_index = 3
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_interior.entities.add_child(s)
		_fx.append(s)

func _exit_tree() -> void:
	_set_pot_fx(false)
	_restore_pools()

func _process(delta: float) -> void:
	_clock += delta
	if _inside and _applied.get(&"mae", &"") == COOKING and _clock >= _next_pot:
		_next_pot = _clock + POT_SOUND_EVERY
		EventBus.sfx_requested.emit(&"sfx_panela")
	if _fx.size() == 2 and is_instance_valid(_fx[0]) and is_instance_valid(_fx[1]):
		_fx[0].frame = int(_clock * 4.0) % 4
		_fx[1].frame = int(_clock * 5.0) % 4
	if _inside and _applied.get(&"avo", &"") == NAP and _bubble != null and _bubble.get_parent() != null \
			and not _bubble.is_showing() and _clock >= _next_zzz:
		_bubble.say("Zzz...", 4.0)
		_next_zzz = _clock + 5.0
