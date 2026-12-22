extends Node
## Estado do jogador entre cenas (autoload): paciência da mãe, inventário e missão do chinelo.
## Os objetos vivem a vida toda do jogo; reset() os limpa sem recriá-los (a UI não perde as conexões).

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

var patience: PatienceModel
var inventory: Inventory
var chinelo: ChineloQuest
## Dia atual (começa em 1).
var day := 1
var chore: ChoreQuest
## Cartões do orelhão (coleção, seleção e saldo de cada um) e os eventos para o caderno de férias.
var phone: PhoneCards
## Uma manga por árvore por dia.
var mango: MangoHarvest
## A plantinha da vó.
var garden: GardenMission
## O primeiro chamado das 18h já aconteceu: voltar para casa agora encerra o dia.
var evening_called := false
## Quem já foi cumprimentado hoje (beijinho da mãe, bênção da vó).
var greeted_today: Array[StringName] = []
## Motivo do chamado atual da mãe ({id, text}) e os já usados hoje.
var summons_reason: Dictionary = {}
var used_call_reasons: Array[StringName] = []
## Locais já coletados no mapa (moedas), uma vez por save.
var collectibles: Collectibles
## Energia da criança (separada da paciência da mãe).
var energy: EnergyModel
## A primeira manhã (quarto, rosto, café, pedido para brincar).
var morning: MorningState
var notebook_events: Array[StringName] = []
## A chuva (WeatherModel) e como a criança está (molhada).
var weather: WeatherModel
var condition: PlayerCondition
var records := MinigameRecords.new()
var drawings := DrawingBook.new()
var christmas := ChristmasState.new()
var christmas_shop := ChristmasShopping.new()
## A escolha de personagem (menina ou menino, pele, cabelo, camiseta). Vai para o save.
var look := PlayerLook.new()
## O álbum de figurinhas (24 em 3 páginas), repetidas, selos. Vai para o save.
var album := StickerAlbum.new()
## O item na mão (escolhido pelas teclas 1 a 9 e 0). Fica até acabar ou ser guardado. Não vai para o save.
var held_item: StringName = &""
signal held_changed

## Escolhe o espaço `index` (0 a 9) da mochila: põe o item na mão ou, se já estava, guarda.
func select_slot(index: int) -> void:
	var ids := inventory.items().keys()
	if index < 0 or index >= ids.size():
		return
	var id: StringName = ids[index]
	held_item = &"" if held_item == id else id
	held_changed.emit()

func _check_held() -> void:
	if held_item != &"" and not inventory.has(held_item):
		held_item = &""
		held_changed.emit()

## A rotina da noite (jantar, banho, dentes, reza). Vai para o save.
var night := NightState.new()
## Onde a criança está agora (id da área; "rua" na rua). Os chamados da mãe só valem na rua.
var area: StringName = &"rua"
## A criança está dentro de casa (sala, quarto ou banheiro)? Sem chamado, contagem nem perda de paciência.
var in_house: bool:
	get:
		return area != &"rua" and area != &"mercearia"
## A criança está dormindo na cama (a cena de dormir): some a dica de deitar. Não vai para o save.
var sleeping := false
## Bia e Dudu estão no portão agora (dá para trocar figurinhas). Não vai para o save.
var friends_nearby := false
## Minuto do dia em que a chuva começa (-1 = hoje não chove).
var rain_start_minute := -1
## Quantas vezes a mãe chamou hoje (chamados no portão e avisos). Usado nas falas da vizinhança.
var mother_calls_today := 0
## O que a criança já mexeu na casa (TV, rádio, ventilador, pote de feijão...).
var house: HouseState
## Compras da Vó (dura o jogo todo; só reinicia num jogo novo).
var shopping: ShoppingMission
var summons: MotherSummons
## Minutos (desde 00:00) dos chamados que ainda vão acontecer hoje.
var summons_schedule: Array[int] = []
var rng := RandomNumberGenerator.new()

var _last_minute := -1
var _suspend_save := false
var _called_for_time := false
var _called_for_patience := false

func _ready() -> void:
	patience = PatienceModel.new(BALANCE.patience_max, BALANCE.patience_start)
	inventory = Inventory.new(BALANCE.inventory_capacity)
	chinelo = ChineloQuest.new(BALANCE.chinelo_break_after_walk_seconds, BALANCE.chinelo_broken_speed_multiplier)
	EventBus.player_walked.connect(chinelo.on_walked)
	chore = ChoreQuest.new()
	energy = EnergyModel.new()
	energy.max_value = BALANCE.energy_max
	energy.value = BALANCE.energy_max
	energy.walk_drain = BALANCE.energy_walk_drain
	energy.empty_speed = BALANCE.energy_empty_speed
	EventBus.player_walked.connect(energy.drain_walk)
	collectibles = Collectibles.new()
	collectibles.changed.connect(save_progress)
	garden = GardenMission.new()
	garden.changed.connect(save_progress)
	mango = MangoHarvest.new()
	phone = PhoneCards.new()
	phone.changed.connect(save_progress)
	morning = MorningState.new()
	morning.changed.connect(save_progress)
	weather = WeatherModel.new()
	weather.ramp_seconds = BALANCE.rain_ramp_seconds
	weather.dry_seconds = BALANCE.puddle_dry_seconds
	condition = PlayerCondition.new()
	house = HouseState.new()
	shopping = ShoppingMission.new()
	summons = MotherSummons.new()
	rng.randomize()
	summons.expired.connect(_on_summons_expired)
	EventBus.summons_started.connect(func(_w): mother_calls_today += 1)
	EventBus.mother_called.connect(func(_r): mother_calls_today += 1)
	patience.changed.connect(_on_patience_changed)
	EventBus.time_changed.connect(_on_time_changed)
	inventory.changed.connect(save_progress)
	chore.state_changed.connect(func(_s): save_progress())
	shopping.state_changed.connect(func(_s): save_progress())
	EventBus.area_changed.connect(func(a): area = a)
	inventory.changed.connect(_check_held)

## Começa um jogo do zero: dia 1, inventário vazio, chinelo bom.
func start_new_game() -> void:
	_suspend_save = true       # começar do zero não pode apagar o save antes de ele ser recarregado
	day = 1
	inventory.clear()
	chinelo.reset()
	shopping.reset()
	house.reset()
	phone.reset()
	mango.reset()
	garden.reset()
	collectibles.reset()
	notebook_events.clear()
	records.reset()
	drawings.reset()
	christmas.reset()
	christmas_shop.reset()
	look = PlayerLook.legacy()
	album.reset()
	friends_nearby = false
	sleeping = false
	night.reset()
	area = &"rua"
	held_item = &""
	morning.reset(GameSettings.run_intro)
	_begin_day()
	_suspend_save = false

## Passa para o dia seguinte. Mantém inventário e missões; reinicia relógio e paciência.
func start_new_day() -> void:
	day += 1
	_begin_day()
	morning.reset(GameSettings.start_day_at_home)       # todo dia começa no quarto: higiene e café antes de sair
	save_progress()

func _begin_day() -> void:
	shopping.start_day(day)
	night.reset()
	_last_minute = -1
	_called_for_time = false
	_called_for_patience = false
	patience.reset(BALANCE.patience_start)
	chore.reset()
	energy.reset()
	if GameSettings.start_day_at_home:
		energy.wake_up(BALANCE.energy_start_morning)      # acorda com 72: o café, a água e os doces fazem o resto
	weather.reset()
	mother_calls_today = 0
	evening_called = false
	greeted_today.clear()
	summons_reason = {}
	used_call_reasons.clear()
	ContextLines.reset()
	condition.reset()
	rain_start_minute = WeatherModel.plan_day(rng.randf(), rng.randf(), BALANCE.rain_chance_per_day,
			BALANCE.rain_from_hour * 60, BALANCE.rain_until_hour * 60)
	if inventory.count(ChoreQuest.BAG) > 0:
		inventory.remove(ChoreQuest.BAG, inventory.count(ChoreQuest.BAG))
	summons.reset()
	summons_schedule = SummonsSchedule.generate(rng, BALANCE.summons_per_day,
			BALANCE.summons_from_hour * 60, BALANCE.summons_until_hour * 60, BALANCE.summons_min_gap_minutes)
	GameClock.start_day()
	EventBus.day_started.emit(day)

func _process(delta: float) -> void:
	tick_summons(delta)
	tick_weather(delta)

## Avança a chuva (para junto com o relógio: diálogos, telas e transições).
func tick_weather(real_seconds: float) -> void:
	if GameClock.is_stopped():
		return
	weather.tick(real_seconds)

## Avança o tempo do chamado da mãe (pausa em diálogos e depois do fim do dia).
func tick_summons(real_seconds: float) -> void:
	if GameClock.is_stopped():
		return
	summons.tick(real_seconds * GameClock.speed_scale)

## A mãe chama no portão. Todo chamado tem motivo; sem motivo que faça sentido hoje, não chama.
func start_summons(forced_reason: StringName = &"") -> void:
	if in_house or night.active:
		return            # dentro de casa a mãe conversa direto: nada de chamado, contagem ou perda de paciência
	var minutes := int(GameClock.model.minutes)
	var reason: Dictionary
	if forced_reason != &"":
		reason = {"id": forced_reason, "text": CallReasons.TEXTS[forced_reason]}
	else:
		reason = CallReasons.pick(rng, chore, shopping, garden, morning, used_call_reasons, minutes)
	if reason.is_empty():
		return
	summons_reason = reason
	used_call_reasons.append(reason["id"])
	summons.start(BALANCE.summons_window_seconds)
	EventBus.mother_call_reason.emit(reason["id"], reason["text"])
	EventBus.summons_started.emit(BALANCE.summons_window_seconds)

func _on_summons_expired() -> void:
	patience.change(-BALANCE.summons_ignored_penalty, &"ignorou_chamado")
	EventBus.summons_ended.emit(false)

func _on_time_changed(minutes: int) -> void:
	if _last_minute >= 0 and minutes > _last_minute and not in_house and not night.active:
		patience.decay(minutes - _last_minute, BALANCE.patience_decay_per_game_hour)
	_last_minute = minutes
	if minutes % 30 == 0 and minutes > int(GameClock.model.start_minute):
		save_progress()      # a cada meia hora de jogo, para o save guardar o relógio
	# o chamado da tarde (15h): a vó pediu ajuda com a plantinha (usa o mesmo contador de chamados)
	if minutes >= GardenMission.CALL_FROM_MINUTES and garden.can_offer() and not summons.active \
			and not morning.is_active() and &"vo_plantas" not in used_call_reasons:
		start_summons(&"vo_plantas")
	if rain_start_minute >= 0 and minutes >= rain_start_minute:
		rain_start_minute = -1
		weather.start(BALANCE.rain_duration_seconds)
	while not summons_schedule.is_empty() and minutes >= summons_schedule[0]:
		summons_schedule.pop_front()
		if not summons.active:
			start_summons()
	var call_at := BALANCE.day_end_hour * 60 - BALANCE.mother_call_minutes_before_end
	if not _called_for_time and minutes >= call_at and not in_house:
		_called_for_time = true
		EventBus.mother_called.emit(&"time")

func _on_patience_changed(value: float, delta: float, reason: StringName) -> void:
	if reason == &"reset":
		return
	if patience.is_zero():
		GameClock.end_day(&"patience")
	elif delta < 0.0 and not _called_for_patience and value <= BALANCE.patience_low_threshold:
		_called_for_patience = true
		EventBus.mother_called.emit(&"patience")

## Registra um acontecimento para o caderno de férias (uma vez só; sem texto, para não dar spoiler).
## O caderno ainda não foi integrado: os eventos ficam guardados (e salvos) para a ligação posterior.
func note_event(event_id: StringName) -> bool:
	if event_id in notebook_events:
		return false
	notebook_events.append(event_id)
	save_progress()
	return true

func export_progress() -> Dictionary:
	var events: Array = []
	for e in notebook_events:
		events.append(String(e))
	var items := {}
	for id in inventory.items():
		items[String(id)] = inventory.count(id)
	return {"phone": phone.to_dict(), "notebook": events, "morning": morning.to_dict(),
			"chore": String(chore.state), "inventory": items,
			"shopping": {"state": String(shopping.state), "ending": String(shopping.ending), "change": shopping.change_cents,
					"order": shopping.order.to_dict()},
			"beans": house.beans_discovered, "energy": energy.value,
			"collected": collectibles.to_array(), "garden": garden.to_dict(), "mango": mango.to_dict(),
			"records": records.to_dict(), "day_state": _export_day(), "look": look.to_dict(), "album": album.to_dict(), "night": night.to_dict(),
			"drawings": drawings.to_dict(), "christmas": christmas.to_dict(), "christmas_shop": christmas_shop.to_dict()}

func import_progress(data: Dictionary) -> void:
	_suspend_save = true
	phone.from_dict(data.get("phone", {}))
	if data.has("morning"):
		morning.from_dict(data["morning"])
	if data.has("chore"):
		chore.state = StringName(data["chore"])
		chore.state_changed.emit(chore.state)
	if data.has("inventory"):
		inventory.clear()
		for id in data["inventory"]:
			inventory.add(StringName(id), int(data["inventory"][id]))
	var sh: Dictionary = data.get("shopping", {})
	if not sh.is_empty():
		shopping.state = StringName(sh.get("state", "not_started"))
		shopping.ending = StringName(sh.get("ending", ""))
		shopping.change_cents = int(sh.get("change", 0))
		shopping.order = ShoppingOrder.default_order()
		if sh.has("order"):
			shopping.order.from_dict(sh["order"])      # save antigo: o pedido de sempre
		shopping.state_changed.emit(shopping.state)
	house.beans_discovered = bool(data.get("beans", false))
	energy.value = clampf(float(data.get("energy", energy.max_value)), 0.0, energy.max_value)
	energy.changed.emit()
	collectibles.from_array(data.get("collected", []))
	garden.from_dict(data.get("garden", {}))
	mango.from_dict(data.get("mango", {}))
	records.from_dict(data.get("records", {}))
	night.from_dict(data.get("night", {}))
	drawings.from_dict(data.get("drawings", {}))
	christmas.from_dict(data.get("christmas", {}))
	christmas_shop.from_dict(data.get("christmas_shop", {}))
	album.from_dict(data.get("album", {}))      # save antigo: álbum vazio; as figurinhas viram pacotes na mochila
	look = PlayerLook.legacy()
	if data.has("look"):
		look.from_dict(data["look"])        # save antigo: sem "look", fica a aparência do jogo original
	EventBus.look_changed.emit()
	if data.has("day_state"):
		_import_day(data["day_state"])
	_suspend_save = false
	notebook_events.clear()
	for e in data.get("notebook", []):
		notebook_events.append(StringName(str(e)))

## O dia em andamento: número do dia, hora, chuva, chamados e paciência (para continuar de onde parou).
func _export_day() -> Dictionary:
	var greeted: Array = []
	for g in greeted_today:
		greeted.append(String(g))
	var reasons: Array = []
	for r in used_call_reasons:
		reasons.append(String(r))
	return {"day": day, "minutes": GameClock.model.minutes, "rain_start": rain_start_minute,
			"raining": weather.raining, "rain_left": weather.remaining, "wetness": weather.wetness,
			"summons": summons_schedule.duplicate(), "calls": mother_calls_today, "evening": evening_called,
			"greeted": greeted, "reasons": reasons, "called_time": _called_for_time,
			"called_patience": _called_for_patience, "patience": patience.value,
			"wet": condition.wet, "toe": condition.toe_hurt}

func _import_day(d: Dictionary) -> void:
	day = maxi(1, int(d.get("day", 1)))
	rain_start_minute = int(d.get("rain_start", -1))
	weather.reset()
	if bool(d.get("raining", false)):
		weather.start(float(d.get("rain_left", BALANCE.rain_duration_seconds)))
		weather.intensity = 1.0
		weather.wetness = float(d.get("wetness", 1.0))
		weather.changed.emit(weather.raining, weather.intensity)
	summons_schedule.clear()
	for m in d.get("summons", []):
		summons_schedule.append(int(m))
	mother_calls_today = int(d.get("calls", 0))
	evening_called = bool(d.get("evening", false))
	greeted_today.clear()
	for g in d.get("greeted", []):
		greeted_today.append(StringName(str(g)))
	used_call_reasons.clear()
	for r in d.get("reasons", []):
		used_call_reasons.append(StringName(str(r)))
	_called_for_time = bool(d.get("called_time", false))
	_called_for_patience = bool(d.get("called_patience", false))
	patience.reset(float(d.get("patience", BALANCE.patience_start)))
	if bool(d.get("wet", false)):
		condition.wet = true
	if bool(d.get("toe", false)):
		condition.toe_hurt = true
	# por último: o relógio emite a hora e todo o resto já está no estado salvo
	_last_minute = int(float(d.get("minutes", GameClock.model.start_minute)))   # sem "recuperar" o tempo perdido
	GameClock.restore(float(d.get("minutes", GameClock.model.start_minute)))
	EventBus.day_loaded.emit(day)

## Abre um pacote de figurinha (1 unidade do item `figurinha` da mochila, do chiclete ou de saves
## antigos): sorteia UMA figurinha e a entrega ao álbum. Devolve {"ok", "id", "is_new"}.
func open_sticker_pack() -> Dictionary:
	if not inventory.has(&"figurinha"):
		return {"ok": false, "id": -1, "is_new": false}
	inventory.remove(&"figurinha")
	var id := StickerAlbum.pick(rng)
	var is_new := album.receive(id)
	save_progress()
	return {"ok": true, "id": id, "is_new": is_new}

## Cola uma figurinha e registra o que o álbum ganhou (selo da página, álbum completo), uma vez só.
func paste_sticker(id: int) -> Dictionary:
	var res := album.paste(id)
	if res["page_done"] >= 0:
		note_event(StringName("album_pagina_%d" % (int(res["page_done"]) + 1)))
	if res["album_done"]:
		note_event(&"album_completo")
	save_progress()
	return res

## A aparência (camadas e cores) do jogador agora.
func appearance() -> PlayerAppearance:
	return PlayerLooks.appearance_for(look)

## Troca a escolha de personagem (menu, guarda-roupa) e avisa quem desenha.
func set_look(new_look: PlayerLook) -> void:
	look = new_look
	EventBus.look_changed.emit()
	save_progress()

func save_progress() -> void:
	if GameSettings.persist_progress and not _suspend_save:
		SaveStore.write(export_progress())

## Recarrega o progresso salvo (se houver). Chamado ao começar o jogo.
func load_progress() -> bool:
	var data := SaveStore.read()
	if data.is_empty():
		return false
	import_progress(data)
	return true
