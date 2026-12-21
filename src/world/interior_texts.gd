class_name InteriorTexts
extends RefCounted
## Textos (provisórios) de uma sala: objetos, conversas e falas que dependem do jogo.
## Arquivo: data/interiors/<sala>_texts.json
##   objects: {chave: {prompt, lines}}     falas fixas ao interagir
##   dynamic: {chave: {prompt, lines}}     usa {hora}; quem narra é o InteriorTalk
##   talk:    {chave: {prompt, pools}}     conversas; cada vez usa a próxima fala (pools)
##            (ou {prompt, alias: outra_chave}, para dois pontos que falam com a mesma pessoa)

static var _cache := {}

static func for_area(area_id: StringName) -> Dictionary:
	if _cache.has(area_id):
		return _cache[area_id]
	var texts := {}
	var file := FileAccess.open("res://data/interiors/%s_texts.json" % area_id, FileAccess.READ)
	if file != null:
		var raw = JSON.parse_string(file.get_as_text())
		if typeof(raw) == TYPE_DICTIONARY:
			texts = raw
	_cache[area_id] = texts
	return texts

static func prompt(area_id: StringName, key: StringName) -> String:
	for group in ["objects", "dynamic", "talk"]:
		var entry: Dictionary = for_area(area_id).get(group, {}).get(String(key), {})
		if entry.has("prompt"):
			return entry["prompt"]
	return ""

static func object_lines(area_id: StringName, key: StringName) -> PackedStringArray:
	var entry: Dictionary = for_area(area_id).get("objects", {}).get(String(key), {})
	return _to_lines(entry.get("lines", []))

static func is_dynamic(area_id: StringName, key: StringName) -> bool:
	return for_area(area_id).get("dynamic", {}).has(String(key))

static func dynamic_lines(area_id: StringName, key: StringName) -> PackedStringArray:
	var entry: Dictionary = for_area(area_id).get("dynamic", {}).get(String(key), {})
	return _to_lines(entry.get("lines", []))

static func is_talk(area_id: StringName, key: StringName) -> bool:
	return for_area(area_id).get("talk", {}).has(String(key))

## As falas de conversa de `key` (segue "alias"). Cada item é um conjunto de linhas.
static func pools(area_id: StringName, key: StringName) -> Array:
	var talk: Dictionary = for_area(area_id).get("talk", {})
	var entry: Dictionary = talk.get(String(key), {})
	if entry.has("alias"):
		entry = talk.get(entry["alias"], {})
	return entry.get("pools", [])

## Quem fala em `key` (segue o "alias"): o id do personagem, para o retrato.
static func speaker(area_id: StringName, key: StringName) -> StringName:
	var entry: Dictionary = for_area(area_id).get("talk", {}).get(String(key), {})
	return StringName(entry["alias"]) if entry.has("alias") else key

static func _to_lines(raw: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for line in raw:
		out.append(str(line))
	return out
