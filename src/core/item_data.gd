class_name ItemData
extends Resource
## Definição de um item (dados). O ícone provisório é uma cor até existir arte.

@export var id: StringName = &""
@export var display_name: String = ""
@export var color: Color = Color.WHITE
## Ícone de 16×16 (opcional). Sem ele, o inventário mostra um quadrado colorido.
@export var icon: Texture2D
## Como se usa na mochila: "" (não se usa), "sweet" (doce), "popsicle" (picolé), "fruit" (fruta),
## "food" (comida) ou "collectible" (colecionável: só guarda).
@export var kind: StringName = &""
## Item que ganha ao consumir este (ex.: chiclete dá uma figurinha).
@export var bonus_item: StringName = &""
## Lembrança do caderno registrada na primeira vez que consome.
@export var memory: StringName = &""
