extends GutTest

var t: Typewriter

func before_each():
	t = Typewriter.new()

func test_comeca_sem_nada_visivel():
	t.start(10, 40.0)
	assert_eq(t.visible, 0)
	assert_false(t.is_done())

func test_revela_na_velocidade_pedida():
	t.start(100, 40.0)
	t.advance(0.5)
	assert_eq(t.visible, 20)
	t.advance(0.5)
	assert_eq(t.visible, 40)

func test_acumula_fracoes_de_quadro():
	t.start(100, 40.0)
	for i in 10:
		t.advance(0.01)    # 0,4 caractere por quadro
	assert_eq(t.visible, 4)

func test_nunca_passa_do_total_e_termina():
	t.start(5, 40.0)
	t.advance(10.0)
	assert_eq(t.visible, 5)
	assert_true(t.is_done())

func test_completar_mostra_tudo():
	t.start(50, 40.0)
	t.complete()
	assert_true(t.is_done())
	assert_eq(t.visible, 50)

func test_velocidade_zero_mostra_tudo_na_hora():
	t.start(30, 0.0)
	assert_true(t.is_done())

func test_texto_vazio_ja_esta_pronto():
	t.start(0, 40.0)
	assert_true(t.is_done())
