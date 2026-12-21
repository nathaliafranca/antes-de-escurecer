class_name DuskModel
extends RefCounted
## O entardecer (lógica pura): quanto já escureceu e quando as luzes acendem, pela hora do jogo.
## 0 = dia claro; 1 = anoitecendo. Horários provisórios (a autora decide); o dia acaba às 19h.

const FROM_MINUTES := 17 * 60          # começa a esquentar a cor
const TO_MINUTES := 19 * 60            # fim do dia
const LIGHTS_FROM := 0.45              # as luzes começam a acender (~17h54)
const LIGHTS_FULL := 0.65
## Cores do mundo: dia, fim de tarde (laranja) e anoitecer (azulado).
const DAY := Color(1, 1, 1)
const GOLDEN := Color(1.0, 0.88, 0.74)
const NIGHT := Color(0.64, 0.64, 0.86)

static func progress(minutes: float) -> float:
	return clampf((minutes - FROM_MINUTES) / float(TO_MINUTES - FROM_MINUTES), 0.0, 1.0)

static func tint(p: float) -> Color:
	if p < 0.5:
		return DAY.lerp(GOLDEN, p / 0.5)
	return GOLDEN.lerp(NIGHT, (p - 0.5) / 0.5)

## Opacidade das luzes das casas e dos postes (0 = apagadas, 1 = acesas).
static func lights(p: float) -> float:
	return clampf((p - LIGHTS_FROM) / (LIGHTS_FULL - LIGHTS_FROM), 0.0, 1.0)
