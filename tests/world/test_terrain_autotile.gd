extends GutTest
## O modo Match Corners and Sides do Godot tem de escolher, para a grama, a peça cuja máscara
## do JSON bate com a vizinhança real (regra: diagonal só com os dois lados).

const TILESET := preload("res://data/tilesets/rua.tres")

# '#' = célula do terreno principal; qualquer outra coisa = fundo (calçada).
const PATTERNS := {
	"ilha": ["...", ".#.", "..."],
	"linha_horizontal": [".....", ".###.", "....."],
	"mais": [".....", "..#..", ".###.", "..#..", "....."],
	"bloco_com_buraco": ["......", ".####.", ".#..#.", ".####.", "......"],
	"L": [".....", ".#...", ".#...", ".###.", "....."],
	"quina_concava": ["......", ".###..", ".####.", ".####.", "......"],
	"diagonais": ["......", ".#.#..", "..#...", ".#.#..", "......"],
}

func _cells(pattern: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in pattern.size():
		for x in pattern[y].length():
			if pattern[y][x] == "#":
				out.append(Vector2i(x, y))
	return out

func _check(terrain_set: int, pattern_name: String) -> void:
	var cells := _cells(PATTERNS[pattern_name])
	var layer := TileMapLayer.new()
	layer.tile_set = TILESET
	add_child_autofree(layer)
	layer.set_cells_terrain_connect(cells, terrain_set, 0, false)
	var main := func(c: Vector2i) -> bool: return cells.has(c)
	for cell in cells:
		var data := layer.get_cell_tile_data(cell)
		assert_not_null(data, "%s %s: sem peça" % [pattern_name, cell])
		if data == null:
			continue
		var mask: int = data.get_custom_data("mask")
		var expected := BlobMask.compute(cell, main)
		if mask == -1:
			mask = 255   # peça simples (miolo)
		assert_eq(mask, expected, "%s %s: máscara da peça %s" % [pattern_name, cell, data.get_custom_data("name")])

func test_grama_calcada_em_todos_os_formatos():
	for name in PATTERNS:
		_check(0, name)

func test_asfalto_calcada_em_todos_os_formatos():
	for name in PATTERNS:
		_check(1, name)

func test_blobmask_regra_da_diagonal():
	var only_diag := func(c: Vector2i) -> bool: return c == Vector2i(0, 0) or c == Vector2i(1, 1)
	assert_eq(BlobMask.compute(Vector2i(0, 0), only_diag), 0, "diagonal sozinha não conta")
	var corner := func(c: Vector2i) -> bool: return c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	assert_eq(BlobMask.compute(Vector2i(0, 0), corner), BlobMask.E | BlobMask.S | BlobMask.SE)
