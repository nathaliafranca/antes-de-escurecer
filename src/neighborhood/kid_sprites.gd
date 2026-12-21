class_name KidSprites
extends RefCounted
## Sprite de outra criança (os amigos no portão) montado a partir das camadas do jogador, com
## outras cores de pele e cabelo. Resultado: folha parada 24×128 (4 direções), pronta para NpcActor.

static func idle_sheet(appearance: PlayerAppearance, skin: PackedColorArray, hair: PackedColorArray) -> Texture2D:
	var out := Image.create(24, 128, false, Image.FORMAT_RGBA8)
	for layer in appearance.layers:
		if layer.idle == null:
			continue
		var img := layer.idle.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var targets := PackedColorArray()
		match layer.ramp:
			&"skin":
				targets = skin
			&"hair":
				targets = hair
			&"eyes":
				targets = appearance.eye_ramp
		if not targets.is_empty():
			img = PaletteSwap.apply(img, CharacterPalette.keys_for(layer.ramp), targets)
		out.blend_rect(img, Rect2i(0, 0, 24, 128), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)
