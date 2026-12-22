extends GutTest
## Energia e paciência ao longo de um dia (proposta do Codex): acorda com 72, café até 92, brincadeiras
## custam 4, doces e água recuperam pouco; paciência cai 5 por hora na rua e uma tarefa devolve 8.

func before_each():
	GameSettings.run_intro = false
	GameSettings.start_day_at_home = true
	GameState.start_new_game()

func after_each():
	GameSettings.start_day_at_home = false
	GameState.start_new_game()

func test_acorda_com_72_e_o_cafe_leva_a_92():
	assert_eq(GameState.energy.value, 72.0)
	GameState.energy.recover(GameState.BALANCE.energy_food)
	assert_eq(GameState.energy.value, 92.0)

func test_o_dia_seguinte_tambem_acorda_com_72():
	GameState.energy.value = 5.0
	GameState.start_new_day()
	assert_eq(GameState.energy.value, 72.0)

func test_sessenta_segundos_andando_e_duas_brincadeiras_nao_esgotam():
	var start := GameState.energy.value
	GameState.energy.drain_walk(60.0)
	assert_almost_eq(GameState.energy.value, start - 60.0 * GameState.BALANCE.energy_walk_drain, 0.01)
	GameState.energy.spend(MinigameScreen.ENERGY_COST)
	GameState.energy.spend(MinigameScreen.ENERGY_COST)
	assert_almost_eq(GameState.energy.value, 72.0 - 15.0 - 8.0, 0.01)
	assert_gt(GameState.energy.value, 25.0, "uma tarde tranquila não esgota")

func test_recuperacoes_sao_pequenas():
	var b := GameState.BALANCE
	assert_lte(b.energy_water, 6.0)
	assert_lte(b.energy_sweet, 6.0)
	assert_lte(b.energy_popsicle, 10.0)
	assert_lte(b.energy_mango, 12.0)
	assert_lte(b.energy_food, 20.0)
	assert_eq(MinigameScreen.ENERGY_COST, 4.0)

func test_um_dia_inteiro_de_andanca_e_brincadeira_nao_zera_a_barra_com_comida():
	var e := GameState.energy
	e.recover(GameState.BALANCE.energy_food)                        # café
	for hour in 8:
		e.drain_walk(20.0)                                          # 20 s andando por hora de jogo
		if hour == 2 or hour == 5:
			e.spend(MinigameScreen.ENERGY_COST)
		if hour == 3:
			e.recover(GameState.BALANCE.energy_popsicle)
		if hour == 4:
			e.recover(GameState.BALANCE.energy_food)               # o lanche
	assert_gt(e.value, 0.0, "sobrou energia no fim do dia")
	assert_lt(e.value, 92.0, "mas a barra mexeu")

func test_paciencia_cai_5_por_hora_na_rua_e_uma_tarefa_devolve_8():
	GameState.morning.reset(false)
	GameState.night.reset()
	GameState.area = &"rua"
	var p := GameState.patience
	p.reset(100.0)
	GameState.call("_on_time_changed", 9 * 60)
	p.reset(100.0)
	for minute in range(1, 4 * 60 + 1):
		GameState.call("_on_time_changed", 9 * 60 + minute)
	assert_almost_eq(p.value, 80.0, 0.5, "4 horas na rua: -20")
	p.change(GameState.BALANCE.chore_patience_reward, &"ajudou")
	assert_almost_eq(p.value, 88.0, 0.5, "uma tarefa: +8 (88)")

func test_paciencia_nao_cai_dentro_de_casa_nem_a_noite():
	GameState.morning.reset(false)
	GameState.area = &"casa"
	var p := GameState.patience
	p.reset(100.0)
	GameState.call("_on_time_changed", 9 * 60)
	for minute in range(1, 121):
		GameState.call("_on_time_changed", 9 * 60 + minute)
	assert_eq(p.value, 100.0, "dentro de casa não perde")
	GameState.area = &"rua"
	GameState.night.start()
	GameState.call("_on_time_changed", 12 * 60)
	for minute in range(1, 121):
		GameState.call("_on_time_changed", 12 * 60 + minute)
	assert_eq(p.value, 100.0, "na rotina da noite também não")

func test_dia_sem_tarefas_e_chamado_ignorado_custam_so_o_que_deve():
	GameState.morning.reset(false)
	GameState.area = &"rua"
	var p := GameState.patience
	p.reset(100.0)
	GameState.summons_schedule.clear()
	GameState.start_summons(&"lixo")
	GameState.tick_summons(1000.0)                                   # ignorou o chamado de fora
	assert_almost_eq(p.value, 100.0 - GameState.BALANCE.summons_ignored_penalty, 0.5)
