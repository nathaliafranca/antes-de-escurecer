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
## A chuva (WeatherModel) e como a criança está (molhada).
var weather: WeatherModel
var condition: PlayerCondition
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
var _called_for_time := false
var _called_for_patience := false

func _ready() -> void:
	patience = PatienceModel.new(BALANCE.patience_max, BALANCE.patience_start)
	inventory = Inventory.new(BALANCE.inventory_capacity)
	chinelo = ChineloQuest.new(BALANCE.chinelo_break_after_walk_seconds, BALANCE.chinelo_broken_speed_multiplier)
	EventBus.player_walked.connect(chinelo.on_walked)
	chore = ChoreQuest.new()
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

## Começa um jogo do zero: dia 1, inventário vazio, chinelo bom.
func start_new_game() -> void:
	day = 1
	inventory.clear()
	chinelo.reset()
	shopping.reset()
	house.reset()
	_begin_day()

## Passa para o dia seguinte. Mantém inventário e missões; reinicia relógio e paciência.
func start_new_day() -> void:
	day += 1
	_begin_day()

func _begin_day() -> void:
	_last_minute = -1
	_called_for_time = false
	_called_for_patience = false
	patience.reset(BALANCE.patience_start)
	chore.reset()
	weather.reset()
	mother_calls_today = 0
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

func start_summons() -> void:
	summons.start(BALANCE.summons_window_seconds)
	EventBus.summons_started.emit(BALANCE.summons_window_seconds)

func _on_summons_expired() -> void:
	patience.change(-BALANCE.summons_ignored_penalty, &"ignorou_chamado")
	EventBus.summons_ended.emit(false)

func _on_time_changed(minutes: int) -> void:
	if _last_minute >= 0 and minutes > _last_minute:
		patience.decay(minutes - _last_minute, BALANCE.patience_decay_per_game_hour)
	_last_minute = minutes
	if rain_start_minute >= 0 and minutes >= rain_start_minute:
		rain_start_minute = -1
		weather.start(BALANCE.rain_duration_seconds)
	while not summons_schedule.is_empty() and minutes >= summons_schedule[0]:
		summons_schedule.pop_front()
		if not summons.active:
			start_summons()
	var call_at := BALANCE.day_end_hour * 60 - BALANCE.mother_call_minutes_before_end
	if not _called_for_time and minutes >= call_at:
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
