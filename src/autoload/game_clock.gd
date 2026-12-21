extends Node
## Relógio do jogo (autoload). Avança o tempo, pausa durante diálogos e encerra o dia.

const BALANCE: BalanceConfig = preload("res://data/config/balance.tres")

var model: ClockModel
var day_over := false
var paused := false
## Congelado durante a transição entre áreas (o tempo não passa no fade).
var frozen := false
## Retenções por motivo (ex.: "reward", "cutscene"): enquanto houver alguma, o tempo não passa.
var holds: Dictionary = {}
## Multiplicador de velocidade (acessibilidade: <1 deixa o tempo mais lento).
var speed_scale := 1.0

var _last_minute := -1

func _ready() -> void:
	model = ClockModel.from_config(BALANCE)
	EventBus.dialog_requested.connect(func(_lines): paused = true)
	EventBus.dialog_finished.connect(func(): paused = false)

func _process(delta: float) -> void:
	tick(delta)

func start_day() -> void:
	model.reset()
	day_over = false
	paused = false
	frozen = false
	holds.clear()
	_last_minute = model.whole_minutes()
	EventBus.time_changed.emit(_last_minute)

## Volta o relógio para uma hora salva (continuar o jogo).
func restore(minutes: float) -> void:
	model.minutes = clampf(minutes, model.start_minute, model.end_minute)
	day_over = false
	_last_minute = model.whole_minutes()
	EventBus.time_changed.emit(_last_minute)

## Avança o relógio (separado de _process para poder ser testado).
func tick(real_seconds: float) -> void:
	if is_stopped():
		return
	model.advance(real_seconds * speed_scale)
	var m := model.whole_minutes()
	if m != _last_minute:
		_last_minute = m
		EventBus.time_changed.emit(m)
	if model.is_over():
		end_day(&"sunset")

## Segura o relógio por `reason` (a mesma razão pode ser solta depois com release_hold).
func hold(reason: StringName) -> void:
	holds[reason] = true

func release_hold(reason: StringName) -> void:
	holds.erase(reason)

func is_stopped() -> bool:
	return day_over or paused or frozen or not holds.is_empty()

func end_day(reason: StringName) -> void:
	if day_over:
		return
	day_over = true
	EventBus.day_ended.emit(reason)
