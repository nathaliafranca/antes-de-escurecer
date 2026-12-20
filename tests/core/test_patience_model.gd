extends GutTest

var p: PatienceModel

func before_each():
	p = PatienceModel.new(100.0, 100.0)

func test_comeca_no_valor_inicial():
	assert_eq(p.value, 100.0)
	assert_false(p.is_zero())

func test_subtrai_e_soma():
	p.change(-30.0, &"teste")
	assert_eq(p.value, 70.0)
	p.change(10.0)
	assert_eq(p.value, 80.0)

func test_nao_passa_dos_limites():
	p.change(50.0)
	assert_eq(p.value, 100.0)
	p.change(-500.0)
	assert_eq(p.value, 0.0)
	assert_true(p.is_zero())

func test_emite_signal_com_motivo_e_variacao():
	watch_signals(p)
	p.change(-20.0, &"ignorou_chamado")
	assert_signal_emitted_with_parameters(p, "changed", [80.0, -20.0, &"ignorou_chamado"])

func test_nao_emite_quando_nada_muda():
	watch_signals(p)
	p.change(10.0)  # já está no máximo
	assert_signal_not_emitted(p, "changed")

func test_desgaste_por_tempo():
	p.decay(60.0, 5.0)  # 1 hora de jogo, 5 por hora
	assert_almost_eq(p.value, 95.0, 0.001)

func test_ratio():
	p.change(-75.0)
	assert_almost_eq(p.ratio(), 0.25, 0.001)
