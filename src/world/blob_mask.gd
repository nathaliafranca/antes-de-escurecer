class_name BlobMask
extends RefCounted
## Máscara de 8 vizinhos (contrato do tileset da rua): bits N, NE, E, SE, S, SW, W, NW a partir
## do bit 0. Diagonal só vale quando os DOIS lados adjacentes também são do terreno principal
## (por isso existem 47 máscaras diferentes). Lógica pura.

const N := 1
const NE := 2
const E := 4
const SE := 8
const S := 16
const SW := 32
const W := 64
const NW := 128

## `is_main` recebe uma célula (Vector2i) e diz se ela é do terreno principal.
static func compute(cell: Vector2i, is_main: Callable) -> int:
	var n: bool = is_main.call(cell + Vector2i(0, -1))
	var e: bool = is_main.call(cell + Vector2i(1, 0))
	var s: bool = is_main.call(cell + Vector2i(0, 1))
	var w: bool = is_main.call(cell + Vector2i(-1, 0))
	var mask := 0
	if n: mask |= N
	if e: mask |= E
	if s: mask |= S
	if w: mask |= W
	if n and e and is_main.call(cell + Vector2i(1, -1)): mask |= NE
	if s and e and is_main.call(cell + Vector2i(1, 1)): mask |= SE
	if s and w and is_main.call(cell + Vector2i(-1, 1)): mask |= SW
	if n and w and is_main.call(cell + Vector2i(-1, -1)): mask |= NW
	return mask
