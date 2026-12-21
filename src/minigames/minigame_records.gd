class_name MinigameRecords
extends RefCounted
## Recorde pessoal por brincadeira (pontos e estrelas). Lógica pura, salva com o progresso.

var _best: Dictionary = {}    # índice do jogo → {"score": int, "stars": int}

## Registra o resultado. Devolve true se for novo recorde (pontos maiores que o anterior).
func submit(game: int, score: int, stars: int) -> bool:
	var old: Dictionary = _best.get(game, {})
	var is_record := score > int(old.get("score", -1))
	if is_record:
		_best[game] = {"score": score, "stars": stars}
	elif stars > int(old.get("stars", 0)):
		old["stars"] = stars
	return is_record

func best_score(game: int) -> int:
	return int(_best.get(game, {}).get("score", 0))

func best_stars(game: int) -> int:
	return int(_best.get(game, {}).get("stars", 0))

func has(game: int) -> bool:
	return _best.has(game)

func reset() -> void:
	_best.clear()

func to_dict() -> Dictionary:
	var d := {}
	for k in _best:
		d[str(k)] = _best[k].duplicate()
	return d

func from_dict(d: Dictionary) -> void:
	_best.clear()
	for k in d:
		var v: Dictionary = d[k]
		_best[int(k)] = {"score": int(v.get("score", 0)), "stars": int(v.get("stars", 0))}
