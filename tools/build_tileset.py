#!/usr/bin/env python3
"""Gera data/tilesets/rua.tres (TileSet do Godot) a partir de assets/tilesets/tileset_rua.json.

O JSON (do Codex) é a fonte da verdade do atlas: nome → coordenada [coluna, linha], se é sólido e,
nas peças de transição, a máscara de vizinhos. Rode de novo sempre que o JSON ou o atlas mudarem:

    python tools/build_tileset.py            # reescreve data/tilesets/rua.tres
    python tools/build_tileset.py --check    # só confere se o .tres está em dia (para o CI)

Estrutura gerada:
  - fonte 0: atlas da rua (tiles 16×16, sem margem). Peças "mata_*" sólidas (colisão do tile inteiro).
  - fonte 1: tileset provisório (prédio e árvore isolada), mantido até as fachadas e árvores do Codex.
  - terrain set 0 "grama" e terrain set 1 "asfalto", modo Match Corners and Sides. Cada bit da
    máscara (N, NE, E, SE, S, SW, W, NW) vira um peering bit; o "fundo" (calçada) é terreno vazio.
  - dados customizados por tile: "name" (texto) e "mask" (int, -1 se não for transição).
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
JSON_PATH = ROOT / "assets" / "tilesets" / "tileset_rua.json"
OUT_PATH = ROOT / "data" / "tilesets" / "rua.tres"

# Ordem dos bits da máscara (contrato do Codex) → peering bit do Godot.
MASK_TO_PEERING = ["top_side", "top_right_corner", "right_side", "bottom_right_corner",
                   "bottom_side", "bottom_left_corner", "left_side", "top_left_corner"]

FULL = "PackedVector2Array(-8, -8, 8, -8, 8, 8, -8, 8)"
TREE = "PackedVector2Array(-6, -6, 6, -6, 6, 8, -6, 8)"


def terrain_of(name: str) -> int | None:
    """terrain set (0 grama, 1 asfalto) a que a peça pertence, ou None."""
    if name.startswith("grama_"):
        return 0
    if name.startswith("asfalto_"):
        return 1
    return None


def build() -> str:
    data = json.loads(JSON_PATH.read_text(encoding="utf-8"))
    tiles: dict = data["tiles"]
    lines: list[str] = []
    out = lines.append

    out('[gd_resource type="TileSet" load_steps=4 format=3]')
    out("")
    out('[ext_resource type="Texture2D" path="res://assets/tilesets/tileset_rua.png" id="1"]')
    out('[ext_resource type="Texture2D" path="res://assets/placeholder/tileset.png" id="2"]')
    out("")
    out('[sub_resource type="TileSetAtlasSource" id="rua"]')
    out('texture = ExtResource("1")')
    out("texture_region_size = Vector2i(16, 16)")
    for name, t in sorted(tiles.items(), key=lambda kv: (kv[1]["atlas"][1], kv[1]["atlas"][0])):
        c, r = t["atlas"]
        p = f"{c}:{r}/0"
        out(f"{p} = 0")
        ts = terrain_of(name)
        if ts is not None:
            mask = t.get("mask", 255)  # peças simples (grama_0..3) são "miolo": todos os vizinhos
            out(f"{p}/terrain_set = {ts}")
            out(f"{p}/terrain = 0")
            for bit, peering in enumerate(MASK_TO_PEERING):
                if mask & (1 << bit):
                    out(f"{p}/terrains_peering_bit/{peering} = 0")
        if t.get("solid"):
            out(f"{p}/physics_layer_0/polygon_0/points = {FULL}")
        out(f'{p}/custom_data_0 = "{name}"')
        out(f"{p}/custom_data_1 = {t.get('mask', -1)}")
    out("")
    out('[sub_resource type="TileSetAtlasSource" id="placeholder"]')
    out('texture = ExtResource("2")')
    out("texture_region_size = Vector2i(16, 16)")
    out("3:0/0 = 0")
    out(f"3:0/0/physics_layer_0/polygon_0/points = {FULL}")
    out('3:0/0/custom_data_0 = "placeholder_predio"')
    out("3:0/0/custom_data_1 = -1")
    out("4:0/0 = 0")
    out(f"4:0/0/physics_layer_0/polygon_0/points = {TREE}")
    out('4:0/0/custom_data_0 = "placeholder_arvore"')
    out("4:0/0/custom_data_1 = -1")
    out("")
    out("[resource]")
    out("tile_size = Vector2i(16, 16)")
    out("terrain_set_0/mode = 0")
    out('terrain_set_0/terrain_0/name = "grama"')
    out("terrain_set_0/terrain_0/color = Color(0.45, 0.7, 0.3, 1)")
    out("terrain_set_1/mode = 0")
    out('terrain_set_1/terrain_0/name = "asfalto"')
    out("terrain_set_1/terrain_0/color = Color(0.35, 0.35, 0.42, 1)")
    out("physics_layer_0/collision_layer = 1")
    out('custom_data_layer_0/name = "name"')
    out("custom_data_layer_0/type = 4")
    out('custom_data_layer_1/name = "mask"')
    out("custom_data_layer_1/type = 2")
    out('sources/0 = SubResource("rua")')
    out('sources/1 = SubResource("placeholder")')
    return "\n".join(lines) + "\n"


def main(argv: list[str]) -> int:
    text = build()
    if "--check" in argv:
        if not OUT_PATH.exists() or OUT_PATH.read_text(encoding="utf-8") != text:
            print("ERRO: data/tilesets/rua.tres está desatualizado. Rode: python tools/build_tileset.py")
            return 1
        print("OK: data/tilesets/rua.tres está em dia com o JSON.")
        return 0
    OUT_PATH.write_text(text, encoding="utf-8", newline="\n")
    print(f"gerado {OUT_PATH.relative_to(ROOT)} ({len(text.splitlines())} linhas)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
