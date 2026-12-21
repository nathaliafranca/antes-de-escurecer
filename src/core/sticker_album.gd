class_name StickerAlbum
extends RefCounted
## O álbum de férias (lógica pura): 24 figurinhas em 3 páginas de 8 (arte do PR #68). Cada pacote
## (o chiclete mastigado) rende UMA figurinha sorteada. Nova: espera para ser colada; repetida: vai
## para a pilha de troca. Trocar uma repetida por uma que falta. Página completa ganha um selo (uma
## vez só) e o álbum completo é registrado uma vez no caderno. Tudo vai para o save.

signal changed
signal page_completed(page: int)
signal album_completed

const COUNT := 24
const PER_PAGE := 8
const PAGES := 3
const NAMES: Array[String] = ["Caramelo", "Gatinha", "Pintinho", "Tucano", "Sapo", "Coelho", "Joaninha", "Peixinho",
		"Pipa", "Bola", "Ioiô", "Pião", "Peteca", "Carrinho", "Gude", "Avião",
		"Picolé", "Paçoca", "Chiclete", "Pirulito", "Geladinho", "Manga", "Bolo", "Guaraná"]
const PAGE_TITLES: Array[String] = ["Bichos do bairro", "Hora de brincar", "Doces da venda"]

var pasted: Dictionary = {}        # id → true (já colada no álbum)
var pending: Array[int] = []       # sorteada, ainda não colada
var dupes: Array[int] = []         # repetidas guardadas para troca
var seals: Dictionary = {}         # página → true (selo já ganho)
var complete_noted := false        # o álbum completo já foi registrado

static func page_of(id: int) -> int:
	return id / PER_PAGE

static func slot_of(id: int) -> int:
	return id % PER_PAGE

func total_pasted() -> int:
	return pasted.size()

func count_page(page: int) -> int:
	var n := 0
	for id in pasted:
		if page_of(int(id)) == page:
			n += 1
	return n

func is_page_complete(page: int) -> bool:
	return count_page(page) == PER_PAGE

func is_complete() -> bool:
	return pasted.size() == COUNT

## A figurinha é conhecida (colada ou esperando para colar)?
func has(id: int) -> bool:
	return pasted.has(id) or id in pending

## Sorteia uma figurinha (uma por pacote). `roll` é um número de 0 a COUNT-1.
static func pick(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, COUNT - 1)

## Recebe a figurinha `id` de um pacote ou troca. Devolve true se for NOVA (espera a colagem);
## repetida vai para a pilha de troca.
func receive(id: int) -> bool:
	id = clampi(id, 0, COUNT - 1)
	if has(id):
		dupes.append(id)
		changed.emit()
		return false
	pending.append(id)
	changed.emit()
	return true

## Cola uma figurinha que estava esperando. Devolve {"ok", "page_done" (página ou -1), "album_done"}.
func paste(id: int) -> Dictionary:
	var out := {"ok": false, "page_done": -1, "album_done": false}
	var i := pending.find(id)
	if i < 0:
		return out
	pending.remove_at(i)
	pasted[id] = true
	out["ok"] = true
	var page := page_of(id)
	if is_page_complete(page) and not seals.has(page):
		seals[page] = true
		out["page_done"] = page
		page_completed.emit(page)
	if is_complete() and not complete_noted:
		complete_noted = true
		out["album_done"] = true
		album_completed.emit()
	changed.emit()
	return out

## Primeira figurinha que falta (nem colada, nem esperando), procurando a partir da página `from_page`.
func first_missing(from_page: int = 0) -> int:
	for k in COUNT:
		var id := (k + from_page * PER_PAGE) % COUNT
		if not has(id):
			return id
	return -1

## Pode trocar: tem repetida e falta alguma.
func can_trade() -> bool:
	return not dupes.is_empty() and first_missing() >= 0

## Troca a repetida mais antiga por uma que falta. Devolve {"gave", "got"} ou {} se não der.
func trade(from_page: int = 0) -> Dictionary:
	if not can_trade():
		return {}
	var gave: int = dupes.pop_front()
	var got := first_missing(from_page)
	pending.append(got)
	changed.emit()
	return {"gave": gave, "got": got}

func reset() -> void:
	pasted.clear()
	pending.clear()
	dupes.clear()
	seals.clear()
	complete_noted = false

func to_dict() -> Dictionary:
	var p: Array = pasted.keys()
	p.sort()
	var s: Array = seals.keys()
	s.sort()
	return {"pasted": p, "pending": pending.duplicate(), "dupes": dupes.duplicate(), "seals": s, "complete": complete_noted}

func from_dict(d: Dictionary) -> void:
	reset()
	for id in d.get("pasted", []):
		pasted[clampi(int(id), 0, COUNT - 1)] = true
	for id in d.get("pending", []):
		var i := clampi(int(id), 0, COUNT - 1)
		if not has(i):
			pending.append(i)
	for id in d.get("dupes", []):
		dupes.append(clampi(int(id), 0, COUNT - 1))
	for pg in d.get("seals", []):
		seals[clampi(int(pg), 0, PAGES - 1)] = true
	complete_noted = bool(d.get("complete", false))
	changed.emit()
