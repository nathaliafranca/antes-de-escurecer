extends GutHookScript
## Antes de rodar os testes: diálogos aparecem inteiros (sem digitação gradual), para que os
## testes antigos contem cada E como "avançar". Os testes de digitação ligam a velocidade.

func run() -> void:
	GameSettings.dialog_chars_per_second = 0.0
