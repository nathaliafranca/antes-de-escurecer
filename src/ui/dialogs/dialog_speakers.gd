class_name DialogSpeakers
extends RefCounted
## Quem fala: nome, identificação e retrato (data/dialog/speakers.json).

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

static func portrait(speaker_id: StringName) -> Texture2D:
	if not _portraits.has(speaker_id):
		var info := lookup(speaker_id)
		_portraits[speaker_id] = load(info["portrait"]) if info.has("portrait") else null
	return _portraits[speaker_id]
