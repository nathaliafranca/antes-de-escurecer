extends GutHookScript
## Antes de rodar os testes: diálogos aparecem inteiros (sem digitação gradual), para que os
## testes antigos contem cada E como "avançar". Os testes de digitação ligam a velocidade.

func run() -> void:
	GameSettings.dialog_chars_per_second = 0.0
	GameSettings.persist_progress = false
	GameSettings.run_intro = false
	GameSettings.title_enabled = false
	GameSettings.choose_character = false
	GameSettings.album_auto_open = false
	GameSettings.snack_animations = false
	GameSettings.start_day_at_home = false
	GameSettings.daily_greetings = false
	GameSettings.cutscene_time_scale = 40.0     # cenas rápidas nos testes (o tempo real é testado à parte)
