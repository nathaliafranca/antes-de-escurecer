class_name GardenMission
extends RefCounted
## A plantinha da vó (lógica pura; arte do PR #46). O chamado da tarde (15h) avisa que a vó pediu ajuda:
## a criança aceita ou adia, recebe o regador emprestado (vazio), enche na pia e rega o vaso da sala.
## A vó recolhe o regador e dá uma flor seca para o caderno (uma vez; sem moedas extras).
## NOT_OFFERED → OFFERED → (POSTPONED →) HAS_CAN → FILLED → DONE. Vai para o save.

signal changed

const NOT_OFFERED := &"not_offered"
const OFFERED := &"offered"
const POSTPONED := &"postponed"
const HAS_CAN := &"has_can"
const FILLED := &"filled"
const DONE := &"done"
const CAN_ITEM := &"regador_vo"
const SNACK_ITEM := &"lanche"
## Proposta: o chamado da tarde às 15h.
const CALL_FROM_MINUTES := 15 * 60

var stage: StringName = NOT_OFFERED
## A mãe acabou de chamar por este motivo e a criança chegou: falta fazer a oferta.
var offer_pending := false

func reset() -> void:
	stage = NOT_OFFERED
	offer_pending = false
	changed.emit()

func can_offer() -> bool:
	return stage == NOT_OFFERED

func is_active() -> bool:
	return stage in [OFFERED, POSTPONED, HAS_CAN, FILLED]

func offer() -> bool:
	if stage != NOT_OFFERED:
		return false
	stage = OFFERED
	offer_pending = false
	changed.emit()
	return true

func postpone() -> bool:
	if stage not in [OFFERED, POSTPONED]:
		return false
	stage = POSTPONED
	changed.emit()
	return true

## Aceita: a vó empresta o regador (vazio). Só se couber na mochila. Uma vez.
func accept(inventory: Inventory) -> bool:
	if stage not in [OFFERED, POSTPONED] or inventory.has(CAN_ITEM) or not inventory.add(CAN_ITEM):
		return false
	stage = HAS_CAN
	changed.emit()
	return true

## Enche o regador na pia (só com o regador na mão e vazio).
func fill(inventory: Inventory) -> bool:
	if stage != HAS_CAN or not inventory.has(CAN_ITEM):
		return false
	stage = FILLED
	changed.emit()
	return true

## Rega o vaso (só com o regador cheio): devolve o regador e conclui. true só na primeira vez.
func water(inventory: Inventory) -> bool:
	if stage != FILLED or not inventory.has(CAN_ITEM):
		return false
	inventory.remove(CAN_ITEM)
	stage = DONE
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"stage": String(stage)}

func from_dict(d: Dictionary) -> void:
	var s := StringName(d.get("stage", "not_offered"))
	stage = s if s in [NOT_OFFERED, OFFERED, POSTPONED, HAS_CAN, FILLED, DONE] else NOT_OFFERED
	offer_pending = false
	changed.emit()
