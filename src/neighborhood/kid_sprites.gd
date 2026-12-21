class_name KidSprites
extends RefCounted
## Sprite de outra criança (os amigos no portão) montado a partir das camadas do jogador, com
## outras cores de pele e cabelo. Resultado: folha parada 24×128 (4 direções), pronta para NpcActor.

static func idle_sheet(appearance: PlayerAppearance, skin: PackedColorArray, hair: PackedColorArray) -> Texture2D:
	return sheet(appearance, skin, hair, &"idle")

## Folha andando 96×128 (4 quadros × 4 direções) ou parada 24×128, montada das camadas.
static func sheet(appearance: PlayerAppearance, skin: PackedColorArray, hair: PackedColorArray, pose: StringName) -> Texture2D:
	var width := 96 if pose == &"walk" else 24
	var out := Image.create(width, 128, false, Image.FORMAT_RGBA8)
	for layer in appearance.layers:
		var tex: Texture2D = layer.walk if pose == &"walk" else layer.idle
		if tex == null:
			continue
		var img := tex.get_image()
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
		out.blend_rect(img, Rect2i(0, 0, width, 128), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)

## Folha 96×128 de um clipe (ex.: dormir) montada só com as camadas pedidas, com as cores da escolha.
static func clip_sheet(appearance: PlayerAppearance, clip: StringName, layer_ids: Array) -> Texture2D:
	var out := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	for layer in appearance.layers:
		if layer.id not in layer_ids:
			continue
		var tex: Texture2D = layer.clips.get(clip)
		if tex == null:
			continue
		var img := tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var targets := appearance.targets_for(layer.ramp)
		if not targets.is_empty():
			img = PaletteSwap.apply(img, CharacterPalette.keys_for(layer.ramp), targets)
		out.blend_rect(img, Rect2i(0, 0, 96, 128), Vector2i.ZERO)
	return ImageTexture.create_from_image(out)
