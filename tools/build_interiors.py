#!/usr/bin/env python3
"""Gera, para cada interior, o TileSet e os dados da sala a partir da arte do Codex.

Entradas (por interior <id>, ex.: casa):
  art_source/interior_<id>/layout.json     guia de montagem: tamanho, deslocamento na tela, entrada,
                                           saída, objetos (base em pixels) e propostas de interação
  assets/tilesets/tileset_interior_<id>.json  atlas e grade de tiles da sala (22×12)
  assets/sprites/props/interior_<id>/<objeto>.json  canvas e footprint (colisão) de cada objeto
  assets/sprites/npcs/<nome>/npc_<nome>_idle.png    NPCs parados (frame 24×40, 4 direções)

Saídas:
  data/tilesets/interior_<id>.tres   TileSet (dado customizado "name" = número do tile)
  data/interiors/<id>.json           sala pronta para o jogo (lida por InteriorData)

Uso:
    python tools/build_interiors.py            # gera tudo
    python tools/build_interiors.py --check    # só confere se está em dia (para o CI)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent

# Área de piso da sala (pés do jogador), em pixels locais: (6,48) até (346,184), conforme os PRs.
FLOOR = [6, 48, 340, 136]
NPC_FRAME = [24, 40]


def interiors() -> list[str]:
    return sorted(p.parent.name.removeprefix("interior_") for p in (ROOT / "art_source").glob("interior_*/layout.json"))


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def res(path: Path) -> str:
    return "res://" + path.relative_to(ROOT).as_posix()


def build_tileset(interior: str) -> str:
    atlas = load(ROOT / "assets" / "tilesets" / f"tileset_interior_{interior}.json")
    png = ROOT / "assets" / "tilesets" / f"tileset_interior_{interior}.png"
    lines = ['[gd_resource type="TileSet" load_steps=3 format=3]', "",
             f'[ext_resource type="Texture2D" path="{res(png)}" id="1"]', "",
             '[sub_resource type="TileSetAtlasSource" id="sala"]', 'texture = ExtResource("1")',
             "texture_region_size = Vector2i(16, 16)"]
    for name, t in sorted(atlas["tiles"].items(), key=lambda kv: (kv[1]["atlas"][1], kv[1]["atlas"][0])):
        c, r = t["atlas"]
        lines.append(f"{c}:{r}/0 = 0")
        lines.append(f'{c}:{r}/0/custom_data_0 = "{name}"')
    lines += ["", "[resource]", "tile_size = Vector2i(16, 16)", 'custom_data_layer_0/name = "name"',
              "custom_data_layer_0/type = 4", 'sources/0 = SubResource("sala")']
    return "\n".join(lines) + "\n"


def asset_path(interior: str, asset: str) -> Path:
    if asset.startswith("npc_"):
        who = asset.split("_")[1]
        return ROOT / "assets" / "sprites" / "npcs" / who / f"{asset}.png"
    return ROOT / "assets" / "sprites" / "props" / f"interior_{interior}" / f"{asset}.png"


def build_room(interior: str) -> str:
    layout = load(ROOT / "art_source" / f"interior_{interior}" / "layout.json")
    atlas = load(ROOT / "assets" / "tilesets" / f"tileset_interior_{interior}.json")
    props = []
    for p in layout["props"]:
        png = asset_path(interior, p["asset"])
        is_npc = p["asset"].startswith("npc_")
        entry: dict = {"asset": res(png), "base": p["base"], "kind": "npc" if is_npc else "prop"}
        if is_npc:
            entry["id"] = p["asset"].split("_")[1]
            entry["frame"] = NPC_FRAME
            entry["canvas"] = list(Image.open(png).size)
        else:
            side = load(png.with_suffix(".json"))
            entry["id"] = p["asset"].removeprefix("prop_")
            entry["canvas"] = side["canvas"]
            entry["footprint"] = side["footprint"]
        ip = p.get("interaction_proposal")
        entry["interaction"] = {"id": ip["id"], "rect": [ip["x"], ip["y"], ip["w"], ip["h"]]} if ip else None
        props.append(entry)
    room = {
        "id": interior,
        "size": layout["canvas"],
        "offset": layout["offset"],
        "spawn": layout["spawn"],
        "exit": layout["exit"],
        "floor": FLOOR,
        "tileset": res(ROOT / "data" / "tilesets" / f"interior_{interior}.tres"),
        "grid": atlas["grid"],
        "props": props,
    }
    return json.dumps(room, ensure_ascii=False, indent=1) + "\n"


def outputs() -> dict[Path, str]:
    out: dict[Path, str] = {}
    for i in interiors():
        out[ROOT / "data" / "tilesets" / f"interior_{i}.tres"] = build_tileset(i)
        out[ROOT / "data" / "interiors" / f"{i}.json"] = build_room(i)
    return out


def main(argv: list[str]) -> int:
    files = outputs()
    if "--check" in argv:
        stale = [p for p, t in files.items() if not p.exists() or p.read_text(encoding="utf-8") != t]
        if stale:
            print("ERRO: desatualizado:", ", ".join(p.relative_to(ROOT).as_posix() for p in stale))
            print("Rode: python tools/build_interiors.py")
            return 1
        print(f"OK: {len(files)} arquivo(s) de interior em dia.")
        return 0
    for p, t in files.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(t, encoding="utf-8", newline="\n")
        print("gerado", p.relative_to(ROOT).as_posix())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
