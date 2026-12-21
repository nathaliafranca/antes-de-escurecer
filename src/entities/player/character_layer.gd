class_name CharacterLayer
extends Resource
## Uma camada do personagem: o par de sheets (parado e andando) e qual rampa de cor ela usa.

@export var id: StringName = &""
## Sheet parado: 24×128 (1 coluna × 4 direções).
@export var idle: Texture2D
## Sheet andando: 96×128 (4 quadros × 4 direções).
@export var walk: Texture2D
## Rampa de cores que esta camada troca: "skin", "hair", "eyes" ou "" (nenhuma, cores fixas).
@export var ramp: StringName = &""

## Folha andando 96×128 da versão MOLHADA desta camada (roupa de chuva). Parada usa o quadro 0.
@export var wet_walk: Texture2D

## Folhas das animações de cena: nome do clipe (sentar, consertar, comemorar) → Texture2D.
@export var clips: Dictionary = {}
## Variantes por estado da missão do chinelo (idle, broken, fixed) → {idle, walk, sentar} → Texture2D.
## O que não estiver aqui usa `idle`/`walk` acima.
@export var variants: Dictionary = {}
