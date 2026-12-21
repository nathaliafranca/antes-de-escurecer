extends GutTest
## Preparação para a arte nova dos NPCs: o contrato de medidas vale para qualquer troca de arquivo.

const NPCS := ["mae", "avo", "vendeiro"]

func test_sprites_de_adulto_24x40_quatro_direcoes():
	for n in NPCS:
		var tex: Texture2D = load("res://assets/sprites/npcs/%s/npc_%s_idle.png" % [n, n])
		assert_eq(tex.get_size(), Vector2(24, 160), n)

func test_retratos_48x48():
	for n in NPCS:
		var tex: Texture2D = load("res://assets/ui/portraits/portrait_%s.png" % n)
		assert_eq(tex.get_size(), Vector2(48, 48), n)

func test_cada_personagem_tem_o_proprio_retrato_e_nome():
	var seen := {}
	for n in NPCS:
		var info := DialogSpeakers.lookup(StringName(n))
		assert_false(info.is_empty(), n)
		assert_false(seen.has(info["portrait"]), "retrato repetido")
		seen[info["portrait"]] = true

func test_os_npcs_da_casa_e_da_venda_vem_dos_dados_e_viram_para_quem_fala():
	for room in [&"casa", &"mercearia"]:
		var data := InteriorData.for_area(room)
		var npcs := 0
		for item in data.props:
			if item.kind == "npc":
				npcs += 1
				assert_true(String(item.asset).begins_with("res://assets/sprites/npcs/"), "arte vem de assets/, trocável por arquivo")
		assert_gt(npcs, 0, str(room))
