class_name DrawingBook
extends RefCounted
## Os desenhos da escrivaninha (lógica pura): a folha em andamento (rascunho de 208×118, que fica guardado ao
## sair) e as folhas terminadas, guardadas na coleção ou dadas para a mãe ou para a vó. Não aceita folha
## vazia nem a mesma folha entregue duas vezes seguidas; guarda no save como PNG em base64.

signal changed

const W := 208
const H := 118
const MAX_PAGES := 24
const PALETTE: Array[Color] = [Color("20334B"), Color("D35640"), Color("F6B94F"), Color("4B7047"), Color("278D96"), Color("AC4143")]
const ERASER := 6                      # o índice depois das seis cores
const TARGETS: Array[StringName] = [&"colecao", &"mae", &"avo"]
const TARGET_NAMES := {&"colecao": "Coleção", &"mae": "Para a mãe", &"avo": "Para a vó"}

var draft: Image
var pages: Array = []                  # cada uma: {"target": StringName, "image": Image}

func _init() -> void:
	draft = _blank()

static func _blank() -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img

static func has_ink(img: Image) -> bool:
	var data := img.get_data()
	for i in range(3, data.size(), 4):
		if data[i] != 0:
			return true
	return false

func is_empty() -> bool:
	return not has_ink(draft)

func clear_draft() -> void:
	draft = _blank()
	changed.emit()

func reset() -> void:
	draft = _blank()
	pages.clear()
	changed.emit()

## Risca uma linha de `from` a `to` (coordenadas da folha). Com a borracha (índice 6), apaga um quadrado maior.
func paint(from: Vector2i, to: Vector2i, tool: int) -> void:
	var size := 4 if tool == ERASER else 2
	var color := Color(0, 0, 0, 0) if tool == ERASER else PALETTE[clampi(tool, 0, PALETTE.size() - 1)]
	var dx := absi(to.x - from.x)
	var dy := absi(to.y - from.y)
	var sx := 1 if from.x < to.x else -1
	var sy := 1 if from.y < to.y else -1
	var err := dx - dy
	var p := from
	while true:
		_dot(p, size, color)
		if p == to:
			break
		var e2 := 2 * err
		if e2 > -dy:
			err -= dy
			p.x += sx
		if e2 < dx:
			err += dx
			p.y += sy
	changed.emit()

func _dot(p: Vector2i, size: int, color: Color) -> void:
	for y in size:
		for x in size:
			var q := Vector2i(p.x + x - size / 2, p.y + y - size / 2)
			if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H:
				draft.set_pixelv(q, color)

## Termina a folha: {"ok": bool, "reason": "vazia"|"repetido"|""}. A folha vira uma página e o rascunho esvazia.
func keep(target: StringName) -> Dictionary:
	if not target in TARGETS:
		return {"ok": false, "reason": "destino"}
	if is_empty():
		return {"ok": false, "reason": "vazia"}
	if not pages.is_empty():
		var last: Dictionary = pages[pages.size() - 1]
		if last["target"] == target and last["image"].get_data() == draft.get_data():
			return {"ok": false, "reason": "repetido"}
	pages.append({"target": target, "image": draft.duplicate()})
	while pages.size() > MAX_PAGES:
		pages.pop_front()
	draft = _blank()
	changed.emit()
	return {"ok": true, "reason": ""}

func count() -> int:
	return pages.size()

func count_for(target: StringName) -> int:
	var n := 0
	for p in pages:
		if p["target"] == target:
			n += 1
	return n

func to_dict() -> Dictionary:
	var out: Array = []
	for p in pages:
		out.append({"target": String(p["target"]), "png": Marshalls.raw_to_base64(p["image"].save_png_to_buffer())})
	var d := {"pages": out}
	if not is_empty():
		d["draft"] = Marshalls.raw_to_base64(draft.save_png_to_buffer())
	return d

static func _decode(b64: String) -> Image:
	var img := Image.new()
	if img.load_png_from_buffer(Marshalls.base64_to_raw(b64)) != OK:
		return null
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != W or img.get_height() != H:
		return null
	return img

func from_dict(d: Dictionary) -> void:
	pages.clear()
	draft = _blank()
	for p in d.get("pages", []):
		var img := _decode(str(p.get("png", "")))
		var target := StringName(str(p.get("target", "")))
		if img != null and target in TARGETS:
			pages.append({"target": target, "image": img})
	if d.has("draft"):
		var img := _decode(str(d["draft"]))
		if img != null:
			draft = img
	changed.emit()
