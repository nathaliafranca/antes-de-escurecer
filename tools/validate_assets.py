#!/usr/bin/env python3
"""Valida os assets de arte contra o contrato em docs/ART_GUIDELINES.md.

Uso:
    python tools/validate_assets.py                 # valida assets/ inteiro
    python tools/validate_assets.py assets/sprites  # só uma pasta
    python tools/validate_assets.py --strict        # avisos também falham

Sai com código 1 se houver ERROS. Requer Pillow (pip install pillow).
"""
from __future__ import annotations

import json
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

try:
    from PIL import Image
except ImportError:  # pragma: no cover
    sys.exit("Pillow não instalado: pip install pillow")

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "assets"
PALETTE_DIR = ROOT / "art_source" / "palette"

# Pastas que não são validadas (arte provisória, fontes e áudio).
SKIP_DIRS = {"placeholder", "fonts", "audio"}

# A área de interação fica no chão, À FRENTE do objeto, logo abaixo da linha de base (contrato §7).
# Por isso pode passar do canvas: até 16 px abaixo da base e 8 px dos lados. O início (y) tem de
# estar na base ou acima dela. O footprint (colisão), esse sim, fica sempre dentro do canvas.
INTERACTION_MARGIN_BELOW = 16
INTERACTION_MARGIN_SIDES = 8

NAME_RE = re.compile(r"^[a-z0-9]+(_[a-z0-9]+)*\.(png|json)$")
CATEGORIES = ("char", "npc", "tileset", "bld", "prop", "veg", "item", "ui", "fx", "portrait")

CHILD_FRAME = (24, 32)
ADULT_FRAME = (24, 40)
WALK_COLS, DIRECTIONS = 4, 4

# Tamanhos fixos (arquivo sem extensão -> (w, h)).
FIXED_SIZES = {
    "fx_shadow_s": (16, 8),
    "fx_shadow_m": (32, 12),
    "fx_shadow_l": (48, 16),
    "ui_dialog_box": (32, 32),
    "ui_keycap": (16, 16),
    "ui_dialog_arrow": (16, 8),
}

# Cores-chave de troca de paleta (camadas do jogador): são permitidas além da paleta mestra.
KEY_COLORS = {
    (0xFF, 0xC0, 0xFF), (0xFF, 0x80, 0xFF), (0xC0, 0x40, 0xC0), (0x80, 0x20, 0x80),  # pele
    (0xC0, 0xFF, 0xC0), (0x60, 0xE0, 0x60), (0x30, 0xA0, 0x30), (0x10, 0x60, 0x10),  # cabelo
    (0x80, 0xFF, 0xFF), (0x20, 0xA0, 0xA0),                                          # olhos
}


@dataclass
class Report:
    errors: list[str] = field(default_factory=list)
    warnings: list[str] = field(default_factory=list)

    def err(self, path: Path, msg: str) -> None:
        self.errors.append(f"ERRO   {_rel(path)}: {msg}")

    def warn(self, path: Path, msg: str) -> None:
        self.warnings.append(f"AVISO  {_rel(path)}: {msg}")


def _rel(path: Path) -> str:
    try:
        return path.resolve().relative_to(ROOT).as_posix()
    except ValueError:
        return str(path)


def load_palette() -> set[tuple[int, int, int]] | None:
    """Paleta mestra (art_source/palette/entardecer.png ou .gpl), se existir."""
    png = PALETTE_DIR / "entardecer.png"
    gpl = PALETTE_DIR / "entardecer.gpl"
    if png.exists():
        img = Image.open(png).convert("RGBA")
        return {p[:3] for p in img.getdata() if p[3] == 255}
    if gpl.exists():
        colors = set()
        for line in gpl.read_text(encoding="utf-8").splitlines():
            m = re.match(r"^\s*(\d+)\s+(\d+)\s+(\d+)", line)
            if m:
                colors.add(tuple(int(g) for g in m.groups()))
        return colors
    return None


def check_name(path: Path, rep: Report) -> str | None:
    if not NAME_RE.match(path.name):
        rep.err(path, "nome inválido (use minúsculas, snake_case, sem acento/espaço)")
        return None
    category = path.stem.split("_")[0]
    if category not in CATEGORIES:
        rep.err(path, f"prefixo '{category}' desconhecido (use um de: {', '.join(CATEGORIES)})")
        return None
    return category


def expected_size(stem: str, size: tuple[int, int], category: str, rep: Report, path: Path) -> None:
    w, h = size
    if stem in FIXED_SIZES:
        if size != FIXED_SIZES[stem]:
            rep.err(path, f"tamanho {w}×{h}, esperado {FIXED_SIZES[stem][0]}×{FIXED_SIZES[stem][1]}")
        return
    if category in ("char", "npc") and stem.endswith(("_walk", "_idle")):
        cols = WALK_COLS if stem.endswith("_walk") else 1
        if w % 24 != 0 or w // 24 != cols:
            rep.err(path, f"largura {w}: esperado {cols} coluna(s) de 24 px = {cols * 24}")
        frame_h = h // DIRECTIONS
        if h % DIRECTIONS != 0 or frame_h not in (CHILD_FRAME[1], ADULT_FRAME[1]):
            rep.err(path, f"altura {h}: esperado 4 linhas de 32 px (criança, 128) ou 40 px (adulto, 160)")
        elif category == "char" and frame_h != CHILD_FRAME[1]:
            rep.err(path, f"camadas 'char_' do jogador usam frame de criança 24×32 (altura 128), recebeu {h}")
    elif category in ("tileset", "bld"):
        if w % 16 or h % 16:
            rep.err(path, f"tamanho {w}×{h} deve ser múltiplo de 16")
    elif category in ("prop", "veg", "portrait"):
        if w % 2:
            rep.err(path, f"largura {w} deve ser par (origem no centro-base cai em pixel inteiro)")
    elif category == "item":
        if size != (16, 16):
            rep.err(path, f"ícone de item deve ser 16×16, recebeu {w}×{h}")


def check_image(path: Path, category: str, palette, rep: Report) -> tuple[int, int] | None:
    try:
        img = Image.open(path)
        img.load()
    except Exception as exc:  # noqa: BLE001
        rep.err(path, f"PNG ilegível: {exc}")
        return None
    if img.mode != "RGBA":
        rep.err(path, f"modo {img.mode}: o contrato exige PNG RGBA de 32 bits")
        img = img.convert("RGBA")
    if "icc_profile" in img.info:
        rep.warn(path, "tem perfil ICC embutido; exporte em sRGB sem perfil")
    pixels = list(img.getdata())
    bad_alpha = sum(1 for p in pixels if p[3] not in (0, 255))
    if bad_alpha:
        rep.err(path, f"{bad_alpha} pixel(s) semitransparente(s): alpha só pode ser 0 ou 255")
    dirty = sum(1 for p in pixels if p[3] == 0 and p[:3] != (0, 0, 0))
    if dirty:
        rep.warn(path, f"{dirty} pixel(s) transparente(s) com RGB diferente de 0,0,0")
    if palette is not None:
        allowed = palette | (KEY_COLORS if category in ("char", "npc") else set())
        outside = {p[:3] for p in pixels if p[3] == 255} - allowed
        if outside:
            sample = ", ".join("#%02X%02X%02X" % c for c in sorted(outside)[:4])
            rep.err(path, f"{len(outside)} cor(es) fora da paleta mestra (ex.: {sample})")
    return img.size


def check_sidecar(png: Path, category: str, size: tuple[int, int] | None, rep: Report) -> None:
    sidecar = png.with_suffix(".json")
    if not sidecar.exists():
        if category == "bld":
            rep.err(png, "falta o arquivo .json ao lado (obrigatório para construções)")
        elif category in ("prop", "veg", "tileset"):
            rep.warn(png, "sem .json ao lado (necessário se tiver colisão, interação ou índice de tiles)")
        return
    try:
        data = json.loads(sidecar.read_text(encoding="utf-8"))
    except json.JSONDecodeError as exc:
        rep.err(sidecar, f"JSON inválido: {exc}")
        return
    if category == "tileset":
        if "tiles" not in data:
            rep.err(sidecar, "índice do tileset precisa da chave 'tiles'")
        return
    canvas = data.get("canvas")
    if size and canvas != list(size):
        rep.err(sidecar, f"'canvas' {canvas} difere do tamanho da imagem {list(size)}")
    if "origin" not in data:
        rep.err(sidecar, "falta a chave 'origin'")
    w, h = size or (0, 0)

    def inside(rect: dict, label: str) -> None:
        try:
            x, y, rw, rh = rect["x"], rect["y"], rect["w"], rect["h"]
        except KeyError:
            rep.err(sidecar, f"'{label}' precisa de x, y, w, h")
            return
        if x < 0 or y < 0 or x + rw > w or y + rh > h:
            rep.err(sidecar, f"'{label}' sai do canvas {w}×{h}")

    def interaction_ok(rect: dict, label: str) -> None:
        try:
            x, y, rw, rh = rect["x"], rect["y"], rect["w"], rect["h"]
        except KeyError:
            rep.err(sidecar, f"'{label}' precisa de x, y, w, h")
            return
        if rw <= 0 or rh <= 0:
            rep.err(sidecar, f"'{label}' precisa de largura e altura positivas")
        elif y < 0 or y > h:
            rep.err(sidecar, f"'{label}' começa em y={y}: tem de ficar entre o topo (0) e a base ({h}) do canvas")
        elif y + rh > h + INTERACTION_MARGIN_BELOW:
            rep.err(sidecar, f"'{label}' passa {y + rh - h} px da base: o máximo é {INTERACTION_MARGIN_BELOW}")
        elif x < -INTERACTION_MARGIN_SIDES or x + rw > w + INTERACTION_MARGIN_SIDES:
            rep.err(sidecar, f"'{label}' passa mais de {INTERACTION_MARGIN_SIDES} px dos lados do canvas {w}×{h}")

    if "footprint" in data:
        inside(data["footprint"], "footprint")
    for i, item in enumerate(data.get("interaction", [])):
        interaction_ok(item, f"interaction[{i}]")
    overhead = data.get("overhead")
    if overhead:
        over = png.parent / overhead
        if not over.exists():
            rep.err(sidecar, f"'overhead' aponta para arquivo inexistente: {overhead}")
        else:
            try:
                if Image.open(over).size != size:
                    rep.err(over, "overhead deve ter o MESMO canvas da imagem principal")
            except Exception as exc:  # noqa: BLE001
                rep.err(over, f"PNG ilegível: {exc}")


def validate(paths: list[Path]) -> Report:
    rep = Report()
    palette = load_palette()
    files: list[Path] = []
    for base in paths:
        if base.is_file():
            files.append(base)
        else:
            files.extend(sorted(p for p in base.rglob("*") if p.is_file()))
    for path in files:
        try:
            parts = set(path.resolve().relative_to(ASSETS.resolve()).parts)
        except ValueError:
            parts = set()
        if parts & SKIP_DIRS or path.name.startswith(".") or path.suffix == ".import":
            continue
        if path.suffix not in (".png", ".json"):
            continue
        category = check_name(path, rep)
        if category is None or path.suffix == ".json":
            continue
        size = check_image(path, category, palette, rep)
        if size:
            expected_size(path.stem, size, category, rep, path)
            if not path.stem.endswith("_overhead"):
                check_sidecar(path, category, size, rep)
    if palette is None:
        rep.warnings.append("AVISO  paleta mestra não encontrada (art_source/palette/entardecer.png|.gpl): cores não verificadas")
    return rep


def main(argv: list[str]) -> int:
    strict = "--strict" in argv
    args = [a for a in argv if not a.startswith("--")]
    paths = [Path(a).resolve() for a in args] or [ASSETS]
    rep = validate(paths)
    for line in rep.errors + rep.warnings:
        print(line)
    print(f"\n{len(rep.errors)} erro(s), {len(rep.warnings)} aviso(s)")
    return 1 if rep.errors or (strict and rep.warnings) else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
