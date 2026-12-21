class_name DialogSpeakers
extends RefCounted
## Quem fala: nome, identificação e retrato (data/dialog/speakers.json).

## Ordem das expressões na folha `portrait_<id>_expressoes.png` (3 quadros de 48×48).
const MOODS: Array[StringName] = [&"normal", &"serio", &"alegre"]
const PORTRAIT_SIZE := 48

static var _cache: Dictionary = {}
static var _portraits: Dictionary = {}

static func all() -> Dictionary:
	if _cache.is_empty():
		var file := FileAccess.open("res://data/dialog/speakers.json", FileAccess.READ)
		if file != null:
			var raw = JSON.parse_string(file.get_as_text())
			if typeof(raw) == TYPE_DICTIONARY:
				_cache = raw
	return _cache

## {name, tag, portrait} de `speaker_id`, ou {} se não for um personagem conhecido.
static func lookup(speaker_id: StringName) -> Dictionary:
	return all().get(String(speaker_id), {})

static func portrait(speaker_id: StringName, mood: StringName = &"normal") -> Texture2D:
	if not _portraits.has(speaker_id):
		var info := lookup(speaker_id)
		_portraits[speaker_id] = load(info["portrait"]) if info.has("portrait") else null
	var index := MOODS.find(mood)
	if index <= 0:
		return _portraits[speaker_id]
	var key := StringName("%s:%s" % [speaker_id, mood])
	if not _portraits.has(key):
		var info := lookup(speaker_id)
		if not info.has("expressions"):
			return _portraits[speaker_id]
		var atlas := AtlasTexture.new()
		atlas.atlas = load(info["expressions"])
		atlas.region = Rect2(index * PORTRAIT_SIZE, 0, PORTRAIT_SIZE, PORTRAIT_SIZE)
		_portraits[key] = atlas
	return _portraits[key]
