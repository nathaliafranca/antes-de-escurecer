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

@export_group("Tarefa da mãe")
## Paciência que a mãe ganha quando o jogador leva o lixo e conta pra ela.
@export var chore_patience_reward: float = 20.0

@export_group("Chamado da mãe no portão")
@export var summons_per_day: int = 2
## Chamados acontecem entre estas horas de jogo, com no mínimo `summons_min_gap_minutes` entre eles.
@export var summons_from_hour: int = 10
@export var summons_until_hour: int = 17
@export var summons_min_gap_minutes: int = 120
## Segundos reais para o jogador chegar ao portão.
@export var summons_window_seconds: float = 40.0
@export var summons_obeyed_reward: float = 10.0
@export var summons_ignored_penalty: float = 15.0

@export_group("Água no fim da tarde")
## A partir deste horário (minutos desde 00:00; 1050 = 17:30), entrar em casa pode trancar o jogador.
@export var water_from_minutes: int = 1050
## Chance mínima de a mãe segurar em casa (com paciência cheia).
@export var lockout_base_chance: float = 0.15
## Quanto a chance sobe quando a paciência está baixa (chance = base + (1 - paciência) * fator).
@export var lockout_patience_factor: float = 0.5

@export_group("Inventário")
## 12 espaços (a mochila é o inventário único; era 6, depois 8): a missão das compras carrega lista, sacola, troco e bala junto com o resto. PROVISÓRIO.
@export var inventory_capacity: int = 12

@export_group("Missão do chinelo")
## Segundos andando até o chinelo arrebentar (provisório: não há atividades ainda).
@export var chinelo_break_after_walk_seconds: float = 20.0
## Multiplicador da velocidade com o chinelo arrebentado (0.6 = 40% mais lento).
@export var chinelo_broken_speed_multiplier: float = 0.6

@export_group("Chuva de verão (PROVISÓRIO: a autora decide)")
## Chance de chover em um dia, e a janela de horas em que ela começa.
@export var rain_chance_per_day: float = 0.3
@export var rain_from_hour: int = 13
@export var rain_until_hour: int = 17
## Duração da chuva e rampas, em segundos reais.
@export var rain_duration_seconds: float = 100.0
@export var rain_ramp_seconds: float = 5.0
@export var puddle_dry_seconds: float = 40.0
## Segundos na chuva, na rua, até a roupa ficar molhada.
@export var wet_after_rain_seconds: float = 6.0
## Barquinhos de papel na enxurrada ao mesmo tempo.
@export var boats_max: int = 3
@export var boat_speed: float = 22.0

@export_group("Chamado da mãe no fim da tarde (PROVISÓRIO)")
## Minutos desde 00:00: primeiro chamado (18h) e portão (18h30); intervalo entre chamados.
@export var evening_first_call_minute: int = 1080
@export var evening_gate_minute: int = 1110
@export var evening_call_interval_minutes: int = 10
## Segundos que a criança precisa andar na rua para ficar com o pé sujo.
@export var dirty_feet_after_seconds: float = 15.0

@export_group("Energia (PROPOSTA inicial: a autora ajusta)")
@export var energy_max: float = 100.0
## Gasto por segundo andando: um dia andando sem parar (~300 s) gasta ~36 de 100.
@export var energy_walk_drain: float = 0.12
## Com a energia zerada a criança anda a 80% (nunca trava).
@export var energy_empty_speed: float = 0.8
## Recuperação: água (com espera), manga, comida, doce e picolé.
@export var energy_water: float = 8.0
@export var energy_water_cooldown_seconds: float = 20.0
@export var energy_mango: float = 15.0
@export var energy_food: float = 30.0
@export var energy_sweet: float = 8.0
@export var energy_popsicle: float = 12.0
