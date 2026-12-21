extends GutTest

# medidor falso: 6 px por caractere, para testar sem depender da fonte
var measure := func(s: String) -> float: return s.length() * 6.0

func test_texto_curto_cabe_numa_linha():
	assert_eq(DialogPaginator.wrap_lines("Oi, tudo bem?", measure, 200.0), ["Oi, tudo bem?"])

func test_quebra_por_palavra():
	# 54 px = 9 caracteres
	assert_eq(DialogPaginator.wrap_lines("uma casa bem bonita", measure, 54.0), ["uma casa", "bem", "bonita"])

func test_palavra_maior_que_a_largura_e_partida():
	var lines := DialogPaginator.wrap_lines("abcdefghijklmnop", measure, 60.0)
	assert_gt(lines.size(), 1)
	for l in lines:
		assert_lte(measure.call(l), 60.0)
	assert_eq("".join(lines), "abcdefghijklmnop", "nenhuma letra se perde")

func test_quebra_de_linha_explicita():
	assert_eq(DialogPaginator.wrap_lines("a\nb", measure, 200.0), ["a", "b"])

func test_espacos_repetidos_nao_geram_linhas_vazias():
	assert_eq(DialogPaginator.wrap_lines("a    b", measure, 200.0), ["a b"])

func test_duas_linhas_por_pagina():
	var pages := DialogPaginator.paginate("um dois tres quatro cinco seis", measure, 36.0, 2)
	assert_gt(pages.size(), 1)
	for p in pages:
		assert_lte(p.split("\n").size(), 2)

func test_paginas_juntas_tem_todo_o_texto():
	var text := "uma historia bem comprida para precisar de varias paginas na caixa"
	var pages := DialogPaginator.paginate(text, measure, 60.0, 2)
	assert_eq(" ".join(PackedStringArray(pages)).replace("\n", " "), text)

func test_texto_vazio_e_uma_pagina_vazia():
	assert_eq(DialogPaginator.paginate("", measure, 60.0), [""])

func test_com_a_fonte_varanda_a_largura_util_quebra_em_duas_linhas():
	var font := load("res://assets/fonts/varanda.fnt") as Font
	var m := DialogPaginator.font_measure(font, 12)
	assert_gt(m.call("Pão, ação e coração"), 0.0, "a fonte mede acentos pt-BR")
	var curta := DialogPaginator.paginate("Oi, meu bem! Leva esse saco de lixo pra lixeira da rua, por favor.", m, 358.0, 2)
	assert_eq(curta.size(), 1)
	var texto := "Oi, meu bem! Leva esse saco de lixo pra lixeira da rua, por favor, e volta logo antes que escureça, que eu já te chamei duas vezes hoje."
	var pages := DialogPaginator.paginate(texto, m, 358.0, 2)
	assert_eq(pages.size(), 1, "cabe em duas linhas")
	assert_eq(pages[0].split("\n").size(), 2)
	for line in pages[0].split("\n"):
		assert_lte(m.call(line), 358.0)
