class_name Consumables
extends RefCounted
## Usar um item da mochila (lógica pura): doces, picolé, frutas e comida recuperam energia; cada
## unidade é consumida uma vez, nunca com saldo negativo. Chiclete dá uma figurinha e salgadinho
## dá um disco (só se couber na mochila). A lembrança do picolé vai para o caderno uma vez.

const MEMORY_EVENTS := {&"picole_de_limao": &"picole_de_limao"}

## Quanto o tipo recupera de energia (valores em balance.tres, provisórios).
static func energy_for(kind: StringName, balance: BalanceConfig) -> float:
	match kind:
		&"sweet":
			return balance.energy_sweet
		&"popsicle":
			return balance.energy_popsicle
		&"fruit":
			return balance.energy_mango
		&"food":
			return balance.energy_food
	return 0.0

static func can_use(item_id: StringName) -> bool:
	var data := ItemDB.find(item_id)
	return data != null and data.kind in [&"sweet", &"popsicle", &"fruit", &"food"]

## Consome 1 unidade de `item_id`. Devolve {ok, energy, bonus, memory_new, reason}. Sem o item: ok=false.
static func use(item_id: StringName, inventory: Inventory, energy: EnergyModel, balance: BalanceConfig) -> Dictionary:
	var out := {"ok": false, "energy": 0.0, "bonus": &"", "memory_new": false, "reason": ""}
	var data := ItemDB.find(item_id)
	if data == null or not can_use(item_id):
		out["reason"] = "não dá pra usar"
		return out
	if not inventory.has(item_id):
		out["reason"] = "acabou"
		return out
	inventory.remove(item_id)
	out["ok"] = true
	out["energy"] = energy.recover(energy_for(data.kind, balance))
	if data.bonus_item != &"" and inventory.add(data.bonus_item):
		out["bonus"] = data.bonus_item
	if data.memory != &"":
		out["memory_new"] = GameState.note_event(data.memory)
	return out
