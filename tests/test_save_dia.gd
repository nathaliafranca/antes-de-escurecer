extends GutTest
## O save guarda o dia, a hora, a chuva, os chamados e a paciência.

func before_each():
	SaveStore.path = "user://teste_dia.json"      # nunca o save de verdade
	SaveStore.delete()
	GameSettings.run_intro = false
	GameSettings.persist_progress = false
	GameState.start_new_game()

func after_each():
	GameSettings.persist_progress = false
	SaveStore.delete()
	SaveStore.path = SaveStore.DEFAULT_PATH
	GameState.start_new_game()

func test_dia_hora_e_chuva_voltam_do_save():
	GameState.start_new_day()
	GameState.start_new_day()
	GameClock.restore(15.0 * 60.0)
	GameState.weather.start(30.0)
	GameState.patience.reset(42.0)
	GameState.rain_start_minute = -1
	GameState.used_call_reasons.append(&"vo_plantas")
	GameState.condition.hurt_toe()
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	GameState.start_new_game()
	assert_eq(GameState.day, 1)
	GameState.import_progress(data)
	assert_eq(GameState.day, 3)
	assert_eq(int(GameClock.model.minutes), 15 * 60)
	assert_true(GameState.weather.raining)
	assert_almost_eq(GameState.weather.remaining, 30.0, 0.01)
	assert_eq(GameState.patience.value, 42.0)
	assert_true(&"vo_plantas" in GameState.used_call_reasons)
	assert_true(GameState.condition.toe_hurt)

func test_save_antigo_sem_dia_continua_carregando():
	GameState.start_new_game()
	GameState.import_progress({"beans": true})
	assert_eq(GameState.day, 1)
	assert_true(GameState.house.beans_discovered)

func test_salva_a_cada_meia_hora_e_ao_virar_o_dia():
	GameSettings.persist_progress = true
	GameClock.restore(9.0 * 60.0)
	EventBus.time_changed.emit(9 * 60 + 30)
	var d := SaveStore.read()
	assert_true(d.has("day_state"), "salvou na meia hora")
	SaveStore.delete()
	GameState.start_new_day()
	assert_eq(int(SaveStore.read().get("day_state", {}).get("day", 0)), 2)
	SaveStore.delete()

func test_hora_salva_nao_dispara_chamado_nem_chuva_de_novo():
	GameState.rain_start_minute = 11 * 60
	GameClock.restore(12.0 * 60.0)
	GameState.weather.reset()
	var data: Dictionary = JSON.parse_string(JSON.stringify(GameState.export_progress()))
	data["day_state"]["rain_start"] = -1
	data["day_state"]["raining"] = false
	GameState.start_new_game()
	GameState.import_progress(data)
	assert_false(GameState.weather.raining)
	assert_false(GameState.summons.active)
