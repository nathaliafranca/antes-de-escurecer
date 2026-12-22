#!/usr/bin/env python3
"""Gera data/street/scenery.json (o cenário da rua) a partir da arte do Codex.

Entradas:
  art_source/rua_nivel_1/layout.json   guia de montagem: base (pixels globais) de cada objeto, camada
                                       (ground | entities | roof | overhead), marcadores das portas e
                                       dos objetos interagíveis, suportes do varal e sombras
  assets/sprites/**/<objeto>.json      canvas, origem, footprint (colisão) e copa (overhead) de cada um

Saída: data/street/scenery.json, lido em tempo de execução por StreetScenery (o jogo NÃO depende de
art_source). Rode de novo quando o layout ou os sidecars mudarem:

    python tools/build_street.py            # gera
    python tools/build_street.py --check    # só confere se está em dia (para o CI)
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAYOUT = ROOT / "art_source" / "rua_nivel_1" / "layout.json"
OUT = ROOT / "data" / "street" / "scenery.json"


def res(path: Path) -> str:
    return "res://" + path.relative_to(ROOT).as_posix()


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


## Objetos do layout do Codex que a engenharia tira do jogo (id gerado → motivo). O layout em art_source não é editado.
REMOVED = {
    "prop_varal_0": "PR #89: o varal de baixo dá lugar à pracinha (o varal da vizinha é outro e fica)",
}


def build() -> str:
    layout = load(LAYOUT)
    files = {name: ROOT / rel for name, rel in layout["files"].items()}
    shadows = layout["shadows"]
    counts: dict[str, int] = {}
    objects = []
    for obj in layout["objects"]:
        asset = obj["asset"]
        png = files[asset]
        side = load(png.with_suffix(".json"))
        n = counts.get(asset, 0)
        counts[asset] = n + 1
        if f"{asset}_{n}" in REMOVED:
            continue
        entry = {
            "id": f"{asset}_{n}",
            "asset": asset,
            "texture": res(png),
            "layer": obj["layer"],
            "base": obj["base"],
            "canvas": side["canvas"],
            "origin": side["origin"],
            "footprint": side.get("footprint"),
            "overhead": res(png.parent / side["overhead"]) if side.get("overhead") else None,
            "supports": obj.get("supports"),
            "shadow": shadows["objects"].get(asset),
            "symbol": obj.get("symbol"),
            "interaction_center": obj.get("interaction_center"),
            "hide_on_pickup": bool(obj.get("hide_on_pickup", False)),
            "replace": obj.get("replace"),
            "cell": obj.get("cell"),
        }
        objects.append(entry)
    shadow_files = {n: ROOT / "assets" / "fx" / f"{n}.png" for n in ("fx_shadow_s", "fx_shadow_m", "fx_shadow_l")}
    data = {
        "map": layout["map"],
        "canvas": layout["canvas"],
        "spawn": layout["spawn"],
        "shadow_opacity": shadows["opacity"],
        "player_shadow": shadows["player"],
        "shadow_textures": {n: res(p) for n, p in shadow_files.items()},
        "objects": objects,
    }
    return json.dumps(data, ensure_ascii=False, indent=1) + "\n"


def main(argv: list[str]) -> int:
    text = build()
    if "--check" in argv:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print("ERRO: data/street/scenery.json está desatualizado. Rode: python tools/build_street.py")
            return 1
        print("OK: data/street/scenery.json está em dia.")
        return 0
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(text, encoding="utf-8", newline="\n")
    print(f"gerado {OUT.relative_to(ROOT)} ({len(text.splitlines())} linhas)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
