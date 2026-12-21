class_name PhoneCards
extends RefCounted
## Os seis cartões telefônicos (lógica pura): quais a criança já achou, quantas unidades tem cada
## um, qual está em uso e os contadores das ligações. Unidades de cartão NÃO são dinheiro: nada
## aqui se mistura com as moedas e o troco da vó. Tudo vai para o save (to_dict / from_dict).

signal changed

const NAMES: Array[String] = ["Arara-azul", "Campinho", "Tucano", "Praia", "São João", "Pipa"]
## Arquivos de arte (assets/ui/orelhao/ui_cartao_<id>.png), na mesma ordem.
const ART: Array[String] = ["arara", "campinho", "tucano", "praia", "sao_joao", "pipa"]
## Unidades iniciais de cada cartão: PROPOSTA do estudo do Codex (Campinho e São João zerados).
const START_UNITS: Array[int] = [3, 0, 2, 1, 0, 1]
const COUNT := 6

var discovered: Array[bool] = [false, false, false, false, false, false]
var units: Array[int] = START_UNITS.duplicate()
var selected := -1
## Quantas vezes cada comércio já atendeu / recebeu pedido de ligação a cobrar (alterna aceite e recusa).
var answers: Array[int] = [0, 0, 0]
var charge_requests: Array[int] = [0, 0, 0]
var first_prank_done := false

func reset() -> void:
	discovered = [false, false, false, false, false, false]
	units = START_UNITS.duplicate()
	selected = -1
	answers = [0, 0, 0]
	charge_requests = [0, 0, 0]
	first_prank_done = false
	changed.emit()

func count_discovered() -> int:
	var n := 0
	for d in discovered:
		if d:
			n += 1
	return n

func has_any() -> bool:
	return count_discovered() > 0

## Acha o cartão `index`. Só vale uma vez por cartão. O primeiro achado já vira o cartão em uso.
func collect(index: int) -> bool:
	if index < 0 or index >= COUNT or discovered[index]:
		return false
	discovered[index] = true
	if selected < 0:
		selected = index
	changed.emit()
	return true

func select(index: int) -> bool:
	if index < 0 or index >= COUNT or not discovered[index]:
		return false
	selected = index
	changed.emit()
	return true

## Unidades do cartão em uso (0 sem cartão).
func active_units() -> int:
	return units[selected] if selected >= 0 else 0

## Gasta uma unidade do cartão em uso. false (sem mudar nada) se não há cartão ou saldo.
func spend() -> bool:
	if selected < 0 or units[selected] <= 0:
		return false
	units[selected] -= 1
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"discovered": discovered.duplicate(), "units": units.duplicate(), "selected": selected,
			"answers": answers.duplicate(), "charge_requests": charge_requests.duplicate(),
			"first_prank_done": first_prank_done}

func from_dict(d: Dictionary) -> void:
	reset()
	var disc: Array = d.get("discovered", [])
	var un: Array = d.get("units", [])
	for i in COUNT:
		if i < disc.size():
			discovered[i] = bool(disc[i])
		if i < un.size():
			units[i] = maxi(int(un[i]), 0)
	selected = int(d.get("selected", -1))
	if selected < 0 or selected >= COUNT or not discovered[selected]:
		selected = -1
		for i in COUNT:
			if discovered[i]:
				selected = i
				break
	var ans: Array = d.get("answers", [])
	var req: Array = d.get("charge_requests", [])
	for i in 3:
		if i < ans.size():
			answers[i] = int(ans[i])
		if i < req.size():
			charge_requests[i] = int(req[i])
	first_prank_done = bool(d.get("first_prank_done", false))
	changed.emit()
