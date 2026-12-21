class_name CallReasons
extends RefCounted
## Todo chamado da mãe tem um motivo (lógica pura). Escolhe um motivo que ainda faz sentido hoje:
## não repete o do mesmo dia e não pede o que já foi resolvido. Sem motivo válido, não chama.

const LUNCH := &"lanche"
const TRASH := &"lixo"
const ERRAND := &"compras"
const GARDEN := &"vo_plantas"
const CHAT := &"conversa"

const TEXTS := {
	&"lanche": "Vem lavar as mãos\ne comer um pão com mortadela, meu bem!",
	&"lixo": "Vem cá, tem lixo pra levar pra rua!",
	&"compras": "Vem cá, a vó quer pedir um favorzinho!",
	&"vo_plantas": "Vem cá, a vó pediu ajuda com a plantinha!",
	&"conversa": "Vem cá me contar por onde você anda!",
}

## Os motivos válidos agora. `used` = os já usados hoje.
static func valid(chore: ChoreQuest, shopping: ShoppingMission, garden: GardenMission, morning: MorningState,
		used: Array, minutes: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if morning.is_active():
		return out
	if chore.state == ChoreQuest.NOT_ASKED:
		out.append(TRASH)
	if shopping.state == ShoppingMission.NOT_STARTED:
		out.append(ERRAND)
	if garden.can_offer() and minutes >= GardenMission.CALL_FROM_MINUTES:
		out.append(GARDEN)
	out.append(LUNCH)
	out.append(CHAT)
	return out.filter(func(r): return r not in used)

## Sorteia um motivo válido ({id, text}) ou {} se não há nenhum.
static func pick(rng: RandomNumberGenerator, chore: ChoreQuest, shopping: ShoppingMission, garden: GardenMission,
		morning: MorningState, used: Array, minutes: int) -> Dictionary:
	var options := valid(chore, shopping, garden, morning, used, minutes)
	if options.is_empty():
		return {}
	var id: StringName = options[rng.randi() % options.size()]
	return {"id": id, "text": TEXTS[id]}
