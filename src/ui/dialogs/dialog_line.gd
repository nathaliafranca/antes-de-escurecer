class_name DialogLine
extends RefCounted
## Uma fala. `speaker` vazio = narração/mensagem do sistema (sem retrato); senão é o id de quem
## fala (ver data/dialog/speakers.json). Uma mesma conversa pode misturar falas e narração.

var speaker: StringName = &""
var text: String = ""
## Expressão do retrato: normal, serio ou alegre (ver DialogSpeakers.MOODS).
var mood: StringName = &"normal"
## Reação junto ao retrato (fx_reacoes): carinho, sono, musica ou alegria. Vazio = nenhuma.
var reaction: StringName = &""

func _init(who: StringName = &"", line: String = "") -> void:
	speaker = who
	text = line

static func narration(line: String) -> DialogLine:
	return DialogLine.new(&"", line)

static func say(who: StringName, line: String) -> DialogLine:
	return DialogLine.new(who, line)

## Texto entre aspas duplas = fala de `who` (as aspas saem); o resto é narração.
static func from_raw(raw: String, who: StringName, mood: StringName = &"normal", reaction: StringName = &"") -> DialogLine:
	if raw.length() >= 2 and raw.begins_with("\"") and raw.ends_with("\""):
		var line := DialogLine.new(who, raw.substr(1, raw.length() - 2))
		line.mood = mood
		line.reaction = reaction
		if line.reaction == &"" and line.text.to_lower().contains("brigad"):
			line.reaction = &"carinho"       # "obrigada", "obrigado": agradecimento
		return line
	return DialogLine.narration(raw)

## Aplica `from_raw` a várias linhas.
static func speech_lines(raws: Array, who: StringName, mood: StringName = &"normal", reaction: StringName = &"") -> Array[DialogLine]:
	var out: Array[DialogLine] = []
	for raw in raws:
		out.append(from_raw(str(raw), who, mood, reaction))
	return out

## Aceita PackedStringArray/Array de String (narração) e/ou DialogLine. Ignora linhas vazias.
static func normalize(lines: Variant) -> Array[DialogLine]:
	var out: Array[DialogLine] = []
	if lines == null:
		return out
	for item in lines:
		if item is DialogLine:
			out.append(item)
		else:
			out.append(DialogLine.narration(str(item)))
	return out
