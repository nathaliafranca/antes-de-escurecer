class_name PaletteSwap
extends RefCounted
## Troca de paleta (lógica pura): substitui as cores-chave de uma imagem pelas de uma rampa.
## Faz na CPU, ao carregar: é testável sem janela e igual em qualquer renderizador.

## Devolve uma cópia de `src` com `keys[i]` trocada por `targets[i]`. Pixels transparentes
## e cores que não são chave ficam como estão (a transparência de cada pixel é preservada).
static func apply(src: Image, keys: PackedColorArray, targets: PackedColorArray) -> Image:
	var img := src.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	if keys.size() != targets.size():
		push_error("PaletteSwap: %d chaves para %d cores" % [keys.size(), targets.size()])
		return img
	var map := {}
	for i in keys.size():
		map[_pack(keys[i].r8, keys[i].g8, keys[i].b8)] = _pack(targets[i].r8, targets[i].g8, targets[i].b8)
	var data := img.get_data()    # RGBA8: percorre os bytes (bem mais rápido que pixel a pixel)
	var n := data.size()
	var i := 0
	while i < n:
		if data[i + 3] != 0:
			var target = map.get(_pack(data[i], data[i + 1], data[i + 2]))
			if target != null:
				data[i] = target >> 16
				data[i + 1] = (target >> 8) & 255
				data[i + 2] = target & 255
		i += 4
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)

static func _pack(r: int, g: int, b: int) -> int:
	return (r << 16) | (g << 8) | b
