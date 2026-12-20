class_name BalanceConfig
extends Resource
## Números de balanceamento do jogo, num só lugar (editável sem mexer em código).
## ATENÇÃO: são regras de negócio. Valores atuais são PROVISÓRIOS, aguardando aprovação.

@export_group("Dia")
@export var day_start_hour: int = 8
@export var day_end_hour: int = 19
## Quantos segundos reais dura um dia inteiro (8h → 19h).
@export var real_seconds_per_day: float = 420.0

@export_group("Paciência da mãe")
@export var patience_max: float = 100.0
@export var patience_start: float = 100.0
## Quanto a paciência cai por hora de jogo, só pelo tempo passando.
@export var patience_decay_per_game_hour: float = 5.0
## Abaixo disso a barra fica vermelha; abaixo de patience_warn_threshold, amarela.
@export var patience_low_threshold: float = 25.0
@export var patience_warn_threshold: float = 50.0

## A mãe chama (aviso na tela) quando faltam tantos minutos de jogo para escurecer.
@export var mother_call_minutes_before_end: int = 30

@export_group("Inventário")
@export var inventory_capacity: int = 6

@export_group("Missão do chinelo")
## Segundos andando até o chinelo arrebentar (provisório: não há atividades ainda).
@export var chinelo_break_after_walk_seconds: float = 20.0
## Multiplicador da velocidade com o chinelo arrebentado (0.6 = 40% mais lento).
@export var chinelo_broken_speed_multiplier: float = 0.6
