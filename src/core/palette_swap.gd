class_name PaletteSwap
extends RefCounted
## Troca de paleta (lógica pura): substitui as cores-chave de uma imagem pelas de uma rampa.
## Faz na CPU, ao carregar: é testável sem janela e igual em qualquer renderizador.

## Devolve uma cópia de `src` com `keys[i]` trocada por `targets[i]`. Pixels transparentes
## e cores que não são chave ficam como estão.
static func apply(src: Image, keys: PackedColorArray, targets: PackedColorArray) -> Image:
	var img := src.duplicate() as Image
	img.convert(Image.FORMAT_RGBA8)
	if keys.size() != targets.size():
		push_error("PaletteSwap: %d chaves para %d cores" % [keys.size(), targets.size()])
		return img
	var map := {}
	for i in keys.size():
		map[_pack(keys[i])] = targets[i]
	for y in img.get_height():
		for x in img.get_width():
			var px := img.get_pixel(x, y)
			if px.a == 0.0:
				continue
			var replacement = map.get(_pack(px))
			if replacement != null:
				img.set_pixel(x, y, Color(replacement.r, replacement.g, replacement.b, px.a))
	return img

static func _pack(c: Color) -> int:
	return (c.r8 << 16) | (c.g8 << 8) | c.b8
