extends Node
## Estado do jogador entre cenas (autoload): paciência da mãe, inventário e missão do chinelo.
## Os objetos vivem a vida toda do jogo; reset() os limpa sem recriá-los (a UI não perde as conexões).

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

var patience: PatienceModel
var inventory: Inventory
var chinelo: ChineloQuest

var _last_minute := -1

func _ready() -> void:
	patience = PatienceModel.new(BALANCE.patience_max, BALANCE.patience_start)
	inventory = Inventory.new(BALANCE.inventory_capacity)
	chinelo = ChineloQuest.new(BALANCE.chinelo_break_after_walk_seconds, BALANCE.chinelo_broken_speed_multiplier)
	EventBus.player_walked.connect(chinelo.on_walked)
	patience.changed.connect(_on_patience_changed)
	EventBus.time_changed.connect(_on_time_changed)

## Começa um jogo/dia do zero.
func start_new_game() -> void:
	_last_minute = -1
	patience.reset(BALANCE.patience_start)
	inventory.clear()
	chinelo.reset()
	GameClock.start_day()

func _on_time_changed(minutes: int) -> void:
	if _last_minute >= 0 and minutes > _last_minute:
		patience.decay(minutes - _last_minute, BALANCE.patience_decay_per_game_hour)
	_last_minute = minutes

func _on_patience_changed(_value: float, _delta: float, reason: StringName) -> void:
	if patience.is_zero() and reason != &"reset":
		GameClock.end_day(&"patience")
