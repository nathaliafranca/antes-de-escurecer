extends GutTest
## Arte nova dos NPCs (PR #26): medidas do contrato, retratos, expressões, animação e olhar.

const NPCS := [&"mae", &"avo", &"vendeiro"]
const STREET := preload("res://src/world/street.tscn")

func test_sprites_de_adulto_24x40_quatro_direcoes():
	for n in NPCS:
		assert_eq(NpcCatalog.idle(n).get_size(), Vector2(24, 160), "%s parado" % n)
		for outfit in [&"sol", &"tarde"]:
			assert_eq(NpcCatalog.breathe(n, outfit).get_size(), Vector2(96, 160), "%s respirar %s" % [n, outfit])
			assert_eq(NpcCatalog.walk(n, outfit).get_size(), Vector2(96, 160), "%s andar %s" % [n, outfit])

func test_retratos_48x48_e_folha_de_expressoes():
	for n in NPCS:
		assert_eq(DialogSpeakers.portrait(n).get_size(), Vector2(48, 48), str(n))
		var sheet: Texture2D = load(DialogSpeakers.lookup(n)["expressions"])
		assert_eq(sheet.get_size(), Vector2(144, 48), str(n))

func test_cada_personagem_tem_o_proprio_retrato_e_nome():
	var seen := {}
	for n in NPCS:
		var info := DialogSpeakers.lookup(n)
		assert_false(info.is_empty(), str(n))
		assert_false(seen.has(info["portrait"]), "retrato repetido")
		seen[info["portrait"]] = true
	assert_eq(DialogSpeakers.lookup(&"vendeiro")["name"], "Seu Zé")

func test_expressao_muda_o_quadro_do_retrato_e_normal_e_o_retrato_inteiro():
	var normal := DialogSpeakers.portrait(&"mae")
	var serio := DialogSpeakers.portrait(&"mae", &"serio") as AtlasTexture
	var alegre := DialogSpeakers.portrait(&"mae", &"alegre") as AtlasTexture
	assert_eq(DialogSpeakers.portrait(&"mae", &"normal"), normal)
	assert_eq(serio.region.position.x, 48.0)
	assert_eq(alegre.region.position.x, 96.0)
	assert_eq(DialogSpeakers.portrait(&"mae", &"inexistente"), normal)

func test_fala_com_humor_leva_o_humor_para_a_linha():
	var lines := DialogLine.speech_lines(["\"Oi!\"", "narração"], &"mae", &"alegre")
	assert_eq(lines[0].mood, &"alegre")
	assert_eq(lines[1].mood, &"normal")

func test_os_npcs_dos_interiores_vem_dos_dados():
	for room in [&"casa", &"mercearia"]:
		var data := InteriorData.for_area(room)
		var npcs := 0
		for item in data.props:
			if item.kind == "npc":
				npcs += 1
				assert_true(NpcCatalog.has(item.id), "arte nova para %s" % item.id)
		assert_gt(npcs, 0, str(room))

func test_npc_respira_olha_para_quem_fala_e_anda():
	var actor := NpcActor.new()
	add_child_autofree(actor)
	actor.setup(NpcCatalog.idle(&"mae"), NpcCatalog.FRAME)
	actor.set_animation(NpcCatalog.breathe(&"mae"), NpcCatalog.walk(&"mae"))
	assert_eq(actor.current_row(), SpriteDirection.DOWN)
	actor.face_toward(actor.global_position + Vector2(40, 0))
	assert_eq(actor.current_row(), SpriteDirection.RIGHT)
	var before := actor.current_column()
	actor._process(0.4)
	assert_ne(actor.current_column(), before, "respira: o quadro muda com o tempo")
	actor.set_walking(true)
	assert_true(actor.is_walking())
	actor.set_walking(false)
	assert_false(actor.is_walking())

func test_roupa_b_disponivel_sem_mudar_codigo():
	NpcCatalog.variant = &"tarde"
	var tex := NpcCatalog.breathe(&"avo")
	NpcCatalog.variant = &"sol"
	assert_true(tex.resource_path.ends_with("npc_avo_tarde_respirar.png"))
	assert_true(NpcCatalog.breathe(&"avo").resource_path.ends_with("npc_avo_sol_respirar.png"))
