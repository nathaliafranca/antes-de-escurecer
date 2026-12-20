extends GutTest

var rng: RandomNumberGenerator

func before_each():
	rng = RandomNumberGenerator.new()
	rng.seed = 42

func test_gera_a_quantidade_pedida_ordenada_e_no_intervalo():
	var t := SummonsSchedule.generate(rng, 2, 600, 1020, 120)
	assert_eq(t.size(), 2)
	assert_true(t[0] <= t[1])
	for m in t:
		assert_between(m, 600, 1020)

func test_respeita_o_intervalo_minimo():
	for seed_n in 30:
		rng.seed = seed_n
		var t := SummonsSchedule.generate(rng, 3, 600, 1020, 120)
		for i in range(1, t.size()):
			assert_gte(t[i] - t[i - 1], 120, "seed %d" % seed_n)

func test_mesma_semente_mesmo_resultado():
	rng.seed = 7
	var a := SummonsSchedule.generate(rng, 2, 600, 1020, 120)
	rng.seed = 7
	var b := SummonsSchedule.generate(rng, 2, 600, 1020, 120)
	assert_eq(a, b)

func test_impossivel_de_espacar_cai_no_plano_b_previsivel():
	var t := SummonsSchedule.generate(rng, 5, 600, 700, 120)
	assert_eq(t.size(), 5)

func test_zero_chamados_ou_intervalo_invalido():
	assert_eq(SummonsSchedule.generate(rng, 0, 600, 1020, 120).size(), 0)
	assert_eq(SummonsSchedule.generate(rng, 2, 1020, 600, 120).size(), 0)
