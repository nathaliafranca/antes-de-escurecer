class_name InteractionRules
extends RefCounted
## O que cada objeto oferece AGORA, conforme o estado das missões (lógica pura).
## O prompt do HUD e a ação do objeto consultam as mesmas regras, então nunca divergem.

const TRASH_ID := &"lixeira"

## "Jogar o lixo fora" só existe com a tarefa pedida e o saco na mão (e só uma vez).
static func can_throw_trash(chore: ChoreQuest, inventory: Inventory) -> bool:
	return chore.state == ChoreQuest.ASKED and inventory.has(ChoreQuest.BAG)

## Texto do prompt "E: …" do objeto `id` agora; `default_prompt` é o dos dados do objeto.
static func prompt_for(id: StringName, default_prompt: String, chore: ChoreQuest, inventory: Inventory, chinelo: ChineloQuest = null) -> String:
	if id == TRASH_ID:
		return default_prompt if can_throw_trash(chore, inventory) else "Olhar a lixeira"
	if id == &"cadeira" and chinelo != null and chinelo.state == ChineloQuest.BROKEN and inventory.has(ChineloQuest.NAIL):
		return "Sentar e consertar o chinelo"
	return default_prompt

## Falas ao só olhar a lixeira (sem jogar nada). Depois de jogar, ela lembra que já foi feito.
static func trash_look_pool(chore: ChoreQuest) -> Array[String]:
	var pool: Array[String] = ["Credo, que cheiro!", "Melhor nem mexer nisso.",
		"A lixeira da rua. Cheiro de lixo de domingo."]
	if chore.state == ChoreQuest.DONE or chore.state == ChoreQuest.REWARDED:
		pool.append("Já joguei o lixo.")
	return pool
