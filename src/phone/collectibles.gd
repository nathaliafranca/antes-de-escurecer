class_name Collectibles
extends RefCounted
## O que já foi coletado no mapa (lógica pura): cada local só vale uma vez por save (moedas e,
## no futuro, outros colecionáveis). Vai para o save.

signal changed

var taken: Array[StringName] = []

func is_taken(spot_id: StringName) -> bool:
	return spot_id in taken

## Marca o local como coletado. false se já tinha sido.
func take(spot_id: StringName) -> bool:
	if is_taken(spot_id):
		return false
	taken.append(spot_id)
	changed.emit()
	return true

func reset() -> void:
	taken.clear()
	changed.emit()

func to_array() -> Array:
	var out: Array = []
	for t in taken:
		out.append(String(t))
	return out

func from_array(list: Array) -> void:
	taken.clear()
	for t in list:
		taken.append(StringName(str(t)))
	changed.emit()
