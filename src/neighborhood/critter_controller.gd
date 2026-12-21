class_name CritterController
extends Node
## Os bichinhos do bairro (arte do PR #86): o gato preto cochilando no muro, o pardal no fio que levanta
## voo quando a criança chega perto, as borboletas perto das flores e os pintinhos atrás da galinha.
## Nenhum tem colisão nem interação; todos somem junto com a rua nos interiores. Cada um tem o seu
## próprio ritmo (fase e velocidade sorteadas) para nada bater no mesmo compasso. Na chuva as
## borboletas somem e os pintinhos seguem a galinha até o abrigo.

const TEX_CAT: Texture2D = preload("res://assets/fx/lanche/fx_gato_preto.png")          # 4 quadros de 24×16, 2 fps
const TEX_SPARROW: Texture2D = preload("res://assets/fx/lanche/fx_pardal.png")          # 4 de 16×16, 2 fps
const TEX_SPARROW_FLY: Texture2D = preload("res://assets/fx/lanche/fx_pardal_voo.png")  # 4 de 16×16, 10 fps
const TEX_BUTTERFLY: Texture2D = preload("res://assets/fx/lanche/fx_borboleta.png")     # 4 de 12×12, 9 fps
const TEX_CHICK: Texture2D = preload("res://assets/fx/lanche/fx_pintinho.png")          # 4 de 12×12, 6 fps
## O gato dorme no alto do muro da casa do vizinho (muro em (548,111), 26 de altura: o topo fica em y 85).
const CAT_FEET := Vector2(550, 88)
const CAT_SORT_Y := 111.5                     # na frente do muro (base em 111) e atrás de quem anda na calçada
## Centros de voo das borboletas (perto dos arbustos floridos do gramado).
const BUTTERFLY_SPOTS: Array[Vector2] = [Vector2(346, 256), Vector2(88, 262), Vector2(560, 258)]
const CHICKS := 3
const CHICK_DELAY := 0.55                     # segundos de atraso de cada filhote atrás da galinha
const TRAIL_SECONDS := 3.0

var cat: Sprite2D
var sparrow: Sprite2D
var sparrow_ai := SparrowBehavior.new()
var butterflies: Array[Sprite2D] = []
var chicks: Array[Sprite2D] = []
var raining := false

var _street: Street
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _cat_rate := 1.0
var _cat_phase := 0.0
var _bf: Array[Dictionary] = []
var _chick_phase: Array[float] = []
var _trail: Array[Vector3] = []               # (tempo, x, y) dos pés da galinha-mãe

func _ready() -> void:
	_street = get_parent() as Street
	_rng.randomize()
	sparrow_ai = SparrowBehavior.new()
	_populate.call_deferred()

func _add(node: Node) -> void:
	_street.add_child(node)
	_street.scenery_nodes.append(node)

func _critter(texture: Texture2D, frame_size: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = 4
	s.centered = false
	s.offset = Vector2(-frame_size.x / 2.0, -frame_size.y)        # a âncora é o centro da base (os pés)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return s

func _populate() -> void:
	cat = _critter(TEX_CAT, Vector2(24, 16))
	cat.position = Vector2(CAT_FEET.x, CAT_SORT_Y)
	cat.offset.y = CAT_FEET.y - CAT_SORT_Y - 16.0              # os pés em y 88, desenhado na frente do muro
	_cat_rate = _rng.randf_range(0.7, 1.3)
	_cat_phase = _rng.randf_range(0.0, 4.0)
	_add(cat)
	sparrow = _critter(TEX_SPARROW, Vector2(16, 16))
	sparrow.z_index = 11                                        # pousado NO fio (acima da camada dos fios)
	sparrow.position = SparrowBehavior.PERCH
	_add(sparrow)
	for i in BUTTERFLY_SPOTS.size():
		var b := _critter(TEX_BUTTERFLY, Vector2(12, 12))
		b.z_index = 4
		_add(b)
		butterflies.append(b)
		_bf.append({"rate": _rng.randf_range(0.8, 1.25), "phase": _rng.randf_range(0.0, TAU), "w1": _rng.randf_range(1.2, 2.2),
				"w2": _rng.randf_range(1.8, 3.2), "a": _rng.randf_range(18.0, 30.0), "b": _rng.randf_range(8.0, 16.0)})
	for j in CHICKS:
		var c := _critter(TEX_CHICK, Vector2(12, 12))
		_add(c)
		chicks.append(c)
		_chick_phase.append(_rng.randf_range(0.0, 4.0))

func _process(delta: float) -> void:
	if cat == null or GameClock.is_stopped():
		return
	_t += delta
	var weather := GameState.weather
	raining = weather != null and (weather.is_active())
	_update_cat()
	_update_sparrow(delta)
	_update_butterflies()
	_update_chicks()

func _update_cat() -> void:
	# o cochilo: o quadro troca devagar e, de vez em quando, o gato demora num quadro
	cat.frame = int(_t * 2.0 * _cat_rate + _cat_phase) % 4

func _update_sparrow(delta: float) -> void:
	var player := _street.player
	var on_street := player != null and player.get_parent() == _street
	var before := sparrow_ai.state
	sparrow_ai.tick(delta, player.global_position.x if on_street else 0.0, on_street)
	if before == SparrowBehavior.PERCHED and sparrow_ai.state == SparrowBehavior.FLYING:
		EventBus.sfx_requested.emit(&"sfx_passarinho")          # o pardal levanta voo (som provisório)
	sparrow.visible = sparrow_ai.is_visible()
	sparrow.position = sparrow_ai.pos
	sparrow.flip_h = sparrow_ai.facing < 0.0
	if sparrow_ai.is_flying():
		sparrow.texture = TEX_SPARROW_FLY
		sparrow.frame = int(_t * 10.0) % 4
	else:
		sparrow.texture = TEX_SPARROW
		sparrow.frame = int(_t * 2.0 + 1.7) % 4

func _update_butterflies() -> void:
	for i in butterflies.size():
		var b := butterflies[i]
		b.visible = not raining and not _is_night()
		if not b.visible:
			continue
		var p: Dictionary = _bf[i]
		var c := BUTTERFLY_SPOTS[i]
		var tt := _t * float(p["rate"]) + float(p["phase"])
		b.position = c + Vector2(float(p["a"]) * sin(tt * float(p["w1"])), float(p["b"]) * cos(tt * float(p["w2"])))
		b.frame = int(_t * 9.0 * float(p["rate"]) + float(p["phase"])) % 4

func _is_night() -> bool:
	return GameClock.model.minutes >= 18.5 * 60.0

func _update_chicks() -> void:
	var hen := _hen_feet()
	_trail.append(Vector3(_t, hen.x, hen.y))
	while not _trail.is_empty() and _t - _trail[0].x > TRAIL_SECONDS:
		_trail.pop_front()
	for j in chicks.size():
		var c := chicks[j]
		var at := _sample_trail(_t - CHICK_DELAY * (j + 1))
		c.position = at + Vector2(3.0 * (j % 2 * 2 - 1), 1.0)
		c.frame = int(_t * 6.0 + _chick_phase[j]) % 4

## Onde a galinha-mãe estava `when` (tempo do jogo); antes do começo do rastro, onde ela está agora.
func _sample_trail(when: float) -> Vector2:
	if _trail.is_empty():
		return Vector2.ZERO
	var best := _trail[0]
	for p in _trail:
		if p.x <= when:
			best = p
		else:
			break
	return Vector2(best.y, best.z)

func _hen_feet() -> Vector2:
	var nb := _street.get_node_or_null("NeighborhoodController") as NeighborhoodController
	return nb.hen_feet(0) if nb != null else Vector2.ZERO
