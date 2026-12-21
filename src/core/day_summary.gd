class_name DaySummary
extends RefCounted
## Monta o texto do resumo do fim do dia (lógica pura, sem tela).

## Devolve {title: String, lines: PackedStringArray}.
static func build(reason: StringName, day: int, patience_ratio: float,
		items: Dictionary, chinelo_state: StringName) -> Dictionary:
	var lines := PackedStringArray()
	var motive := motive_for(reason)
	lines.append(motive)
	lines.append("")
	lines.append("Paciência da mãe: %d%%" % roundi(patience_ratio * 100.0))
	lines.append("No bolso: %s" % _items_text(items))
	lines.append("Chinelo: %s" % _chinelo_text(chinelo_state))
	return {"title": "Fim do dia %d" % day, "lines": lines, "motive": motive, "action": action_for(reason),
			"items": _items_text(items), "chinelo": _capital(_chinelo_text(chinelo_state))}

## Por que o dia acabou (a frase do cartão).
static func motive_for(reason: StringName) -> String:
	match reason:
		&"patience":
			return "A mãe perdeu a paciência: \"Entra agora!\""
		&"sleep":
			return "Você deitou na cama e só abriu o olho de manhã."
		&"home":
			return "Você voltou quando a mãe chamou: \"Hora do jantar, meu bem!\""
	return "Escureceu e a mãe chamou: \"Entra, já deu a hora!\""

## O texto do botão do cartão, de acordo com a causa.
static func action_for(reason: StringName) -> String:
	match reason:
		&"sleep":
			return "Acordar no dia seguinte"
		&"patience":
			return "Entrar e começar outro dia"
	return "Dormir e começar outro dia"

static func _capital(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1) if text != "" else text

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
