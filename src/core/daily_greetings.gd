class_name DailyGreetings
extends RefCounted
## A primeira conversa do dia com cada um da família é um cumprimento: a mãe dá um beijinho na cabeça
## da criança e a criança pede a bênção da vó ("Bença, vó." / "Deus lhe dê saúde!"). Depois segue o
## resto normalmente. Uma vez por pessoa por dia (o novo dia zera).

const MOTHER := &"mae"
const GRANDMA := &"avo"

## O cumprimento de `who` está pendente (ainda não aconteceu hoje, e não é a primeira manhã guiada)?
static func pending(who: StringName) -> bool:
	return GameSettings.daily_greetings and not GameState.morning.is_active() and who not in GameState.greeted_today

## Marca o cumprimento como feito e devolve as falas (DialogLine). [] se não está pendente.
static func take(who: StringName) -> Array[DialogLine]:
	var out: Array[DialogLine] = []
	if not pending(who):
		return out
	GameState.greeted_today.append(who)
	match who:
		MOTHER:
			out.append(DialogLine.narration("A mãe te dá um beijinho na cabeça."))
			out.append(DialogLine.say(&"mae", "Bom dia, meu bem! Dormiu bem?"))
			out[1].mood = &"alegre"
			out[1].reaction = &"carinho"
		GRANDMA:
			out.append(DialogLine.narration("Você pede a bênção da vó."))
			out.append(DialogLine.say(&"avo", "Deus lhe dê saúde!"))
			out[1].mood = &"alegre"
			out[1].reaction = &"carinho"
	return out
