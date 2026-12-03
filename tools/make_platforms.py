#!/usr/bin/env python3
"""Genera losas texturizadas por mundo para System.Crash().

Cada textura es un tile horizontal de 256x96 con canto superior, junta
vertical y remaches. Se repite en X sobre la plataforma; la colisión no cambia.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "worlds"
W, H = 256, 96

STYLES = {
    "office": {
        "base": (52, 62, 63),
        "trim": (96, 112, 108),
        "face": (44, 53, 54),
        "accent": (74, 214, 138),
        "paint": False,
    },
    "city": {
        "base": (58, 60, 68),
        "trim": (120, 124, 132),
        "face": (46, 48, 56),
        "accent": (255, 145, 64),
        "paint": True,
    },
    "datacenter": {
        "base": (44, 58, 66),
        "trim": (110, 138, 148),
        "face": (36, 48, 56),
        "accent": (86, 214, 220),
        "paint": False,
    },
    "kernel": {
        "base": (38, 31, 56),
        "trim": (136, 92, 176),
        "face": (30, 24, 46),
        "accent": (214, 126, 255),
        "paint": False,
    },
}


def shade(color: tuple[int, int, int], amount: float) -> tuple[int, int, int]:
    return tuple(max(0, min(255, int(c + amount))) for c in color)


def noise_layer(seed: int, strength: int = 10) -> Image.Image:
    rng = random.Random(seed)
    img = Image.new("L", (W, H))
    img.putdata([128 + rng.randint(-strength, strength) for _ in range(W * H)])
    return img


def make(name: str, cfg: dict) -> None:
    base = cfg["base"]
    trim = cfg["trim"]
    face = cfg["face"]
    accent = cfg["accent"]

    img = Image.new("RGB", (W, H), base)
    # Ruido de material.
    grain = noise_layer(hash(name) & 0xFFFF, 9)
    img = Image.blend(img, Image.merge("RGB", (grain, grain, grain)), 0.16)
    draw = ImageDraw.Draw(img)

    # Canto superior: banda clara + línea de acento.
    draw.rectangle([0, 0, W, 7], fill=trim)
    draw.line([(0, 7), (W, 7)], fill=accent, width=1)
    draw.line([(0, 8), (W, 8)], fill=shade(face, -8), width=2)

    # Cuerpo con paneles y junta vertical.
    draw.rectangle([0, 12, W, H], fill=face)
    for x in range(0, W, 64):
        draw.line([(x, 12), (x, H)], fill=shade(face, 12), width=2)
        draw.line([(x + 2, 12), (x + 2, H)], fill=shade(face, -10), width=1)
        # Remaches por panel.
        for y in (22, 52, 80):
            draw.ellipse([x + 6, y, x + 10, y + 4], fill=shade(trim, -20))
            draw.ellipse([x + 6, y, x + 9, y + 3], fill=shade(trim, 30))

    # Banda de canto inferior del cuerpo.
    draw.rectangle([0, H - 10, W, H], fill=shade(face, -14))
    draw.line([(0, H - 11), (W, H - 11)], fill=shade(trim, -30), width=1)
    draw.line([(0, H - 2), (W, H - 2)], fill=accent, width=1)

    if cfg["paint"]:
        # Marcas viales desgastadas sobre la losa.
        for i in range(2):
            x0 = 30 + i * 128
            draw.rectangle([x0, 16, x0 + 58, 22], fill=(216, 218, 222))
            for _ in range(14):
                px = random.randint(x0, x0 + 56)
                draw.point((px, 19), fill=face)

    if name == "datacenter":
        # Rejillas de ventilación.
        for y in range(20, H - 14, 12):
            draw.line([(10, y), (W - 10, y)], fill=shade(face, 16), width=2)
            draw.line([(10, y + 2), (W - 10, y + 2)], fill=shade(face, -16), width=1)

    if name == "kernel":
        # Trazas de circuito.
        rng = random.Random(77)
        for _ in range(16):
            x = rng.randrange(8, W - 40)
            y = rng.randrange(18, H - 20)
            draw.line([(x, y), (x + 24, y)], fill=shade(face, 40), width=1)
            draw.line([(x + 24, y), (x + 24, y + 8)], fill=shade(face, 40), width=1)
            draw.ellipse([x + 22, y + 6, x + 26, y + 10], fill=accent)

    # Viñeta lateral para que el tile no se note al repetir.
    edge = Image.new("L", (W, H), 0)
    ed = ImageDraw.Draw(edge)
    ed.rectangle([W - 3, 0, W, H], fill=60)
    ed.rectangle([0, 0, 2, H], fill=40)
    img = Image.composite(
        Image.new("RGB", (W, H), shade(face, -20)), img, edge.point(lambda v: v // 4)
    )

    img = img.filter(ImageFilter.SMOOTH)
    img.save(OUT / f"slab_{name}.png")
    print("slab", name, img.size)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, cfg in STYLES.items():
        make(name, cfg)


if __name__ == "__main__":
    main()
