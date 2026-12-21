class_name ObjectiveList
extends RefCounted
## Objetivos ativos para o HUD (lógica pura): cada missão devolve um título e o próximo passo.
## Quando uma missão é concluída ela sai da lista; o que mudar no estado muda aqui na hora.

## Retorna uma lista de {id, title, step}.
static func active(chinelo: ChineloQuest, chore: ChoreQuest, inventory: Inventory, shopping: ShoppingMission = null, morning: MorningState = null) -> Array[Dictionary]:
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
	if morning != null and morning.is_active():
		var step := "Ir à cozinha e lavar o rosto na pia"
		if morning.stage == MorningState.WASHED:
			step = "Sentar à mesa e tomar café"
		elif morning.stage == MorningState.ATE:
			step = "Pedir pra brincar"
		out.append({"id": &"manha", "title": "Primeira manhã", "step": step})
	if shopping != null:
		match shopping.state:
			ShoppingMission.ASKED:
				out.append({"id": &"compras", "title": "Compras da Vó",
					"step": "Comprar na Venda Sol (L: ver a lista)"})
			ShoppingMission.PURCHASED:
				out.append({"id": &"compras", "title": "Compras da Vó", "step": "Levar as compras e o troco pra vó"})
	return out

static func as_text(objectives: Array[Dictionary]) -> String:
	var parts: Array[String] = []
	for o in objectives:
		parts.append("%s\n%s" % [o["title"], o["step"]])
	return "\n".join(parts)
