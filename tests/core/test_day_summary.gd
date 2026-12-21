extends GutTest

func test_titulo_tem_o_numero_do_dia():
	var s := DaySummary.build(&"sunset", 3, 1.0, {}, ChineloQuest.IDLE)
	assert_eq(s.title, "Fim do dia 3")

func test_motivo_muda_a_fala_da_mae():
	var a := DaySummary.build(&"sunset", 1, 1.0, {}, ChineloQuest.IDLE)
	var b := DaySummary.build(&"patience", 1, 0.0, {}, ChineloQuest.IDLE)
	assert_string_contains(a.lines[0], "Escureceu")
	assert_string_contains(b.lines[0], "perdeu a paciência")

func test_mostra_paciencia_em_porcentagem():
	var s := DaySummary.build(&"sunset", 1, 0.625, {}, ChineloQuest.IDLE)
	assert_true("Paciência da mãe: 63%" in s.lines)

func test_bolso_vazio_e_com_itens():
	var vazio := DaySummary.build(&"sunset", 1, 1.0, {}, ChineloQuest.IDLE)
	assert_true("No bolso: nada" in vazio.lines)
	var cheio := DaySummary.build(&"sunset", 1, 1.0, {&"prego": 2}, ChineloQuest.IDLE)
	assert_true("No bolso: Prego ×2" in cheio.lines)

func test_estado_do_chinelo():
	assert_true("Chinelo: inteiro" in DaySummary.build(&"sunset", 1, 1.0, {}, ChineloQuest.IDLE).lines)
	assert_true("Chinelo: consertado!" in DaySummary.build(&"sunset", 1, 1.0, {}, ChineloQuest.FIXED).lines)
	assert_string_contains("\n".join(DaySummary.build(&"sunset", 1, 1.0, {}, ChineloQuest.BROKEN).lines), "arrebentado")

func test_motivo_casa_tem_fala_propria():
	var s := DaySummary.build(&"home", 1, 0.5, {}, ChineloQuest.IDLE)
	assert_string_contains(s.lines[0], "quando a mãe chamou")
