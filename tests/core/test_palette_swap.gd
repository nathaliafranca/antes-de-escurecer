extends GutTest

func _img(colors: Array) -> Image:
	var img := Image.create(colors.size(), 1, false, Image.FORMAT_RGBA8)
	for i in colors.size():
		img.set_pixel(i, 0, colors[i])
	return img

func test_troca_as_chaves_pela_rampa():
	var src := _img([Color("FF80FF"), Color("C040C0")])
	var out := PaletteSwap.apply(src, PackedColorArray([Color("FF80FF"), Color("C040C0")]),
			PackedColorArray([Color("D98C61"), Color("98563B")]))
	assert_eq(out.get_pixel(0, 0).to_html(false).to_upper(), "D98C61")
	assert_eq(out.get_pixel(1, 0).to_html(false).to_upper(), "98563B")

func test_cores_que_nao_sao_chave_ficam_iguais():
	var src := _img([Color("123456")])
	var out := PaletteSwap.apply(src, PackedColorArray([Color("FF80FF")]), PackedColorArray([Color("000000")]))
	assert_eq(out.get_pixel(0, 0).to_html(false).to_upper(), "123456")

func test_transparencia_e_preservada():
	var src := _img([Color(1, 0.5, 1, 0.0)])
	var out := PaletteSwap.apply(src, PackedColorArray([Color("FF80FF")]), PackedColorArray([Color("D98C61")]))
	assert_eq(out.get_pixel(0, 0).a, 0.0)

func test_nao_altera_a_imagem_original():
	var src := _img([Color("FF80FF")])
	PaletteSwap.apply(src, PackedColorArray([Color("FF80FF")]), PackedColorArray([Color("D98C61")]))
	assert_eq(src.get_pixel(0, 0).to_html(false).to_upper(), "FF80FF")

func test_rampas_de_tamanhos_diferentes_nao_trocam_nada():
	var src := _img([Color("FF80FF")])
	var out := PaletteSwap.apply(src, PackedColorArray([Color("FF80FF"), Color("C040C0")]), PackedColorArray([Color("D98C61")]))
	assert_eq(out.get_pixel(0, 0).to_html(false).to_upper(), "FF80FF")
	assert_push_error("PaletteSwap")
