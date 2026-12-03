#!/usr/bin/env python3
"""Genera el arte de System.Crash() con Pillow.

El personaje principal viene del arte original (hecho con Gemini) y se conserva
sin retocar. Los fondos, iconos y variaciones de color se construyen por código
para que el estilo sea coherente y reproducible.
"""

from __future__ import annotations

import math
import random
import shutil
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"
BG = ART / "bg"
PORTRAITS = ART / "portraits"
ICONS = ART / "icons"
PLAYER = ART / "player_clean"
W, H = 960, 540
SCALE = 2

random.seed(7)


def canvas(top: tuple[int, int, int], bottom: tuple[int, int, int]) -> Image.Image:
    img = Image.new("RGB", (1, H))
    px = img.load()
    for y in range(H):
        k = y / (H - 1)
        px[0, y] = tuple(int(top[i] + (bottom[i] - top[i]) * k) for i in range(3))
    return img.resize((W, H)).convert("RGBA")


def glow_layer() -> Image.Image:
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def add_glow(
    base: Image.Image, layer: Image.Image, radius: float = 10.0
) -> Image.Image:
    blurred = layer.filter(ImageFilter.GaussianBlur(radius))
    return Image.alpha_composite(base, blurred)


def scanlines(img: Image.Image, alpha: int = 22, gap: int = 4) -> Image.Image:
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(overlay)
    for y in range(0, H, gap):
        d.line((0, y, W, y), fill=(0, 0, 0, alpha))
    return Image.alpha_composite(img, overlay)


def vignette(img: Image.Image, strength: int = 150) -> Image.Image:
    mask = Image.new("L", (W, H), 0)
    d = ImageDraw.Draw(mask)
    d.ellipse((-W * 0.18, -H * 0.22, W * 1.18, H * 1.22), fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(90))
    dark = Image.new("RGBA", (W, H), (0, 0, 0, strength))
    dark.putalpha(ImageChops.invert(mask).point(lambda v: int(v * strength / 255)))
    return Image.alpha_composite(img, dark)


def noise(img: Image.Image, amount: float = 10.0) -> Image.Image:
    n = Image.effect_noise((W, H), amount).convert("L").convert("RGBA")
    n.putalpha(22)
    return Image.alpha_composite(img, n)


def finish(img: Image.Image, glow: Image.Image | None = None) -> Image.Image:
    if glow is not None:
        img = add_glow(img, glow, 12)
    img = noise(img, 14)
    img = scanlines(img, 18, 4)
    img = vignette(img, 170)
    return img.resize((W * SCALE, H * SCALE), Image.Resampling.NEAREST).convert("RGB")


def perspective_grid(
    d: ImageDraw.ImageDraw,
    cx: float,
    cy: float,
    color: tuple[int, int, int, int],
    step: int = 44,
) -> None:
    for i in range(-14, 15):
        x = cx + i * step
        d.line((cx, cy, x * 3.5 - cx, H * 1.6), fill=color, width=1)
    y = cy
    k = 0
    while y < H:
        d.line((0, y, W, y), fill=color, width=1)
        k += 1
        y += 10 + k * 7


def office() -> Image.Image:
    img = canvas((5, 15, 17), (1, 4, 6))
    d = ImageDraw.Draw(img)
    # Ventanas de fondo con luz verde enfermiza.
    for i in range(9):
        x = -40 + i * 118
        y = 60 + (i % 3) * 22
        d.rectangle((x, y, x + 88, y + 190), fill=(3, 9, 11, 255))
        d.rectangle((x, y, x + 88, y + 190), outline=(24, 58, 54, 255), width=2)
        for row in range(4):
            d.line(
                (x + 6, y + 22 + row * 44, x + 82, y + 22 + row * 44),
                fill=(18, 72, 58, 255),
                width=1,
            )
        d.rectangle((x + 8, y + 8, x + 30, y + 10), fill=(52, 160, 110, 255))
    # Suelo en perspectiva.
    perspective_grid(d, W * 0.5, H * 0.52, (12, 34, 34, 90), 56)
    # Escritorios y monitores.
    for i in range(8):
        x = 10 + i * 122
        y = 392 + (i % 2) * 18
        d.rectangle((x, y, x + 102, y + 70), fill=(3, 6, 8, 255))
        d.rectangle((x + 10, y - 44, x + 68, y + 6), fill=(4, 10, 12, 255))
        d.rectangle((x + 14, y - 39, x + 64, y + 1), fill=(8, 42, 30, 255))
        for row in range(4):
            d.line(
                (x + 17, y - 32 + row * 8, x + 48 + (row * 7) % 14, y - 32 + row * 8),
                fill=(40, 150, 96, 255),
                width=1,
            )
        d.rectangle((x + 74, y + 6, x + 96, y + 9), fill=(70, 170, 90, 255))
    # Cables colgantes.
    for i in range(9):
        x = random.randint(0, W)
        pts = [(x, -20)]
        for k in range(5):
            pts.append((x + math.sin(k * 1.7 + i) * 60, k * 120))
        d.line(pts, fill=(10, 30, 27, 255), width=2)
    # Luces de emergencia.
    g = glow_layer()
    gd = ImageDraw.Draw(g)
    gd.ellipse((W * 0.74, 20, W * 0.86, 90), fill=(255, 30, 40, 90))
    gd.ellipse((20, 420, 180, 540), fill=(40, 180, 100, 36))
    # Polvo.
    for _ in range(160):
        x, y = random.randrange(W), random.randrange(H)
        d.point((x, y), fill=(120, 190, 150, random.randint(20, 80)))
    return finish(img, g)


def datacenter() -> Image.Image:
    img = canvas((2, 10, 20), (0, 2, 5))
    d = ImageDraw.Draw(img)
    g = glow_layer()
    gd = ImageDraw.Draw(g)
    # Racks de servidores en perspectiva lateral.
    for i in range(11):
        x = -60 + i * 96
        top = 60 + (i % 4) * 16
        d.rectangle((x, top, x + 72, H), fill=(1, 5, 9, 255))
        d.rectangle((x, top, x + 72, H), outline=(10, 44, 64, 255), width=2)
        for row in range(16):
            y = top + 16 + row * 27
            d.rectangle((x + 8, y, x + 64, y + 13), fill=(2, 9, 14, 255))
            led = (20, 210, 255, 255) if (row + i) % 3 else (30, 255, 160, 255)
            d.rectangle((x + 14, y + 5, x + 20, y + 7), fill=led)
            d.rectangle((x + 28, y + 5, x + 34, y + 7), fill=(20, 80, 110, 255))
            if (row * 7 + i) % 11 == 0:
                gd.rectangle((x + 14, y + 4, x + 22, y + 9), fill=(20, 200, 255, 80))
    # Cables gruesos.
    for i in range(16):
        x = random.randint(-80, W + 80)
        pts = [(x, -30)]
        for k in range(1, 6):
            pts.append((x + math.sin(i + k) * 90, k * 112))
        d.line(pts, fill=(4, 22, 34, 255), width=random.choice([2, 3, 5]))
        gd.line(pts, fill=(10, 120, 180, 22), width=1)
    # Neones verticales.
    for i in range(7):
        x = 70 + i * 138
        gd.rectangle((x, 0, x + 3, H), fill=(20, 190, 255, 55))
    # Niebla de refrigerante.
    mist = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    md = ImageDraw.Draw(mist)
    for i in range(12):
        x = random.randint(0, W)
        y = random.randint(260, H)
        md.ellipse((x - 130, y - 30, x + 130, y + 30), fill=(30, 120, 180, 18))
    mist = mist.filter(ImageFilter.GaussianBlur(28))
    img = Image.alpha_composite(img, mist)
    return finish(img, g)


def kernel() -> Image.Image:
    img = canvas((10, 2, 14), (1, 0, 2))
    d = ImageDraw.Draw(img)
    g = glow_layer()
    gd = ImageDraw.Draw(g)
    cx, cy = W * 0.5, H * 0.44
    perspective_grid(d, cx, cy, (110, 20, 90, 45), 38)
    # Grieta central.
    for i in range(9):
        angle = i * math.tau / 9
        pts = []
        for k in range(1, 8):
            r = k * 52 + math.sin(i * 3 + k) * 16
            pts.append((cx + math.cos(angle) * r, cy + math.sin(angle) * r))
        d.line(pts, fill=(170, 25, 100, 70), width=2)
    # Escombros flotantes.
    for i in range(18):
        x = random.randint(20, W - 120)
        y = random.randint(30, H - 100)
        w = random.randint(30, 140)
        h = random.randint(8, 60)
        skew = random.randint(-30, 30)
        poly = [
            (x, y),
            (x + w, y + skew),
            (x + w - 18, y + h),
            (x - 10, y + h - skew // 3),
        ]
        d.polygon(poly, fill=(10, 3, 14, 255), outline=(150, 30, 110, 140))
        gd.line(poly + [poly[0]], fill=(255, 40, 150, 60), width=2)
    # Glitches horizontales.
    for _ in range(26):
        y = random.randrange(H)
        w = random.randint(30, 260)
        x = random.randrange(W)
        color = random.choice(
            [(255, 30, 100, 70), (40, 220, 255, 50), (255, 255, 255, 30)]
        )
        d.rectangle((x, y, min(x + w, W), y + random.randint(1, 3)), fill=color)
    # Aberración cromática.
    r, gr, b = img.split()[:3]
    shifted = Image.merge(
        "RGB", (ImageChops.offset(r, 3, 0), gr, ImageChops.offset(b, -3, 0))
    )
    img = shifted.convert("RGBA")
    for _ in range(120):
        x, y = random.randrange(W), random.randrange(H)
        d.point((x, y), fill=(255, 80, 180, random.randint(20, 70)))
    return finish(img, g)


def menu_art() -> Image.Image:
    img = office().resize((W, H), Image.Resampling.NEAREST).convert("RGBA")
    # Oscurece para que la UI respire.
    img = Image.alpha_composite(img, Image.new("RGBA", (W, H), (1, 3, 5, 120)))
    d = ImageDraw.Draw(img)
    g = glow_layer()
    gd = ImageDraw.Draw(g)
    # Ojo de la IA.
    cx, cy = 690, 250
    for i in range(10):
        r = 190 - i * 16
        color = (60 - i * 4, 4, 8, 255)
        d.ellipse((cx - r, cy - r * 0.72, cx + r, cy + r * 0.72), fill=color)
    for i in range(5):
        r = 150 - i * 22
        gd.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(255, 20, 40, 35 + i * 8))
    d.ellipse(
        (cx - 128, cy - 74, cx + 128, cy + 74),
        fill=(26, 3, 6, 255),
        outline=(180, 20, 40, 255),
        width=4,
    )
    d.ellipse((cx - 42, cy - 62, cx + 42, cy + 62), fill=(255, 20, 30, 255))
    d.ellipse((cx - 12, cy - 54, cx + 12, cy + 54), fill=(10, 0, 2, 255))
    d.ellipse((cx - 5, cy - 44, cx + 5, cy + 44), fill=(255, 80, 70, 255))
    # Cables que salen del ojo.
    for i in range(18):
        angle = math.tau * i / 18
        pts = []
        for k in range(1, 6):
            r = 150 + k * 32
            pts.append((cx + math.cos(angle) * r, cy + math.sin(angle) * r * 0.72))
        d.line(pts, fill=(8, 12, 14, 255), width=3)
        gd.line(pts, fill=(180, 20, 40, 26), width=2)
    # Silueta del programador frente al ojo.
    frame = Image.open(PLAYER / "idle" / "frame_01.png").convert("RGBA")
    bbox = frame.getchannel("A").getbbox()
    frame = frame.crop(bbox)
    frame = frame.resize(
        (int(frame.width * 1.65), int(frame.height * 1.65)), Image.Resampling.NEAREST
    )
    px = int(cx - frame.width * 0.5)
    py = int(H - frame.height * 0.86)
    d.rectangle(
        (px + 22, py + frame.height - 34, px + frame.width - 10, py + frame.height),
        fill=(0, 0, 0, 130),
    )
    img.alpha_composite(frame, (px, py))
    # Lluvia de código.
    for i in range(240):
        x = random.randrange(W)
        y = random.randrange(H)
        d.line(
            (x, y, x, y + random.randint(2, 12)),
            fill=(40, 160, 110, random.randint(25, 80)),
        )
    return finish(img, g)


def weapon_icon(name: str, color: tuple[int, int, int]) -> Image.Image:
    size = 512
    img = Image.new("RGBA", (size, size), (5, 8, 12, 255))
    d = ImageDraw.Draw(img)
    g = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    # Marco.
    d.rectangle((14, 14, size - 14, size - 14), outline=(*color, 160), width=3)
    for i in range(5):
        d.line((24, 24 + i * 8, 80, 24 + i * 8), fill=(*color, 90))
    if name == "teclado":
        d.rounded_rectangle(
            (96, 190, 416, 350),
            radius=18,
            fill=(10, 24, 30, 255),
            outline=(*color, 255),
            width=4,
        )
        for row in range(4):
            for col in range(9):
                x = 116 + col * 32
                y = 210 + row * 30
                d.rounded_rectangle(
                    (x, y, x + 24, y + 20),
                    radius=4,
                    fill=(*color, 40),
                    outline=(*color, 180),
                    width=1,
                )
        gd.rounded_rectangle(
            (96, 190, 416, 350), radius=18, outline=(*color, 110), width=10
        )
    elif name == "escopeta":
        d.polygon(
            [(80, 280), (360, 230), (430, 260), (430, 300), (120, 330)],
            fill=(14, 22, 26, 255),
            outline=(*color, 255),
        )
        d.rectangle(
            (96, 268, 300, 296), fill=(*color, 80), outline=(*color, 220), width=2
        )
        for i in range(5):
            gd.ellipse(
                (400 + i * 12, 200 + i * 18, 424 + i * 12, 224 + i * 18),
                fill=(*color, 90),
            )
    elif name == "smg":
        d.rounded_rectangle(
            (90, 240, 410, 320),
            radius=10,
            fill=(12, 20, 24, 255),
            outline=(*color, 255),
            width=3,
        )
        d.rectangle(
            (150, 310, 210, 390), fill=(8, 14, 18, 255), outline=(*color, 180), width=2
        )
        d.rectangle(
            (320, 286, 420, 304), fill=(*color, 120), outline=(*color, 220), width=2
        )
        for i in range(4):
            gd.line((420, 294, 500, 260 + i * 22), fill=(*color, 90), width=3)
    else:
        d.rounded_rectangle(
            (60, 250, 430, 290),
            radius=8,
            fill=(12, 18, 24, 255),
            outline=(*color, 255),
            width=3,
        )
        d.rectangle(
            (110, 190, 190, 350), fill=(10, 16, 20, 255), outline=(*color, 200), width=3
        )
        for i in range(4):
            gd.ellipse(
                (190 + i * 52, 218, 238 + i * 52, 322), outline=(*color, 70), width=6
            )
        gd.line((430, 270, 512, 270), fill=(*color, 120), width=8)
    img = Image.alpha_composite(img, g.filter(ImageFilter.GaussianBlur(10)))
    img = scanlines(img, 26, 5)
    return img.convert("RGB")


def player_variant(char_id: str, tint: tuple[int, int, int], mode: str) -> None:
    src = PLAYER
    dst = PLAYER / "variants" / char_id
    if dst.exists():
        shutil.rmtree(dst)
    for path in src.rglob("*.png"):
        rel = path.relative_to(src)
        if rel.parts and rel.parts[0] == "variants":
            continue
        out = dst / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        img = Image.open(path).convert("RGBA")
        if mode == "gray":
            alpha = img.getchannel("A")
            gray = ImageOps.grayscale(img).convert("RGBA")
            base = Image.new("RGBA", img.size, (*tint, 255))
            img = Image.blend(gray, base, 0.55)
            img.putalpha(alpha)
        else:
            base = Image.new("RGBA", img.size, (*tint, 255))
            img = Image.blend(img, base, 0.38)
        # Borde de acento para leer la silueta.
        alpha = img.getchannel("A")
        edge = alpha.filter(ImageFilter.MaxFilter(3))
        edge = ImageChops.subtract(edge, alpha)
        border = Image.new("RGBA", img.size, (*tint, 210))
        border.putalpha(edge)
        img = Image.alpha_composite(img, border)
        img.save(out)
    # Reutiliza el .tres original cambiando las rutas.
    original = (PLAYER / "player_frames.tres").read_text()
    variant = original.replace(
        "res://art/player_clean/", f"res://art/player_clean/variants/{char_id}/"
    )
    (PLAYER / f"{char_id}_frames.tres").write_text(variant)


def portrait(char_id: str, tint: tuple[int, int, int]) -> None:
    img = Image.new("RGBA", (512, 512), (5, 8, 11, 255))
    d = ImageDraw.Draw(img)
    g = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    gd.ellipse((40, 40, 472, 472), fill=(*tint, 50))
    d.rectangle((28, 28, 484, 484), outline=(*tint, 180), width=3)
    for i in range(10):
        d.line((40, 60 + i * 44, 472, 60 + i * 44), fill=(*tint, 18))
    frame = Image.open(PLAYER / "idle" / "frame_01.png").convert("RGBA")
    bbox = frame.getchannel("A").getbbox()
    frame = frame.crop(bbox)
    frame.thumbnail((360, 440), Image.Resampling.NEAREST)
    fx = (512 - frame.width) // 2
    fy = 500 - frame.height
    img.alpha_composite(frame, (fx, fy))
    gd.ellipse((100, 360, 412, 500), fill=(*tint, 40))
    img = Image.alpha_composite(img, g.filter(ImageFilter.GaussianBlur(18)))
    img = scanlines(img, 22, 4)
    img.save(PORTRAITS / f"{char_id}.png")


def main() -> None:
    for folder in (BG, PORTRAITS, ICONS, PLAYER / "variants"):
        folder.mkdir(parents=True, exist_ok=True)
    office().save(BG / "office.png")
    datacenter().save(BG / "datacenter.png")
    kernel().save(BG / "kernel.png")
    menu_art().save(BG / "menu.png")
    weapon_icon("teclado", (40, 220, 240)).save(ICONS / "weapon_teclado.png")
    weapon_icon("escopeta", (255, 150, 50)).save(ICONS / "weapon_escopeta.png")
    weapon_icon("smg", (170, 255, 80)).save(ICONS / "weapon_smg.png")
    weapon_icon("railgun", (255, 70, 140)).save(ICONS / "weapon_railgun.png")
    player_variant("sysadmin", (70, 165, 220), "tint")
    player_variant("daemon", (220, 55, 80), "tint")
    player_variant("null", (225, 235, 255), "gray")
    for char_id, tint in [
        ("programador", (60, 220, 140)),
        ("sysadmin", (70, 180, 230)),
        ("daemon", (235, 60, 90)),
        ("null", (225, 235, 255)),
    ]:
        portrait(char_id, tint)
    print("Arte generado en", ART)


if __name__ == "__main__":
    main()
