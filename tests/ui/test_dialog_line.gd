extends GutTest

func test_narracao_nao_tem_quem_fala():
	var l := DialogLine.narration("Você ganhou um saco de lixo.")
	assert_eq(l.speaker, &"")
	assert_eq(l.text, "Você ganhou um saco de lixo.")

func test_fala_entre_aspas_vira_do_personagem_sem_as_aspas():
	var l := DialogLine.from_raw("\"Oi, meu bem!\"", &"mae")
	assert_eq(l.speaker, &"mae")
	assert_eq(l.text, "Oi, meu bem!")

func test_texto_sem_aspas_ou_com_aspas_no_meio_e_narracao():
	assert_eq(DialogLine.from_raw("(Compras: em breve.)", &"vendeiro").speaker, &"")
	assert_eq(DialogLine.from_raw("A mãe disse: \"Vai!\" e saiu", &"mae").speaker, &"")
	assert_eq(DialogLine.from_raw("\"", &"mae").speaker, &"", "uma aspa sozinha não é fala")

func test_speech_lines_mistura_fala_e_narracao():
	var lines := DialogLine.speech_lines(["\"Leva o lixo.\"", "Você ganhou um saco de lixo."], &"mae")
	assert_eq(lines.size(), 2)
	assert_eq(lines[0].speaker, &"mae")
	assert_eq(lines[1].speaker, &"")

func test_normalize_aceita_texto_antigo_e_dialogline():
	var out := DialogLine.normalize(PackedStringArray(["a", "b"]))
	assert_eq(out.size(), 2)
	assert_eq(out[0].speaker, &"", "diálogos antigos viram narração")
	var mixed := DialogLine.normalize(["a", DialogLine.say(&"avo", "b")])
	assert_eq(mixed[1].speaker, &"avo")
	assert_eq(DialogLine.normalize(null).size(), 0)
	assert_eq(DialogLine.normalize([]).size(), 0)
