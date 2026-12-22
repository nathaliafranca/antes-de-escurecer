class_name InteriorData
extends RefCounted
## Dados de uma sala interna (gerados por tools/build_interiors.py a partir da arte do Codex).
## Coordenadas em pixels locais da sala; `offset` é onde a sala fica na tela de 480×270.

var id: StringName = &""
var size := Vector2i.ZERO
var offset := Vector2.ZERO
var spawn := Vector2.ZERO
var exit_rect := Rect2()
var floor_rect := Rect2()
var tileset_path := ""
var grid: Array = []
## Cada item: {id, kind ("prop"|"npc"), asset, base: Vector2, canvas: Vector2i,
##             footprint: Rect2 (canvas), frame: Vector2i (npc), interaction_id, interaction_rect: Rect2}
var props: Array[Dictionary] = []
## Salas desenhadas numa imagem só (ex.: o quarto): fundo 480×270 sem tiles, retângulos sólidos e
## saídas laterais {rect, to, spawn}. Sem `exits`, a sala usa a saída de baixo para a rua.
var backdrop := ""
## A imagem do fundo é do tamanho da sala (192×136, p. ex.) e fica em (0,0) local, não na tela inteira.
var backdrop_local := false
var blocks: Array[Rect2] = []
var exits: Array[Dictionary] = []

static func for_area(area_id: StringName) -> InteriorData:
	return load_file("res://data/interiors/%s.json" % area_id)

static func load_file(path: String) -> InteriorData:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Sala não encontrada: %s" % path)
		return null
	var raw = JSON.parse_string(file.get_as_text())
	if typeof(raw) != TYPE_DICTIONARY:
		push_error("JSON inválido: %s" % path)
		return null
	return from_dict(raw)

static func from_dict(raw: Dictionary) -> InteriorData:
	var d := InteriorData.new()
	d.id = StringName(raw.get("id", ""))
	d.size = _v2i(raw["size"])
	d.offset = Vector2(_v2i(raw["offset"]))
	d.spawn = Vector2(_v2i(raw["spawn"]))
	d.exit_rect = _rect(raw["exit"]) if raw.has("exit") else Rect2()
	d.floor_rect = _rect(raw["floor"])
	d.tileset_path = raw.get("tileset", "")
	d.grid = raw.get("grid", [])
	d.backdrop = raw.get("backdrop", "")
	d.backdrop_local = bool(raw.get("backdrop_local", false))
	for b in raw.get("blocks", []):
		d.blocks.append(_rect(b))
	for e in raw.get("exits", []):
		d.exits.append({"rect": _rect(e["rect"]), "to": StringName(e["to"]), "spawn": Vector2(_v2i(e["spawn"]))})
	for p in raw.get("props", []):
		var item := {
			"id": StringName(p["id"]),
			"kind": p["kind"],
			"asset": p["asset"],
			"base": Vector2(_v2i(p["base"])),
			"canvas": _v2i(p["canvas"]),
			"interaction_id": &"",
			"interaction_rect": Rect2(),
		}
		if p.has("footprint"):
			var f: Dictionary = p["footprint"]
			item["footprint"] = Rect2(f["x"], f["y"], f["w"], f["h"])
		if p.has("frame"):
			item["frame"] = _v2i(p["frame"])
		if p.get("interaction") != null:
			item["interaction_id"] = StringName(p["interaction"]["id"])
			item["interaction_rect"] = _rect(p["interaction"]["rect"])
		d.props.append(item)
	return d

static func _v2i(a: Array) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1]))

static func _rect(a: Array) -> Rect2:
	return Rect2(a[0], a[1], a[2], a[3])
