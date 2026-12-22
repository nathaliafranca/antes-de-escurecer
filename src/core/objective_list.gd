class_name ObjectiveList
extends RefCounted
## Objetivos ativos para o HUD (lógica pura): cada missão devolve um título e o próximo passo.
## Quando uma missão é concluída ela sai da lista; o que mudar no estado muda aqui na hora.

## Retorna uma lista de {id, title, step}.
static func active(chinelo: ChineloQuest, chore: ChoreQuest, inventory: Inventory, shopping: ShoppingMission = null, morning: MorningState = null, garden: GardenMission = null) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if chinelo.state == ChineloQuest.BROKEN:
		out.append({"id": &"chinelo", "priority": 4, "title": "Chinelo arrebentado!",
			"step": "Consertar na cadeira" if inventory.has(ChineloQuest.NAIL) else "Achar um prego"})
	match chore.state:
		ChoreQuest.ASKED:
			out.append({"id": &"lixo", "priority": 2, "title": "Levar o lixo",
				"step": "Jogar na lixeira da rua" if inventory.has(ChoreQuest.BAG) else "Voltar pra casa: cadê o saco?"})
		ChoreQuest.DONE:
			out.append({"id": &"lixo", "priority": 2, "title": "Lixo jogado", "step": "Contar pra mãe"})
	if morning != null and morning.is_active():
		var step := "Banheiro: %s" % MorningState.HYGIENE_NAMES.get(morning.next_hygiene(), "higiene")
		if morning.stage == MorningState.WASHED:
			step = "Sentar à mesa e tomar café"
		elif morning.stage == MorningState.ATE:
			step = "Pedir pra brincar"
		out.append({"id": &"manha", "priority": 0, "title": "Primeira manhã" if GameState.day <= 1 else "Bom dia", "step": step})
	if GameState.night != null and GameState.night.active:
		var night_steps := {&"jantar": "Jantar na cozinha", &"banho": "Tomar banho no banheiro",
				&"dentes": "Escovar os dentes no banheiro", &"reza": "Rezar na cama e dormir"}
		out.append({"id": &"noite", "priority": -1, "title": "Hora de dormir", "step": night_steps.get(GameState.night.next_step(), "Dormir")})
	if garden != null and garden.is_active():
		var garden_step := "Falar com a vó"
		if garden.stage == GardenMission.HAS_CAN:
			garden_step = "Encher o regador na pia"
		elif garden.stage == GardenMission.FILLED:
			garden_step = "Regar o vaso da sala"
		out.append({"id": &"plantinha", "priority": 1, "title": "A plantinha da vó", "step": garden_step})
	if shopping != null:
		match shopping.state:
			ShoppingMission.ASKED:
				out.append({"id": &"compras", "priority": 1, "title": "Compras da Vó",
					"step": "Comprar na Venda Sol (L: lista)"})
			ShoppingMission.PURCHASED:
				out.append({"id": &"compras", "priority": 1, "title": "Compras da Vó", "step": "Levar as compras e o troco pra vó"})
	var tree := GameState.christmas
	if tree != null:
		match tree.quest:
			ChristmasState.ASKED:
				out.append({"id": &"arvore", "priority": 1, "title": "A árvore de Natal", "step": "Pegar a caixa em cima do guarda-roupa"})
			ChristmasState.HAS_BOX:
				out.append({"id": &"arvore", "priority": 1, "title": "A árvore de Natal", "step": "Levar a caixa até a sala"})
			ChristmasState.IN_ROOM:
				out.append({"id": &"arvore", "priority": 1, "title": "A árvore de Natal", "step": "Montar a árvore na sala"})
		match GameState.christmas_shop.state:
			ChristmasShopping.ASKED:
				out.append({"id": &"ceia", "priority": 1, "title": "Compras da ceia", "step": "Comprar na Venda Sol (L: lista)"})
			ChristmasShopping.PURCHASED:
				out.append({"id": &"ceia", "priority": 1, "title": "Compras da ceia", "step": "Levar a sacolinha e o troco pra mãe"})
	out.sort_custom(func(a, b): return int(a.get("priority", 9)) < int(b.get("priority", 9)))
	return out

static func as_text(objectives: Array[Dictionary]) -> String:
	var parts: Array[String] = []
	for o in objectives:
		parts.append("%s\n%s" % [o["title"], o["step"]])
	return "\n".join(parts)
