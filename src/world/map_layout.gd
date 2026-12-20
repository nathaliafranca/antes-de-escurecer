class_name MapLayout
extends RefCounted
## Lê um mapa em texto (um caractere = um tile). Lógica pura, sem nós de tela.
## Legenda: . grama  = rua  - calçada  # construção (sólida)  T árvore (sólida)
##          P ponto de início do jogador (calçada)
##          a-z letra minúscula = objeto interagível sobre a calçada (ver data/interactables)
##          0-9 dígito = objeto interagível sobre a grama

const TILE_SIZE := 16
const TILES := {".": 0, "=": 1, "-": 2, "#": 3, "T": 4, "P": 2}

var size: Vector2i = Vector2i.ZERO
var spawn: Vector2i = Vector2i.ZERO
var cells: Dictionary = {}  # Vector2i -> índice do tile no atlas
var objects: Array[Dictionary] = []  # {symbol: String, cell: Vector2i}
var errors: Array[String] = []

static func parse(text: String) -> MapLayout:
	var layout := MapLayout.new()
	var lines := text.strip_edges(false, true).split("\n")
	for y in lines.size():
		var line := lines[y].strip_edges(false, true)
		layout.size.x = maxi(layout.size.x, line.length())
		for x in line.length():
			var ch := line[x]
			if ch >= "0" and ch <= "9":
				layout.cells[Vector2i(x, y)] = TILES["."]
				layout.objects.append({"symbol": ch, "cell": Vector2i(x, y)})
				continue
			if ch >= "a" and ch <= "z":
				layout.cells[Vector2i(x, y)] = TILES["-"]
				layout.objects.append({"symbol": ch, "cell": Vector2i(x, y)})
				continue
			if not TILES.has(ch):
				layout.errors.append("Caractere desconhecido '%s' em (%d,%d)" % [ch, x, y])
				continue
			layout.cells[Vector2i(x, y)] = TILES[ch]
			if ch == "P":
				layout.spawn = Vector2i(x, y)
	layout.size.y = lines.size()
	return layout

static func load_file(path: String) -> MapLayout:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Não foi possível abrir o mapa: %s" % path)
		return MapLayout.new()
	return parse(file.get_as_text())

## Centro de um tile, em pixels.
static func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * TILE_SIZE

## Centro do tile do spawn, em pixels.
func spawn_position() -> Vector2:
	return cell_center(spawn)

func pixel_size() -> Vector2i:
	return size * TILE_SIZE
