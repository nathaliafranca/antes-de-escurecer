class_name PhoneBooth
extends RefCounted
## O orelhão (lógica pura, tudo simulado localmente: números fictícios do jogo, nada de serviço externo).
## Fluxo do estudo do Codex (art_source/orelhao/discagem.html): discar → chamando → fala (3 falas) → fim,
## com os desvios recusa, cartões, adesivo e bilhete. Regras:
##  - Ligação comum gasta UMA unidade do cartão em uso, só quando atendem. Ramal inexistente,
##    recusa, cancelamento e 9090 (a cobrar) não gastam nada.
##  - Ligação a cobrar (9090 + ramal) funciona com saldo zero. A cada comércio, a primeira é aceita e a
##    segunda recusada, e assim por diante (proposta do estudo).
##  - Sem saldo (ou sem cartão): "Use 9090 antes".

signal closed
## Uma ligação foi atendida (loja, a_cobrar).
signal answered(shop: int, charged: bool)
## O trote chegou ao fim (loja).
signal prank_finished(shop: int)

const MAX_DIGITS := 8
const CHARGE_PREFIX := "9090"
const MODE_DIAL := &"discar"
const MODE_CARDS := &"cartoes"
const MODE_STICKER := &"adesivo"
const MODE_TICKET := &"bilhete"
const MODE_CALLING := &"chamando"
const MODE_TALK := &"fala"
const MODE_END := &"fim"
const MODE_REFUSED := &"recusa"

## Comércios: nome, ramal fictício, arte do adesivo, quem atende e os trotes (3 falas: criança,
## quem atende, criança). A Venda Sol é atendida pelo Seu Zé.
const SHOPS := [
	{"name": "Padaria Pão Quente", "number": "2315", "art": "padaria", "voice": "Padaria Pão Quente", "pranks": [
		["Aí tem pão dormido?", "Temos sim.", "Então acorda ele que já passou da hora!"],
		["Alô, quem tá na linha?", "É a Maria.", "Então sai daí que o trem tá vindo!"]]},
	{"name": "Açougue do Neco", "number": "4862", "art": "acougue", "voice": "Açougue do Neco", "pranks": [
		["Tem uma entrega de gelo aí pra você?", "Não.", "Então derreteu!"],
		["Alô, o Mário tá?", "Que Mário?", "Aquele que mora no armário!"]]},
	{"name": "Venda Sol", "number": "7053", "art": "venda", "voice": "Seu Zé", "pranks": [
		["Alô, o senhor Pires está?", "Aqui não tem nenhum Pires.", "Já olhou debaixo da xícara?"]]},
]

var cards: PhoneCards
var mode: StringName = MODE_DIAL
var number := ""
var error := ""
var shop := -1
var charged := false
var page := 0
var prank: Array = []
var sticker := 0

func _init(phone_cards: PhoneCards) -> void:
	cards = phone_cards

func is_in_call() -> bool:
	return mode in [MODE_CALLING, MODE_TALK, MODE_END, MODE_REFUSED]

# --- teclado ---

func type(ch: String) -> void:
	if mode != MODE_DIAL:
		return
	error = ""
	if number.length() < MAX_DIGITS:
		number += ch
	else:
		error = "Máx. 8 dígitos"

func erase() -> void:
	if mode != MODE_DIAL:
		return
	error = ""
	number = number.substr(0, number.length() - 1)

## Aperta "Chamar". Devolve true se a chamada começou.
func call_number() -> bool:
	if mode != MODE_DIAL:
		return false
	charged = number.begins_with(CHARGE_PREFIX)
	var ext := number.substr(CHARGE_PREFIX.length()) if charged else number
	shop = -1
	for i in SHOPS.size():
		if SHOPS[i]["number"] == ext:
			shop = i
	if number == "":
		error = "Digite o número"
	elif shop < 0:
		error = "Confira o número"
	elif not charged and cards.active_units() <= 0:
		error = "Use 9090 antes"
	else:
		error = ""
		mode = MODE_CALLING
		return true
	return false

## Alguém atende (ou recusa, se for a cobrar na vez da recusa).
func answer() -> void:
	if mode != MODE_CALLING:
		return
	if charged:
		cards.charge_requests[shop] += 1
		cards.changed.emit()
		if cards.charge_requests[shop] % 2 == 0:
			mode = MODE_REFUSED
			return
	elif not cards.spend():
		mode = MODE_DIAL
		error = "Use 9090 antes"
		return
	var list: Array = SHOPS[shop]["pranks"]
	prank = list[cards.answers[shop] % list.size()]
	cards.answers[shop] += 1
	page = 0
	mode = MODE_TALK
	answered.emit(shop, charged)

## Enter / E / Continuar.
func advance() -> void:
	match mode:
		MODE_DIAL:
			call_number()
		MODE_CALLING:
			answer()
		MODE_TALK:
			if page < 2:
				page += 1
			else:
				mode = MODE_END
				prank_finished.emit(shop)
		_:
			_to_dial()

## Esc / Voltar / Sair. No teclado sai do orelhão; nas outras telas volta ao teclado.
func back() -> void:
	if mode == MODE_DIAL:
		closed.emit()
	else:
		_to_dial()

## Sai de qualquer etapa (novo dia, cancelamentos de fora).
func exit_now() -> void:
	_to_dial()
	closed.emit()

func _to_dial() -> void:
	if is_in_call():
		number = ""
	error = ""
	mode = MODE_DIAL

# --- telas ---

func open_cards() -> void:
	if mode == MODE_DIAL:
		mode = MODE_CARDS

func choose_card(index: int) -> void:
	if mode == MODE_CARDS and cards.select(index):
		_to_dial()

func open_sticker(index: int) -> void:
	if mode == MODE_DIAL and index >= 0 and index < SHOPS.size():
		sticker = index
		mode = MODE_STICKER

func open_ticket() -> void:
	if mode == MODE_DIAL:
		mode = MODE_TICKET

# --- texto da tela ---

func speaker() -> String:
	if mode == MODE_TALK:
		return SHOPS[shop]["voice"] if page == 1 else "Você"
	return SHOPS[shop]["voice"] if shop >= 0 else ""

func line() -> String:
	match mode:
		MODE_CALLING:
			return "Chamando…"
		MODE_REFUSED:
			return "A pessoa recusou a ligação a cobrar."
		MODE_END:
			return "Tu… tu… tu…"
		MODE_TALK:
			return prank[page]
	return ""

func status() -> String:
	if is_in_call():
		return "Linha"
	if number.begins_with(CHARGE_PREFIX):
		return "9090"
	return "Livre" if cards.active_units() > 0 else "Zerou"

func footer() -> String:
	match mode:
		MODE_CALLING:
			return "Esc cancela"
		MODE_TALK:
			return "%d / 3" % (page + 1)
		_:
			return "Saldo mantido" if (mode == MODE_REFUSED or charged) else "Uma unidade usada"
