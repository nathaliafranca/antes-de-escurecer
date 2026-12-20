extends GutTest

func test_sem_entrada_nao_move():
	assert_eq(MovementRules.cardinal(Vector2.ZERO), Vector2.ZERO)

func test_quatro_direcoes():
	assert_eq(MovementRules.cardinal(Vector2.LEFT), Vector2.LEFT)
	assert_eq(MovementRules.cardinal(Vector2.RIGHT), Vector2.RIGHT)
	assert_eq(MovementRules.cardinal(Vector2.UP), Vector2.UP)
	assert_eq(MovementRules.cardinal(Vector2.DOWN), Vector2.DOWN)

func test_entrada_analogica_vira_cardinal_unitario():
	assert_eq(MovementRules.cardinal(Vector2(0.4, 0.0)), Vector2.RIGHT)

func test_diagonal_nunca_e_retornada():
	var r := MovementRules.cardinal(Vector2(0.7, 0.7), Vector2.RIGHT)
	assert_true(is_zero_approx(r.x) or is_zero_approx(r.y))

func test_diagonal_mantem_o_eixo_anterior():
	assert_eq(MovementRules.cardinal(Vector2(0.7, 0.7), Vector2.RIGHT), Vector2.RIGHT)
	assert_eq(MovementRules.cardinal(Vector2(-0.7, 0.7), Vector2.DOWN), Vector2.DOWN)

func test_diagonal_e_estavel_entre_frames():
	var dir := MovementRules.cardinal(Vector2(0.7, 0.7), Vector2.DOWN)
	for i in 5:
		assert_eq(MovementRules.cardinal(Vector2(0.7, 0.7), dir), dir)
