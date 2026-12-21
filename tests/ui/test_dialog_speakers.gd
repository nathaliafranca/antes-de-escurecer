extends GutTest

func test_os_tres_personagens_do_pr_12_existem_com_nome_e_identificacao():
	for id in [&"mae", &"avo", &"vendeiro"]:
		var info := DialogSpeakers.lookup(id)
		assert_false(info.is_empty(), String(id))
		assert_ne(info.get("name", ""), "")
		assert_ne(info.get("tag", ""), "")
	assert_eq(DialogSpeakers.lookup(&"mae").name, "Mãe")
	assert_eq(DialogSpeakers.lookup(&"avo").name, "Vó")

func test_retratos_sao_48x48():
	for id in [&"mae", &"avo", &"vendeiro"]:
		var tex := DialogSpeakers.portrait(id)
		assert_not_null(tex, String(id))
		assert_eq(tex.get_size(), Vector2(48, 48))

func test_desconhecido_nao_tem_retrato():
	assert_true(DialogSpeakers.lookup(&"fantasma").is_empty())
	assert_null(DialogSpeakers.portrait(&"fantasma"))
	assert_true(DialogSpeakers.lookup(&"").is_empty())

func test_todo_personagem_que_fala_nos_interiores_tem_retrato():
	for area in [&"casa", &"mercearia"]:
		var room := InteriorData.for_area(area)
		for p in room.props:
			if p.kind == "npc":
				assert_not_null(DialogSpeakers.portrait(p.id), "retrato de %s" % p.id)

func test_vendedor_se_chama_seu_ze_mas_o_id_interno_continua():
	assert_eq(DialogSpeakers.lookup(&"vendeiro")["name"], "Seu Zé")

func test_nenhum_texto_visivel_chama_ele_de_vendedor():
	for path in ["res://data/interiors/mercearia_texts.json", "res://data/dialog/speakers.json"]:
		var text := FileAccess.get_file_as_string(path)
		assert_false(text.to_lower().contains("vendedor"), path)
