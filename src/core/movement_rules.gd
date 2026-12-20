class_name MovementRules
extends RefCounted
## Regras puras de movimento (sem depender de nós de tela, para serem testáveis).

## Converte uma entrada analógica/digital em UMA direção cardinal (sem diagonal).
## Se duas direções estão pressionadas, mantém o eixo que já estava em uso
## (`previous`), para não alternar de eixo a cada frame (zigue-zague).
static func cardinal(input: Vector2, previous: Vector2 = Vector2.ZERO) -> Vector2:
	var has_x := not is_zero_approx(input.x)
	var has_y := not is_zero_approx(input.y)
	if not has_x and not has_y:
		return Vector2.ZERO
	if has_x and has_y:
		# Diagonal: continua no eixo anterior (horizontal se não havia movimento).
		if not is_zero_approx(previous.y):
			has_x = false
		else:
			has_y = false
	if has_x:
		return Vector2(signf(input.x), 0.0)
	return Vector2(0.0, signf(input.y))
