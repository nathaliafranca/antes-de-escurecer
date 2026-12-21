class_name StreetScenery
extends RefCounted
## Constrói o cenário da rua (fachadas, postes, fios, árvores, objetos) a partir de
## data/street/scenery.json, gerado por tools/build_street.py com a arte do Codex.
##
## Camadas (a rua inteira é y-sort, e o jogador é irmão destes nós):
##   ground   → `Decals`: acima do piso e abaixo de tudo (capim, margaridas, terra batida)
##   entities → sprites com colisão nos pés (footprint), em y-sort com o jogador
##   roof     → filhos da construção (caixa d'água, antena): acompanham o prédio
##   overhead → `Overhead`: acima do jogador, sem colisão (fios, pipas e copas das árvores)

const DATA_PATH := "res://data/street/scenery.json"
const DECAL_Z := -2
const OVERHEAD_Z := 10

static func load_data(path: String = DATA_PATH) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cenário não encontrado: %s" % path)
		return {}
	var raw = JSON.parse_string(file.get_as_text())
	return raw if typeof(raw) == TYPE_DICTIONARY else {}

## Cria os nós sob `root` (o Street). Devolve:
##   nodes    todos os nós criados no nível de `root` (para guardar/restaurar ao trocar de área)
##   sprites  id → Sprite2D de cada entidade
##   decals, overhead  os dois nós de camada
static func populate(data: Dictionary, root: Node2D) -> Dictionary:
	var decals := Node2D.new()
	decals.name = "Decals"
	decals.z_index = DECAL_Z
	var overhead := Node2D.new()
	overhead.name = "Overhead"
	overhead.z_index = OVERHEAD_Z
	root.add_child(decals)
	root.add_child(overhead)
	var nodes: Array[Node] = [decals, overhead]
	var sprites := {}
	var roofs: Array[Dictionary] = []
	for obj in data.get("objects", []):
		match obj.layer:
			"ground":
				decals.add_child(_sprite(obj.texture, obj))
			"overhead":
				overhead.add_child(_sprite(obj.texture, obj))
			"roof":
				roofs.append(obj)
			_:
				var entity := _entity(obj, data)
				root.add_child(entity)
				nodes.append(entity)
				sprites[obj.id] = entity
				if obj.overhead != null:
					var canopy := _sprite(obj.overhead, obj)
					canopy.name = "%s_copa" % obj.id
					overhead.add_child(canopy)
	for roof in roofs:
		var host := _building_under(roof, sprites, data)
		var piece := _sprite(roof.texture, roof)
		if host != null:
			piece.position = Vector2(_v(roof.base)) - host.position
			host.add_child(piece)
		else:
			root.add_child(piece)
			nodes.append(piece)
	return {"nodes": nodes, "sprites": sprites, "decals": decals, "overhead": overhead}

## Deslocamento do canto superior esquerdo do PNG em relação à origem (a base do objeto).
static func offset_of(obj: Dictionary) -> Vector2:
	var size := _v(obj.canvas)
	if obj.origin == "bottom_left":
		return Vector2(0, -size.y)
	return Vector2(-(size.x / 2), -size.y)     # largura par: origem no pixel central

static func _sprite(texture_path: String, obj: Dictionary) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = obj.id
	sprite.texture = load(texture_path)
	sprite.centered = false
	sprite.offset = offset_of(obj)
	sprite.position = Vector2(_v(obj.base))
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return sprite

static func _entity(obj: Dictionary, data: Dictionary) -> Sprite2D:
	var sprite := _sprite(obj.texture, obj)
	var shapes: Array[Rect2] = []   # retângulos de colisão no espaço local do sprite
	if obj.footprint != null:
		var f: Dictionary = obj.footprint
		shapes.append(Rect2(offset_of(obj) + Vector2(f.x, f.y), Vector2(f.w, f.h)))
	if obj.supports != null:
		for r in obj.supports:    # suportes [x, y, w, h] em pixels GLOBAIS (varal)
			shapes.append(Rect2(Vector2(r[0], r[1]) - Vector2(_v(obj.base)), Vector2(r[2], r[3])))
	if not shapes.is_empty():
		var body := StaticBody2D.new()
		body.name = "Body"
		for rect in shapes:
			var shape := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = rect.size
			shape.shape = box
			shape.position = rect.get_center()
			body.add_child(shape)
		sprite.add_child(body)
	if obj.shadow != null:
		var shadow := Sprite2D.new()
		shadow.name = "Shadow"
		shadow.texture = load(data.shadow_textures[obj.shadow])
		shadow.modulate.a = data.shadow_opacity
		shadow.show_behind_parent = true     # a sombra fica atrás do próprio objeto
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.add_child(shadow)
	return sprite

## A construção (origem no canto inferior esquerdo) que contém o ponto-base do telhado.
static func _building_under(roof: Dictionary, sprites: Dictionary, data: Dictionary) -> Sprite2D:
	var point := Vector2(_v(roof.base)) - Vector2(0, 1)
	for obj in data.objects:
		if obj.layer != "entities" or obj.origin != "bottom_left":
			continue
		var rect := Rect2(Vector2(_v(obj.base)) + offset_of(obj), Vector2(_v(obj.canvas)))
		if rect.has_point(point):
			return sprites.get(obj.id)
	return null

static func _v(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))
