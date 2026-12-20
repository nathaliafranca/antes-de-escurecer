# Registro de decisões

Formato: **Decisão** — por quê — consequência.

## 001 — Jogo leve e acessível (2026-12-20)
Cozy RPG estilo Stardew/Pokémon clássico, para qualquer pessoa. Build web (itch.io) + Windows, renderer Compatibility, controles mínimos, sem game over, acessibilidade desde o início.

## 002 — Stack
Godot 4.x, GDScript, Git/GitHub. Testes com GUT. Código em inglês, textos do jogo em pt-BR com chaves de tradução.

## 003 — Visual
Tiles 16x16, viewport 320x180, movimento suave em 4 direções (sem diagonal). Assets provisórios; packs só com licença CC0 verificada.

## 004 — Regras de negócio
Valores da paciência da mãe (e demais atributos) só são definidos na implementação do M4, com aprovação da autora.

## 005 — Versões
Godot 4.8 (winget) e GUT 9.6.1 (em addons/gut). Renderer Compatibility.

## 006 — Movimento em 4 direções
Na diagonal o personagem mantém o eixo anterior (padrão: vertical, pois começa virado para baixo). Evita zigue-zague entre eixos. Lógica pura em `MovementRules`.

## 007 — Mapa em texto
A rua é definida em `data/maps/rua_01.txt` (1 caractere = 1 tile) e montada por `Street` via `MapLayout` (lógica pura, testável). Tileset provisório gerado em `assets/placeholder/`. Trocar para pintura no editor do Godot fica para quando houver arte final.

## 008 — Resolução 480x270
Sobe de 320x180 para 480x270 (tiles 16x16) para comportar cenário mais denso. Mapa ampliado para 48x24 tiles. Lista de assets e direção de arte em `docs/ASSETS.md`.

## 009 — Interação (M3)
`Interactable` (Area2D, camada 2) + `InteractionDetector` no jogador escolhem o objeto mais próximo; `EventBus` (autoload) leva diálogo e alvo para HUD/DialogBox. Objetos definidos em `data/interactables/*.tres` e posicionados por letras minúsculas no mapa de texto. Jogador ganha o estado `Interacting`.

## 010 — Art Asset Contract
`docs/ART_GUIDELINES.md` v1.0 (proposta): frame de criança 24x32, âncora centro-base, camadas com palette swap, y-sort pela origem, sidecars .json. Nenhuma mudança visual aplicada no código ainda.
