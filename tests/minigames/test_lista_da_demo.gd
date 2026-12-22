extends GutTest
## A lista de brincadeiras da demo: só as cinco prontas aparecem, e o cursor nunca para numa escondida.

func test_so_as_cinco_prontas_aparecem():
	assert_eq(MinigameModel.playable(), [0, 1, 2, 3, 9])
	assert_eq(MinigameModel.NAMES.size(), 10, "o código das outras continua no jogo")

func test_cursor_do_hub_pula_as_escondidas_nos_dois_sentidos():
	var screen := MinigameScreen.new()
	add_child_autofree(screen)
	await wait_physics_frames(2)
	screen.open()
	assert_eq(screen.hub_cursor, 0)
	var seen: Array[int] = []
	for i in 6:
		seen.append(screen.hub_cursor)
		screen.hub_cursor = screen._hub_step(1)
	assert_eq(seen, [0, 1, 2, 3, 9, 0], "depois do equilíbrio vem as bolhas de sabão e volta ao gol")
	screen.hub_cursor = 0
	assert_eq(screen._hub_step(-1), 9, "voltando do primeiro vai para o último")
	for i in MinigameModel.HIDDEN:
		assert_false(i in MinigameModel.playable())
