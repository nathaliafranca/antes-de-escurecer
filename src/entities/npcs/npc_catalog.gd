class_name NpcCatalog
extends RefCounted
## A arte dos NPCs da família e da venda (mãe, vó, Seu Zé; PR #26): parado, respirando e andando,
## em duas roupas: "sol" (padrão provisório, opção A) e "tarde" (opção B, para variar a roupa).
## Os ids são os internos (mae, avo, vendeiro). Trocar a arte = trocar os PNGs (mesmas medidas).

const FOLDER := "res://assets/sprites/npcs/familia/"
const IDS: Array[StringName] = [&"mae", &"avo", &"vendeiro"]
const FRAME := Vector2i(24, 40)
const BREATH_FPS := 3.0
const WALK_FPS := 8.0
const COLUMNS := 4

## Roupa em uso por todos (a autora escolhe; futuramente por personagem/dia).
static var variant: StringName = &"sol"

static func has(npc_id: StringName) -> bool:
	return npc_id in IDS

## Quadro único parado (arte "sol").
static func idle(npc_id: StringName) -> Texture2D:
	return load("%snpc_%s_idle.png" % [FOLDER, npc_id])

## Folha 96×160: 4 quadros de respiração × 4 direções.
static func breathe(npc_id: StringName, outfit: StringName = &"") -> Texture2D:
	return load("%snpc_%s_%s_respirar.png" % [FOLDER, npc_id, outfit if outfit != &"" else variant])

## Folha 96×160: 4 quadros de caminhada × 4 direções.
static func walk(npc_id: StringName, outfit: StringName = &"") -> Texture2D:
	return load("%snpc_%s_%s_walk.png" % [FOLDER, npc_id, outfit if outfit != &"" else variant])
