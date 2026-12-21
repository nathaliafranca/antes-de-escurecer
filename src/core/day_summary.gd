class_name DaySummary
extends RefCounted
## Monta o texto do resumo do fim do dia (lógica pura, sem tela).

## Devolve {title: String, lines: PackedStringArray}.
static func build(reason: StringName, day: int, patience_ratio: float,
		items: Dictionary, chinelo_state: StringName) -> Dictionary:
	var lines := PackedStringArray()
	if reason == &"patience":
		lines.append("A mãe perdeu a paciência: \"Entra agora!\"")
	elif reason == &"sleep":
		lines.append("Você deitou na cama e só abriu o olho de manhã.")
	elif reason == &"home":
		lines.append("Você voltou quando a mãe chamou: \"Hora do jantar, meu bem!\"")
	else:
		lines.append("Escureceu e a mãe chamou: \"Entra, já deu a hora!\"")
	lines.append("")
	lines.append("Paciência da mãe: %d%%" % roundi(patience_ratio * 100.0))
	lines.append("No bolso: %s" % _items_text(items))
	lines.append("Chinelo: %s" % _chinelo_text(chinelo_state))
	return {"title": "Fim do dia %d" % day, "lines": lines}

static func _items_text(items: Dictionary) -> String:
	if items.is_empty():
		return "nada"
	var parts: Array[String] = []
	for id in items:
		var data := ItemDB.find(id)
		var item_name := data.display_name if data else String(id)
		parts.append("%s ×%d" % [item_name, items[id]])
	return ", ".join(parts)

static func _chinelo_text(state: StringName) -> String:
	match state:
		ChineloQuest.BROKEN:
			return "arrebentado (ainda falta um prego)"
		ChineloQuest.FIXED:
			return "consertado!"
		_:
			return "inteiro"
