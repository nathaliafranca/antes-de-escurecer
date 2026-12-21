class_name ClipSet
extends Resource
## Animações de cena do jogador (sentar, consertar, comemorar): ordem e tempo dos quadros e
## quando o personagem está sentado. Gerado por tools/build_player.py a partir da sequencia.json
## do Codex; o jogo não depende de art_source.

## Quadro do sheet: 24×32, origem no centro-base.
@export var frame_size := Vector2i(24, 32)
## Linha do sheet usada nas cenas (0 = para baixo).
@export var row := 0
## Deslocamento do visual em relação à base da cadeira: em pé e sentado.
@export var offset_standing := Vector2(0, 6)
@export var offset_seated := Vector2(0, 3)
## nome → {order: [colunas na ordem de exibição], frame_ms: int, seated: [colunas sentadas]}
@export var clips: Dictionary = {}

func has_clip(clip_name: StringName) -> bool:
	return clips.has(clip_name)

func order(clip_name: StringName) -> Array:
	return clips.get(clip_name, {}).get("order", [])

func frame_seconds(clip_name: StringName) -> float:
	return float(clips.get(clip_name, {}).get("frame_ms", 0)) / 1000.0

func duration_seconds(clip_name: StringName) -> float:
	return frame_seconds(clip_name) * order(clip_name).size()

## O personagem está sentado neste quadro do clipe?
func is_seated(clip_name: StringName, column: int) -> bool:
	return column in clips.get(clip_name, {}).get("seated", [])

## Deslocamento (em relação à base da cadeira) do visual neste quadro.
func offset_for(clip_name: StringName, column: int) -> Vector2:
	return offset_seated if is_seated(clip_name, column) else offset_standing
