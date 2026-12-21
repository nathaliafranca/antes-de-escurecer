class_name ObjectiveList
extends RefCounted
## Objetivos ativos para o HUD (lógica pura): cada missão devolve um título e o próximo passo.
## Quando uma missão é concluída ela sai da lista; o que mudar no estado muda aqui na hora.

## Retorna uma lista de {id, title, step}.
static func active(chinelo: ChineloQuest, chore: ChoreQuest, inventory: Inventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if chinelo.state == ChineloQuest.BROKEN:
		out.append({"id": &"chinelo", "title": "Chinelo arrebentado!",
			"step": "Consertar na cadeira" if inventory.has(ChineloQuest.NAIL) else "Achar um prego"})
	match chore.state:
		ChoreQuest.ASKED:
			out.append({"id": &"lixo", "title": "Levar o lixo",
				"step": "Jogar na lixeira da rua" if inventory.has(ChoreQuest.BAG) else "Voltar pra casa: cadê o saco?"})
		ChoreQuest.DONE:
			out.append({"id": &"lixo", "title": "Lixo jogado", "step": "Contar pra mãe"})
	return out

static func as_text(objectives: Array[Dictionary]) -> String:
	var parts: Array[String] = []
	for o in objectives:
		parts.append("%s\n%s" % [o["title"], o["step"]])
	return "\n".join(parts)
