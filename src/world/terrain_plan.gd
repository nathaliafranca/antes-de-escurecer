class_name TerrainPlan
extends RefCounted
## Decide qual peça do atlas vai em cada célula da rua (lógica pura, sem nós de tela).
## Regras do pedido de integração do PR #3 (Codex):
##  - calçada norte (com asfalto ao sul): meio_fio_norte_0..2; variante 3 = rampa;
##    na frente da venda (±4 células do marcador "m"): caquinho_0/1 alternados;
##  - calçada sul (com asfalto ao norte): meio_fio_sul_0..2;
##  - asfalto: asfalto_0..2; em x múltiplo de 3, faixa_superior/inferior nas duas linhas do meio
##    (uma única linha tracejada); remendos asfalto_3 com moderação;
##  - grama: terreno automático (Match Corners and Sides), as transições vêm do TileSet;
##  - borda do mapa: mata_* (sólida). Prédios e árvores isoladas NÃO são mais tiles: o cenário
##    (StreetScenery) coloca as fachadas e as árvores definitivas sobre a grama.

const HOUSE_SYMBOL := "c"
const SHOP_SYMBOL := "m"
const SHOP_COBBLE_RADIUS := 4
const MANHOLE_COLUMNS := [14, 44]
const PATCH_EVERY := 19   # ~5% do asfalto tem remendo

const SOURCE_STREET := 0
const SOURCE_PLACEHOLDER := 1

## Peças manuais do chão: célula → nome da peça (fonte 0).
var ground: Dictionary = {}
## Células de grama, pintadas pelo terreno automático.
var grass: Array[Vector2i] = []
## Peças sólidas por cima do chão: célula → {source: int, name: String}.
var structures: Dictionary = {}

static func build(layout: MapLayout) -> TerrainPlan:
	var plan := TerrainPlan.new()
	var house_x := _symbol_x(layout, HOUSE_SYMBOL)
	var shop := _symbol_cell(layout, SHOP_SYMBOL)
	for cell in layout.cells:
		match layout.cells[cell]:
			0:
				plan.grass.append(cell)
			1:
				plan.ground[cell] = _asphalt_name(layout, cell)
			2:
				plan.ground[cell] = _sidewalk_name(layout, cell, house_x, shop)
			3:
				# bloco de prédio: o chão é grama; o prédio vem do cenário (StreetScenery)
				plan.grass.append(cell)
			4:
				plan.grass.append(cell)
				if _is_border(layout, cell):
					plan.structures[cell] = {"source": SOURCE_STREET, "name": "mata_%d" % _pick(cell, 4, 1)}
				# árvore isolada: o chão é grama; a árvore vem do cenário (StreetScenery)
	return plan

static func _asphalt_name(layout: MapLayout, cell: Vector2i) -> String:
	if cell.x % 3 == 0:
		var up := _is_road(layout, cell + Vector2i(0, -1))
		var up2 := _is_road(layout, cell + Vector2i(0, -2))
		var down := _is_road(layout, cell + Vector2i(0, 1))
		var down2 := _is_road(layout, cell + Vector2i(0, 2))
		if up and not up2:
			return "faixa_superior"
		if down and not down2:
			return "faixa_inferior"
	if _pick(cell, PATCH_EVERY, 2) == 0:
		return "asfalto_3"
	return "asfalto_%d" % _pick(cell, 3, 3)

static func _sidewalk_name(layout: MapLayout, cell: Vector2i, house_x: int, shop: Vector2i) -> String:
	if _is_road(layout, cell + Vector2i(0, 1)):   # calçada norte, meio-fio para o sul
		if cell.y == shop.y and shop.x >= 0 and absi(cell.x - shop.x) <= SHOP_COBBLE_RADIUS:
			return "caquinho_%d" % (cell.x % 2)
		if cell.x in MANHOLE_COLUMNS:
			return "bueiro_norte"
		if cell.x == house_x:
			return "meio_fio_norte_3"
		return "meio_fio_norte_%d" % _pick(cell, 3, 4)
	if _is_road(layout, cell + Vector2i(0, -1)):  # calçada sul, meio-fio para o norte
		if cell.x in MANHOLE_COLUMNS:
			return "bueiro_sul"
		return "meio_fio_sul_%d" % _pick(cell, 3, 5)
	return "calcada_%d" % _pick(cell, 3, 6)

static func _is_road(layout: MapLayout, cell: Vector2i) -> bool:
	return layout.cells.get(cell, -1) == 1

static func _is_border(layout: MapLayout, cell: Vector2i) -> bool:
	return cell.x == 0 or cell.y == 0 or cell.x == layout.size.x - 1 or cell.y == layout.size.y - 1

static func _symbol_cell(layout: MapLayout, symbol: String) -> Vector2i:
	for obj in layout.objects:
		if obj.symbol == symbol:
			return obj.cell
	return Vector2i(-1, -1)

static func _symbol_x(layout: MapLayout, symbol: String) -> int:
	return _symbol_cell(layout, symbol).x

## Escolha determinística (sempre a mesma para a mesma célula): 0 a count-1.
static func _pick(cell: Vector2i, count: int, salt: int) -> int:
	var v: int = (cell.x * 73856093) ^ (cell.y * 19349663) ^ (salt * 83492791)
	v = (v ^ (v >> 13)) * 1274126177
	v = v ^ (v >> 16)
	return posmod(v, count)
