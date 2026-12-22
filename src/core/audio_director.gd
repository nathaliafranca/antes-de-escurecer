class_name AudioDirector
extends Node
## A música e a chuva do jogo (as cinco trilhas e o som de chuva do Codex, PR #70). Uma trilha por
## ambiente: quarto, cozinha (a casa), rua, venda (a mercearia) e brincadeiras (a tela de brincar).
## Troca com transição suave (a antiga some enquanto a nova sobe), NUNCA duas ao mesmo tempo. O fundo
## abaixa durante falas e com o rádio ligado. Na abertura (menu, escolha de personagem, introdução) fica
## quieto: o menu tem a própria música. A chuva repete, mais baixa dentro de casa. O som liga e desliga
## pelas Configurações (barra Master). Volumes provisórios: precisam de teste em aparelho real.

const FOLDER := "res://assets/audio/bairro/"
const THEMES := {&"quarto": "musica_quarto", &"cozinha": "musica_cozinha", &"rua": "musica_rua",
		&"venda": "musica_venda", &"brincar": "musica_brincar"}
const AREA_THEMES := {&"quarto": &"quarto", &"casa": &"cozinha", &"mercearia": &"venda"}
const SILENT_MODALS: Array[StringName] = [&"title", &"intro", &"escolha"]
const MUSIC_DB := -15.0
const DUCK_DB := -9.0               # quanto o fundo abaixa com fala ou rádio
const SILENT_DB := -60.0
const FADE_SECONDS := 1.0
const RAIN_DB := -12.0
const RAIN_INDOORS_DB := -8.0       # a chuva fica mais baixa dentro de casa

## A trilha que está valendo (ou &"" = quieto).
var theme: StringName = &""
var area: StringName = AreaManager.STREET
var duck := 0.0                     # 0 = normal, 1 = abaixado (suavizado)
## Outra música ambiente (o pisca-pisca da árvore) está tocando: o fundo abaixa para não brigar com ela.
var external_duck := false

var _a: AudioStreamPlayer
var _b: AudioStreamPlayer
var _live: AudioStreamPlayer        # o player que toca a trilha atual
var _rain: AudioStreamPlayer
var _modals: Array[StringName] = []
var _dialog_open := 0
var _streams: Dictionary = {}
var _fading_out: Array[AudioStreamPlayer] = []      # trilhas antigas sumindo
var _rain_target := SILENT_DB

func _ready() -> void:
	_a = _new_player()
	_b = _new_player()
	_rain = _new_player()
	_rain.stream = SfxBank.looped(SfxBank.file(&"sfx_chuva"))
	EventBus.area_changed.connect(_on_area)
	EventBus.modal_opened.connect(func(id): _on_modal(id, true))
	EventBus.modal_closed.connect(func(id): _on_modal(id, false))
	EventBus.dialog_requested.connect(func(_l): _dialog_open += 1)
	EventBus.dialog_finished.connect(func(): _dialog_open = maxi(_dialog_open - 1, 0))
	EventBus.reward_requested.connect(func(_r): EventBus.sfx_requested.emit(&"sfx_missao"))
	_pick_theme()

func _new_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.volume_db = SILENT_DB
	add_child(p)
	return p

func _theme_stream(id: StringName) -> AudioStreamWAV:
	if not _streams.has(id):
		var path := "%s%s.wav" % [FOLDER, THEMES[id]]
		_streams[id] = SfxBank.looped(load(path)) if ResourceLoader.exists(path) else null
	return _streams[id]

func _on_area(area_id: StringName) -> void:
	area = area_id
	_pick_theme()

func _on_modal(id: StringName, opened: bool) -> void:
	if opened:
		_modals.append(id)
	else:
		_modals.erase(id)
	_pick_theme()

## Qual trilha vale agora, pelo ambiente e pelas telas abertas.
func wanted_theme() -> StringName:
	for id in _modals:
		if id in SILENT_MODALS:
			return &""
	if &"brincar" in _modals:
		return &"brincar"
	return AREA_THEMES.get(area, &"rua")

func _pick_theme() -> void:
	var wanted := wanted_theme()
	if wanted == theme:
		return
	theme = wanted
	var old := _live
	if old != null and old not in _fading_out:
		_fading_out.append(old)        # a antiga some devagar
	_live = null
	if wanted == &"" or _theme_stream(wanted) == null:
		return
	_live = _b if old == _a else _a
	_fading_out.erase(_live)           # se ainda estava sumindo (troca rápida), reaproveita
	_live.stream = _theme_stream(wanted)
	_live.volume_db = SILENT_DB
	_live.play()

## Quantas trilhas estão tocando (nunca mais de uma depois da transição).
func audible_tracks() -> int:
	var n := 0
	for p in [_a, _b]:
		if p.playing and p.volume_db > SILENT_DB + 1.0:
			n += 1
	return n

func tracks_playing() -> int:
	return (1 if _a.playing else 0) + (1 if _b.playing else 0)

func live_player() -> AudioStreamPlayer:
	return _live

func rain_player() -> AudioStreamPlayer:
	return _rain

func _wants_duck() -> bool:
	return external_duck or _dialog_open > 0 or (GameState.house != null and GameState.house.radio_on)

func _process(delta: float) -> void:
	duck = move_toward(duck, 1.0 if _wants_duck() else 0.0, delta * 2.5)
	var step := (MUSIC_DB - SILENT_DB) / FADE_SECONDS * delta
	for p in _fading_out.duplicate():
		p.volume_db = move_toward(p.volume_db, SILENT_DB, step)
		if p.volume_db <= SILENT_DB + 0.01:
			p.stop()
			_fading_out.erase(p)
	if _live != null:
		_live.volume_db = move_toward(_live.volume_db, MUSIC_DB + DUCK_DB * duck, step)
	_update_rain(delta)

func _update_rain(delta: float) -> void:
	var weather := GameState.weather
	var level := weather.intensity if weather != null else 0.0
	var base := RAIN_INDOORS_DB if area != AreaManager.STREET else RAIN_DB
	var want := lerpf(SILENT_DB, base, clampf(level, 0.0, 1.0)) if level > 0.03 else SILENT_DB
	_rain.volume_db = move_toward(_rain.volume_db, want, delta * 40.0)
	if want > SILENT_DB and not _rain.playing:
		_rain.play()
	elif want == SILENT_DB and _rain.playing and _rain.volume_db <= SILENT_DB + 0.01:
		_rain.stop()
