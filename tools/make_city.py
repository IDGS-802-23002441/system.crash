#!/usr/bin/env python3
"""Genera el fondo de la ciudad en cortocircuito."""

from __future__ import annotations

import math
import random
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "bg" / "city.png"
W, H = 960, 540
random.seed(19)


def canvas(top, bottom):
    img = Image.new("RGB", (1, H))
    px = img.load()
    for y in range(H):
        k = y / (H - 1)
        px[0, y] = tuple(int(top[i] + (bottom[i] - top[i]) * k) for i in range(3))
    return img.resize((W, H)).convert("RGBA")


def main():
    img = canvas((6, 10, 26), (1, 2, 8))
    d = ImageDraw.Draw(img)
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    # Luna / ojo de la IA en el cielo.
    cx, cy = 700, 120
    for i in range(8):
        gd.ellipse(
            (cx - 90 - i * 18, cy - 64 - i * 12, cx + 90 + i * 18, cy + 64 + i * 12),
            fill=(170, 20, 60, 9),
        )
    d.ellipse(
        (cx - 88, cy - 60, cx + 88, cy + 60),
        fill=(32, 3, 12, 255),
        outline=(220, 40, 80, 255),
        width=3,
    )
    d.ellipse((cx - 34, cy - 50, cx + 34, cy + 50), fill=(255, 30, 60, 255))
    d.ellipse((cx - 8, cy - 42, cx + 8, cy + 42), fill=(8, 0, 4, 255))
    # Skyline.
    for i in range(18):
        x = i * 58 - 20
        bw = random.randint(38, 92)
        bh = random.randint(80, 300)
        top = H - 160 - bh
        d.rectangle((x, top, x + bw, H - 120), fill=(3, 7, 16, 255))
        d.rectangle((x, top, x + bw, H - 120), outline=(18, 40, 58, 255), width=1)
        for row in range(6):
            for col in range(3):
                if random.random() < 0.25:
                    lx = x + 8 + col * (bw // 3)
                    ly = top + 14 + row * 22
                    d.rectangle((lx, ly, lx + 5, ly + 5), fill=(70, 190, 220, 170))
        if i % 5 == 0:
            gd.rectangle(
                (x + 4, top + 20, x + bw - 4, top + 34), fill=(255, 40, 90, 30)
            )
    # Vallas y neones.
    for i in range(9):
        x = 20 + i * 115
        y = 300 + (i % 3) * 34
        d.rectangle((x, y, x + 76, y + 24), fill=(10, 6, 18, 255))
        d.rectangle((x, y, x + 76, y + 24), outline=(255, 60, 120, 150), width=1)
        gd.rectangle((x + 4, y + 5, x + 72, y + 19), fill=(255, 30, 100, 26))
    # Calle mojada.
    d.rectangle((0, H - 150, W, H), fill=(2, 4, 10, 255))
    for i in range(40):
        x = random.randint(0, W)
        y = random.randint(H - 140, H)
        d.line(
            (x, y, x + random.randint(-18, 18), y + random.randint(4, 18)),
            fill=(20, 60, 90, random.randint(20, 70)),
            width=1,
        )
    for i in range(12):
        x = 40 + i * 78
        d.line((x, H - 140, x + 20, H - 18), fill=(8, 18, 28, 200), width=2)
        gd.line((x, H - 140, x + 20, H - 18), fill=(40, 190, 230, 16), width=2)
    # Lluvia y cables.
    for i in range(260):
        x = random.randint(0, W)
        y = random.randint(0, H)
        d.line(
            (x, y, x - 2, y + random.randint(3, 12)),
            fill=(80, 170, 210, random.randint(18, 60)),
            width=1,
        )
    for i in range(7):
        x = random.randint(0, W)
        pts = [(x, -20)]
        for k in range(1, 6):
            pts.append((x + math.sin(i + k) * 70, k * 105))
        d.line(pts, fill=(2, 4, 8, 255), width=2)
    # Niebla de neón.
    mist = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(mist)
    for i in range(10):
        x = random.randint(0, W)
        y = random.randint(H - 200, H)
        md.ellipse((x - 120, y - 20, x + 120, y + 20), fill=(180, 40, 120, 16))
    mist = mist.filter(ImageFilter.GaussianBlur(24))
    img = Image.alpha_composite(img, mist)
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(9)))
    # Scanlines, ruido y viñeta.
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    for y in range(0, H, 4):
        od.line((0, y, W, y), fill=(0, 0, 0, 20))
    img = Image.alpha_composite(img, overlay)
    noise = Image.effect_noise((W, H), 12).convert("L").convert("RGBA")
    noise.putalpha(18)
    img = Image.alpha_composite(img, noise)
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((-W * 0.2, -H * 0.2, W * 1.2, H * 1.2), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(80))
    dark = Image.new("RGBA", (W, H), (0, 0, 0, 140))
    dark.putalpha(mask.point(lambda v: int((255 - v) * 0.55)))
    img = Image.alpha_composite(img, dark)
    img.resize((W * 2, H * 2), Image.Resampling.NEAREST).convert("RGB").save(OUT)
    print("ciudad ->", OUT)


if __name__ == "__main__":
    main()
