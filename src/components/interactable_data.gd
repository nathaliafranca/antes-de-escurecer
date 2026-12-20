class_name InteractableData
extends Resource
## Dados de um objeto interagível (editáveis em arquivo, sem mexer em código).

## Letra minúscula usada no mapa de texto para posicionar este objeto.
@export var map_symbol: String = ""
@export var id: StringName = &""
## Texto do prompt: "E: <prompt>".
@export var prompt: String = "Interagir"
## Falas exibidas ao interagir (provisório até existirem as mecânicas reais).
@export var lines: PackedStringArray = PackedStringArray()
## Retângulo do visual provisório, relativo ao centro do tile marcado no mapa.
@export var visual_rect: Rect2 = Rect2(-6, -12, 12, 16)
@export var color: Color = Color.WHITE
## Se não vazio, interagir coloca este item no inventário e remove o objeto do mapa.
@export var give_item: StringName = &""
## Tamanho da área de interação em pixels (padrão: 20×20, centrada no ponto do objeto).
@export var area_size: Vector2 = Vector2(20, 20)
