extends GutTest

func test_ordem_das_linhas_do_contrato():
	assert_eq(SpriteDirection.row_for(Vector2.DOWN), 0)
	assert_eq(SpriteDirection.row_for(Vector2.LEFT), 1)
	assert_eq(SpriteDirection.row_for(Vector2.RIGHT), 2)
	assert_eq(SpriteDirection.row_for(Vector2.UP), 3)

func test_sem_direcao_olha_para_baixo():
	assert_eq(SpriteDirection.row_for(Vector2.ZERO), 0)

func test_diagonal_cai_no_eixo_dominante():
	assert_eq(SpriteDirection.row_for(Vector2(0.9, 0.2)), SpriteDirection.RIGHT)
	assert_eq(SpriteDirection.row_for(Vector2(-0.2, -0.9)), SpriteDirection.UP)
