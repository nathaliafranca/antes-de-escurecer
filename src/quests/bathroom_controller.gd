class_name BathroomController
extends Node
## O banheiro (arte do PR #89): lavar as mãos, o rosto, secar na toalha, escovar os dentes, pentear e
## tomar banho. A criança sobe na banqueta, fica de COSTAS diante da pia e o espelho mostra o reflexo
## dela (mesmo cabelo, roupa e tom de pele) no mesmo compasso. De manhã a ordem é fixa (mãos, rosto,
## toalha, dentes, cabelo) e libera o café; à noite valem o banho e os dentes. Fora da rotina dá para
## usar tudo à vontade. A higiene só acontece aqui: a pia da cozinha não faz mais isso.

const ROOM := &"banheiro"
const TEX_STOOL: Texture2D = preload("res://assets/fx/pracinha/fx_banqueta.png")
const TEX_TOWEL_WALL: Texture2D = preload("res://assets/fx/pracinha/fx_parede_toalha.png")
const TEX_SHOWER: Texture2D = preload("res://assets/fx/pracinha/fx_banho.png")
const STOOL_AT := Vector2(22, 82)
const TOWEL_WALL_AT := Vector2(69, 24)
const SHOWER_AT := Vector2(124, 18)
const FRAMES := 4
const FPS := 6.0
const LOOPS := 3                             # o gesto repete três vezes (2 s)
const SHOWER_SECONDS := 2.6
const SHOWER_FPS := 8.0
const WALK_SPEED := 50.0
const SOUNDS := {&"maos": &"sfx_agua_pia", &"rosto": &"sfx_agua_pia", &"banho": &"sfx_agua_pia", &"toalha": &"", &"dentes": &"", &"cabelo": &""}
const DONE_LINES := {
	&"maos": "As mãos ficaram limpinhas.",
	&"rosto": "Rosto lavado! Água geladinha, sono nenhum.",
	&"toalha": "Rosto sequinho, cheirando a sabonete.",
	&"dentes": "Dentes escovados. Sorriso de comercial!",
	&"cabelo": "Cabelo penteado (mais ou menos).",
	&"banho": "Banho tomado! Cheirando a sabonete.",
}

var _street: Street
var _interior: Interior
var _menu: ChoiceMenu
var _inside := false
var busy := false
var _token := 0
var _back: Sprite2D
var _mirror: Sprite2D
var _patch: Sprite2D
var _shower_fx: Sprite2D
var _stool: Sprite2D
## Os passos já feitos nesta visita (para os testes).
var history: Array[StringName] = []

func _ready() -> void:
	_street = get_parent() as Street
	_menu = _street.get_node("ChoiceMenu") as ChoiceMenu
	EventBus.area_entered.connect(_on_area_entered)
	EventBus.area_changed.connect(func(a): if a != ROOM: _cancel())
	EventBus.interaction_performed.connect(_on_interaction)
	EventBus.day_started.connect(func(_d): _cancel())

func _on_area_entered(area_id: StringName) -> void:
	_inside = area_id == ROOM
	if not _inside:
		_interior = null
		return
	_interior = (_street.get_node("AreaManager") as AreaManager).interior
	_stool = Sprite2D.new()
	_stool.name = "banqueta"
	_stool.texture = TEX_STOOL
	_stool.centered = false
	_stool.position = Vector2(STOOL_AT.x, 84.0)          # ordena em y 84: a criança em y 85 fica NA FRENTE do assento
	_stool.offset = Vector2(0, STOOL_AT.y - 84.0)
	_stool.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_interior.entities.add_child(_stool)
	_interior.add_interaction(&"pia", Rect2(14, 98, 44, 14), "Usar a pia")
	_interior.add_interaction(&"toalha", Rect2(56, 60, 36, 22), "Pegar a toalha")
	_interior.add_interaction(&"chuveiro", Rect2(116, 94, 64, 14), "Tomar banho")
	_interior.add_interaction(&"vaso", Rect2(76, 100, 34, 12), "Usar o vaso")

# --- interações ---

func _on_interaction(id: StringName) -> void:
	if not _inside or busy:
		return
	match id:
		&"banheiro:pia":
			_use_sink()
		&"banheiro:toalha":
			_use_towel()
		&"banheiro:chuveiro":
			_use_shower()
		&"banheiro:vaso":
			EventBus.dialog_requested.emit(PackedStringArray(["Agora não, obrigado."]))

func _say_mother(text: String) -> void:
	EventBus.dialog_requested.emit(DialogLine.speech_lines(["\"%s\"" % text], &"mae", &"normal"))

func _use_sink() -> void:
	var m := GameState.morning
	if m.stage == MorningState.WOKE:
		var next := m.next_hygiene()
		if next == &"toalha":
			EventBus.dialog_requested.emit(PackedStringArray(["Preciso me secar na toalha antes de continuar."]))
			return
		await _ask_and_do([next])
		return
	var n := GameState.night
	if n.active:
		if n.next_step() == &"dentes":
			await _ask_and_do([&"dentes"])
		else:
			EventBus.dialog_requested.emit(PackedStringArray(["Agora não é hora de mexer na pia."]))
		return
	await _ask_and_do([&"maos", &"rosto", &"dentes", &"cabelo"])        # à vontade, fora da rotina

func _ask_and_do(steps: Array) -> void:
	var step: StringName = steps[0]
	if steps.size() > 1:
		var names: Array[String] = []
		for s in steps:
			names.append(_label(s))
		if steps.size() < 4:
			names.append("Agora não")              # com quatro opções o Esc cancela
		busy = true
		var pick := await _menu.ask(names)
		busy = false
		if pick < 0 or pick >= steps.size():
			return
		step = steps[pick]
	else:
		var names: Array[String] = [_label(step), "Agora não"]
		busy = true
		var pick := await _menu.ask(names)
		busy = false
		if pick != 0:
			return
	await perform(step)

func _label(step: StringName) -> String:
	var text: String = MorningState.HYGIENE_NAMES.get(step, "tomar banho")
	return text.substr(0, 1).to_upper() + text.substr(1)

func _use_towel() -> void:
	var m := GameState.morning
	if m.stage == MorningState.WOKE and m.next_hygiene() != &"toalha":
		EventBus.dialog_requested.emit(PackedStringArray(["Ainda não: primeiro %s." % MorningState.HYGIENE_NAMES[m.next_hygiene()]]))
		return
	await perform(&"toalha")

func _use_shower() -> void:
	if GameState.morning.stage == MorningState.WOKE:
		EventBus.dialog_requested.emit(PackedStringArray(["Banho é só à noite. De manhã: mãos, rosto, dentes e cabelo."]))
		return
	var n := GameState.night
	if n.active and n.next_step() != &"banho":
		EventBus.dialog_requested.emit(PackedStringArray(["O banho ainda não é a vez."]))
		return
	await perform(&"banho")

# --- a cena ---

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / maxf(GameSettings.cutscene_time_scale, 0.001)).timeout

## Faz uma etapa de higiene: sobe na banqueta (ou entra no chuveiro), o gesto e o reflexo, desce, e só
## então marca a etapa (e conta para a rotina da manhã ou da noite).
func perform(step: StringName) -> void:
	if busy or not _inside:
		return
	busy = true
	_token += 1
	var token := _token
	var player := _street.player
	player.begin_cutscene()
	GameClock.hold(&"banheiro")
	if step == &"banho":
		await _shower(token)
	else:
		await _wash(step, token)
	if token != _token:
		return
	_finish_step(step)

func _walk_to(player: Player, target: Vector2, token: int) -> void:
	var dir := (target - player.position)
	player.visual.set_pose(true, dir.normalized() if dir.length() > 0.01 else Vector2.UP)
	while player.position.distance_to(target) > 0.5:
		if token != _token:
			return
		var dt := 1.0 / 30.0
		player.position = player.position.move_toward(target, WALK_SPEED * dt)
		player.visual.tick(dt)
		await _wait(dt)
	player.position = target
	player.visual.set_pose(false, dir.normalized() if dir.length() > 0.01 else Vector2.UP)

func _wash(step: StringName, token: int) -> void:
	var player := _street.player
	await _walk_to(player, Vector2(BathroomArt.FLOOR_FEET.x, BathroomArt.FLOOR_FEET.y), token)
	if token != _token:
		return
	await _walk_to(player, BathroomArt.BASE_FEET, token)               # sobe na banqueta, andando para cima
	if token != _token:
		return
	player.visual.visible = false
	_back = _layer(BathroomArt.back_strip(step), BathroomArt.FRAMES, BathroomArt.BACK_AT, 34)
	_mirror = _layer(BathroomArt.mirror_strip(step), BathroomArt.FRAMES, Vector2(BathroomArt.MIRROR.position), 6)
	if step == &"toalha":
		_patch = Sprite2D.new()                       # a parede por baixo da toalha (os azulejos originais)
		_patch.texture = TEX_TOWEL_WALL
		_patch.centered = false
		_patch.position = TOWEL_WALL_AT
		_patch.z_index = 5
		_patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_interior.add_child(_patch)
	var sound: StringName = SOUNDS.get(step, &"")
	if sound != &"":
		EventBus.sfx_requested.emit(sound)
	for i in FRAMES * LOOPS:
		if token != _token:
			return
		_back.frame = i % FRAMES
		_mirror.frame = i % FRAMES                  # o mesmo índice nos dois: sincronizados
		await _wait(1.0 / FPS)
	if token != _token:
		return
	_clear_overlays()
	player.visual.visible = true
	player.position = BathroomArt.BASE_FEET
	await _walk_to(player, BathroomArt.FLOOR_FEET, token)              # desce da banqueta

func _layer(texture: Texture2D, frames: int, top_left: Vector2, sort_height: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = frames
	s.centered = false
	s.position = top_left + Vector2(0, sort_height)
	s.offset = Vector2(0, -sort_height)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_interior.entities.add_child(s)
	return s

func _shower(token: int) -> void:
	var player := _street.player
	await _walk_to(player, Vector2(146, 100), token)                   # para dentro do box, de vestido, atrás da cortina
	if token != _token:
		return
	player.visual.visible = false
	_shower_fx = Sprite2D.new()
	_shower_fx.texture = TEX_SHOWER
	_shower_fx.hframes = 8
	_shower_fx.centered = false
	_shower_fx.position = SHOWER_AT
	_shower_fx.z_index = 6
	_shower_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_interior.add_child(_shower_fx)
	EventBus.sfx_requested.emit(&"sfx_agua_pia")
	var t := 0.0
	while t < SHOWER_SECONDS:
		if token != _token:
			return
		_shower_fx.frame = int(t * SHOWER_FPS) % 8
		await _wait(1.0 / 30.0)
		t += 1.0 / 30.0
	_clear_overlays()
	player.visual.visible = true
	await _walk_to(player, BathroomArt.FLOOR_FEET + Vector2(60, 0), token)

func _clear_overlays() -> void:
	for n in [_back, _mirror, _patch, _shower_fx]:
		if n != null and is_instance_valid(n):
			n.queue_free()
	_back = null
	_mirror = null
	_patch = null
	_shower_fx = null

func _finish_step(step: StringName) -> void:
	var player := _street.player
	history.append(step)
	GameClock.release_hold(&"banheiro")
	player.end_cutscene()
	busy = false
	var morning_done := GameState.morning.do_hygiene(step)
	var night_done := GameState.night.do_step(step) if step in [&"banho", &"dentes"] else false
	GameState.save_progress()
	var lines: Array[String] = [DONE_LINES.get(step, "Pronto.")]
	if morning_done and GameState.morning.stage == MorningState.WASHED:
		lines.append("Higiene completa! Agora é o café da manhã, na cozinha.")
	elif morning_done:
		lines.append("Agora: %s." % MorningState.HYGIENE_NAMES[GameState.morning.next_hygiene()])
	if night_done:
		var next := GameState.night.next_step()
		lines.append("Agora: %s." % NightState.STEP_NAMES[next] if next != &"" else "Tudo pronto: é hora de dormir.")
	EventBus.dialog_requested.emit(PackedStringArray(lines))

## Sai do banheiro ou dia novo no meio: desfaz tudo e devolve a criança ao chão, de pé e com controle.
func _cancel() -> void:
	if not busy and _back == null and _shower_fx == null:
		return
	_token += 1
	_clear_overlays()
	busy = false
	GameClock.release_hold(&"banheiro")
	var player := _street.player
	if player != null and is_instance_valid(player):
		player.visual.visible = true
		player.end_cutscene()

func _exit_tree() -> void:
	GameClock.release_hold(&"banheiro")
