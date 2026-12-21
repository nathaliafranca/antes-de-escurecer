class_name SaveStore
extends RefCounted
## Gravação mínima do progresso em JSON (user://save.json). Só guarda dados simples; quem decide
## o que entra é GameState.export_progress(). Falhas de leitura/escrita não derrubam o jogo.

const DEFAULT_PATH := "user://save.json"
const VERSION := 1

static var path := DEFAULT_PATH

static func write(data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var out := data.duplicate()
	out["version"] = VERSION
	file.store_string(JSON.stringify(out))
	return true

## O progresso salvo, ou {} se não há (ou está ilegível).
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var json := JSON.new()
	if json.parse(file.get_as_text()) != OK:       # arquivo corrompido: como se não houvesse save
		return {}
	return json.data if typeof(json.data) == TYPE_DICTIONARY else {}

static func delete() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
