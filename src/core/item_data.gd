class_name ItemData
extends Resource
## Definição de um item (dados). O ícone provisório é uma cor até existir arte.

@export var id: StringName = &""
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Ícone de 16×16 (opcional). Sem ele, o inventário mostra um quadrado colorido.
@export var icon: Texture2D
