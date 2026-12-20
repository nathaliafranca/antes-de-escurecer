extends Node
## Estado do jogador entre cenas (autoload): paciência da mãe, inventário e missão do chinelo.
## Os objetos vivem a vida toda do jogo; reset() os limpa sem recriá-los (a UI não perde as conexões).

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

var patience: PatienceModel
var inventory: Inventory
var chinelo: ChineloQuest
## Dia atual (começa em 1).
var day := 1

var _last_minute := -1
var _called_for_time := false
var _called_for_patience := false

func _ready() -> void:
	patience = PatienceModel.new(BALANCE.patience_max, BALANCE.patience_start)
	inventory = Inventory.new(BALANCE.inventory_capacity)
	chinelo = ChineloQuest.new(BALANCE.chinelo_break_after_walk_seconds, BALANCE.chinelo_broken_speed_multiplier)
	EventBus.player_walked.connect(chinelo.on_walked)
	patience.changed.connect(_on_patience_changed)
	EventBus.time_changed.connect(_on_time_changed)

## Começa um jogo do zero: dia 1, inventário vazio, chinelo bom.
func start_new_game() -> void:
	day = 1
	inventory.clear()
	chinelo.reset()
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
	GameClock.start_day()
	EventBus.day_started.emit(day)

func _on_time_changed(minutes: int) -> void:
	if _last_minute >= 0 and minutes > _last_minute:
		patience.decay(minutes - _last_minute, BALANCE.patience_decay_per_game_hour)
	_last_minute = minutes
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
