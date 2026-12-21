#!/usr/bin/env python3
"""Gera os recursos do jogador a partir da arte do Codex.

Entrada:  art_source/conserto/sequencia.json   (folhas, ordem e tempo dos quadros, calçado por estado,
                                                deslocamentos da cadeira e a recompensa)
Saídas:   data/character/player_default.tres   aparência: camadas, rampas de cor, folhas das cenas e
                                                variantes do chinelo por estado da missão
          data/character/player_clips.tres     tempos dos clipes e deslocamentos em relação à cadeira

O jogo NÃO depende de art_source em execução. Rode de novo quando a sequência mudar:

    python tools/build_player.py            # gera
    python tools/build_player.py --check    # só confere se está em dia (para o CI)
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SEQ = ROOT / "art_source" / "conserto" / "sequencia.json"
OUT_APPEARANCE = ROOT / "data" / "character" / "player_default.tres"
OUT_CLIPS = ROOT / "data" / "character" / "player_clips.tres"
BASE = "assets/sprites/characters/player"

# (id, pasta, prefixo do arquivo, rampa de cores). O acessório só existe nas cenas (sem andar/parado).
LAYERS = [
    ("body", "body", "char_player_body_base", "skin"),
    ("footwear", "footwear", "char_player_footwear_chinelo", ""),
    ("outfit", "outfit", "char_player_outfit_sol", ""),
    ("eyes", "eyes", "char_player_eyes_padrao", "eyes"),
    ("hair_front", "hair_front", "char_player_hair_front_cacheado", "hair"),
    ("accessory", "accessory", None, ""),
]
RAMPS = {
    "skin_ramp": ["EFA979", "D98C61", "98563B", "542F30"],
    "hair_ramp": ["98563B", "754035", "542F30", "38212B"],
    "eye_ramp": ["542F30", "38212B"],
}
# Colunas em que o personagem está SENTADO (texto do pedido de integração do PR #18): quadros 2 e 3
# de sentar, todo o consertar e o quadro 0 de comemorar.
SEATED = {"sentar": [2, 3], "consertar": [0, 1, 2, 3], "comemorar": [0]}
POSES = ("idle", "walk")


def ext_id(path: str) -> str:
    return re.sub(r"[^a-z0-9]+", "_", Path(path).stem.lower())


def color_array(hexes: list[str]) -> str:
    parts = []
    for h in hexes:
        r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
        parts.append(f"{r!r}, {g!r}, {b!r}, 1")
    return "PackedColorArray(" + ", ".join(parts) + ")"


def appearance(seq: dict) -> str:
    paths: dict[str, str] = {}   # id -> caminho relativo

    def tex(path: str) -> str:
        paths[ext_id(path)] = path
        return f'ExtResource("{ext_id(path)}")'

    subs = []
    for lid, folder, prefix, ramp in LAYERS:
        lines = [f'[sub_resource type="Resource" id="layer_{lid}"]', 'script = ExtResource("l")',
                 f'id = &"{lid}"']
        if prefix:
            for pose in POSES:
                if lid == "footwear":
                    # o calçado base é o chinelo inteiro (estado idle), igual ao que já existia
                    lines.append(f"{pose} = {tex(seq['footwear']['idle'][pose])}")
                else:
                    lines.append(f"{pose} = {tex(f'{BASE}/{folder}/{prefix}_{pose}.png')}")
        if lid == "outfit":
            # roupa molhada de chuva (PR #28): só existe andando; parada usa o quadro 0
            lines.append(f"wet_walk = {tex(f'{BASE}/outfit/garoa/char_player_outfit_sol_molhada_walk.png')}")
        lines.append(f'ramp = &"{ramp}"')
        clips = [(c, v["sheets"][lid]) for c, v in seq["clips"].items() if lid in v["sheets"]]
        if clips:
            body = ",\n".join(f'&"{c}": {tex(p)}' for c, p in clips)
            lines.append("clips = {\n" + body + "\n}")
        if lid == "footwear":
            states = []
            for state in ("idle", "broken", "fixed"):
                inner = ",\n".join(f'&"{k}": {tex(v)}' for k, v in seq["footwear"][state].items())
                states.append(f'&"{state}": {{\n{inner}\n}}')
            lines.append("variants = {\n" + ",\n".join(states) + "\n}")
        subs.append("\n".join(lines))
    head = ['[gd_resource type="Resource" script_class="PlayerAppearance" load_steps=%d format=3]\n']
    ext = ['[ext_resource type="Script" path="res://src/entities/player/player_appearance.gd" id="a"]',
           '[ext_resource type="Script" path="res://src/entities/player/character_layer.gd" id="l"]']
    for i, p in sorted(paths.items()):
        ext.append(f'[ext_resource type="Texture2D" path="res://{p}" id="{i}"]')
    head[0] = head[0] % (len(ext) + len(subs) + 1)
    res = ["[resource]", 'script = ExtResource("a")',
           "layers = Array[ExtResource(\"l\")]([" + ", ".join(f'SubResource("layer_{l[0]}")' for l in LAYERS) + "])"]
    for name, hexes in RAMPS.items():
        res.append(f"{name} = {color_array(hexes)}")
    return "\n".join(head + ext + [""] + ["\n\n".join(s for s in subs) + "\n"] + res) + "\n"


def clips_resource(seq: dict) -> str:
    chair = seq["chair"]
    lines = ['[gd_resource type="Resource" script_class="ClipSet" load_steps=2 format=3]', "",
             '[ext_resource type="Script" path="res://src/entities/player/clip_set.gd" id="1"]', "",
             "[resource]", 'script = ExtResource("1")',
             f"frame_size = Vector2i({seq['frame'][0]}, {seq['frame'][1]})",
             f"row = {chair['row']}",
             f"offset_standing = Vector2({chair['visual_offset_standing'][0]}, {chair['visual_offset_standing'][1]})",
             f"offset_seated = Vector2({chair['visual_offset_seated'][0]}, {chair['visual_offset_seated'][1]})"]
    entries = []
    for name, clip in seq["clips"].items():
        entries.append(f'&"{name}": {{\n"order": {json.dumps(clip["order"])},\n"frame_ms": {clip["frame_ms"]},\n'
                       f'"seated": {json.dumps(SEATED[name])}\n}}')
    lines.append("clips = {\n" + ",\n".join(entries) + "\n}")
    return "\n".join(lines) + "\n"


def outputs() -> dict[Path, str]:
    seq = json.loads(SEQ.read_text(encoding="utf-8"))
    return {OUT_APPEARANCE: appearance(seq), OUT_CLIPS: clips_resource(seq)}


def main(argv: list[str]) -> int:
    files = outputs()
    if "--check" in argv:
        stale = [p for p, t in files.items() if not p.exists() or p.read_text(encoding="utf-8") != t]
        if stale:
            print("ERRO: desatualizado:", ", ".join(p.relative_to(ROOT).as_posix() for p in stale))
            print("Rode: python tools/build_player.py")
            return 1
        print("OK: recursos do jogador em dia.")
        return 0
    for p, t in files.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(t, encoding="utf-8", newline="\n")
        print("gerado", p.relative_to(ROOT).as_posix())
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
