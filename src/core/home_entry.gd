class_name HomeEntry
extends RefCounted
## Entrar em casa no fim da tarde para beber água: a mãe pode não deixar sair de novo.
## Lógica pura: a sorte (roll) vem de fora, para ser testável.

## Chance (0 a 1) de a mãe segurar o jogador em casa. Zero antes do horário da água.
static func lockout_chance(minutes: int, patience_ratio: float, cfg: BalanceConfig) -> float:
	if minutes < cfg.water_from_minutes:
		return 0.0
	return clampf(cfg.lockout_base_chance + (1.0 - patience_ratio) * cfg.lockout_patience_factor, 0.0, 1.0)

## `roll` é um número sorteado de 0 a 1. Menor que a chance = a mãe segura em casa.
static func locked_out(chance: float, roll: float) -> bool:
	return roll < chance
