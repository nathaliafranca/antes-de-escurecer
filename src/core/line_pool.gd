class_name LinePool
extends RefCounted
## Sorteia falas sem repetir a anterior (lógica pura; a fonte da sorte pode ser trocada nos testes).

var lines: Array[String] = []
var rng: RandomNumberGenerator
var _last := -1

func _init(new_lines: Array[String], new_rng: RandomNumberGenerator = null) -> void:
	lines = new_lines
	rng = new_rng if new_rng != null else RandomNumberGenerator.new()

func next() -> String:
	if lines.is_empty():
		return ""
	if lines.size() == 1:
		return lines[0]
	var i := rng.randi() % lines.size()
	if i == _last:
		i = (i + 1) % lines.size()
	_last = i
	return lines[i]
