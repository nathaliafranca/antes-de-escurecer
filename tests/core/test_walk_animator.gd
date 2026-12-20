extends GutTest

var a: WalkAnimator

func before_each():
	a = WalkAnimator.new()

func test_comeca_no_quadro_zero():
	assert_eq(a.frame, 0)

func test_avanca_um_quadro_a_cada_125ms():
	a.advance(0.124)
	assert_eq(a.frame, 0)
	a.advance(0.002)
	assert_eq(a.frame, 1)

func test_volta_ao_zero_depois_do_quarto_quadro():
	for i in 4:
		a.advance(0.125)
	assert_eq(a.frame, 0)

func test_delta_grande_pula_varios_quadros():
	a.advance(0.26)
	assert_eq(a.frame, 2)

func test_escala_menor_deixa_mais_lento():
	a.advance(0.125, 0.6)
	assert_eq(a.frame, 0)
	a.advance(0.1, 0.6)
	assert_eq(a.frame, 1)

func test_reset_volta_ao_inicio():
	a.advance(0.3)
	a.reset()
	assert_eq(a.frame, 0)
	a.advance(0.1)
	assert_eq(a.frame, 0, "o tempo acumulado também zera")
