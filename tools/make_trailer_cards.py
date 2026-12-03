"""Genera las tarjetas del tráiler de SYSTEM.CRASH() con Pillow."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import math
import random

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "trailer"
W, H = 1280, 720
BG = (5, 9, 12)
GREEN = (122, 255, 186)
CYAN = (94, 226, 255)
MAGENTA = (255, 74, 118)
GOLD = (232, 197, 108)
WHITE = (236, 250, 244)
DIM = (120, 152, 146)

F_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
F_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
F_MONO_B = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"


def font(path: str, size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(path, size)


def tracked(draw, xy, text, f, fill, tracking=0):
    x, y = xy
    for ch in text:
        draw.text((x, y), ch, font=f, fill=fill)
        x += draw.textlength(ch, font=f) + tracking


def tracked_width(draw, text, f, tracking=0) -> float:
    return sum(draw.textlength(ch, font=f) for ch in text) + tracking * max(
        len(text) - 1, 0
    )


def glow_text(layer, xy, text, f, color, tracking=0, blur=14, glow_alpha=150):
    glow = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    tracked(gd, xy, text, f, (*color[:3], glow_alpha), tracking)
    glow = glow.filter(ImageFilter.GaussianBlur(blur))
    layer.alpha_composite(glow)
    d = ImageDraw.Draw(layer)
    tracked(d, xy, text, f, (*color[:3], 255), tracking)


def background() -> Image.Image:
    img = Image.new("RGBA", (W, H), (*BG, 255))
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(H):
        t = 1.0 - abs(y - H * 0.48) / (H * 0.62)
        t = max(0.0, t) ** 2
        d.line([(0, y), (W, y)], fill=(10, 30 + int(22 * t), 25 + int(26 * t), 255))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer, "RGBA")
    for x in range(0, W, 80):
        ld.line([(x, 0), (x, H)], fill=(60, 200, 160, 7))
    for y in range(0, H, 80):
        ld.line([(0, y), (W, y)], fill=(60, 200, 160, 7))
    for y in range(0, H, 3):
        ld.line([(0, y), (W, y)], fill=(0, 0, 0, 34))
    ld.rectangle([18, 18, W - 19, H - 19], outline=(70, 200, 170, 40), width=1)
    for cx, cy, sx, sy in (
        (18, 18, 1, 1),
        (W - 19, 18, -1, 1),
        (18, H - 19, 1, -1),
        (W - 19, H - 19, -1, -1),
    ):
        ld.line([(cx, cy), (cx + sx * 26, cy)], fill=(*CYAN[:3], 90), width=2)
        ld.line([(cx, cy), (cx, cy + sy * 26)], fill=(*CYAN[:3], 90), width=2)
    img.alpha_composite(layer)
    return img


def add_glitch(img: Image.Image, shift=5) -> Image.Image:
    r, g, b, a = img.split()
    r = r.transform(r.size, Image.AFFINE, (1, 0, shift, 0, 1, 0))
    b = b.transform(b.size, Image.AFFINE, (1, 0, -shift, 0, 1, 0))
    return Image.merge("RGBA", (r, g, b, a))


def status_line(d: ImageDraw.ImageDraw, y: int, text: str, color=DIM, size=15):
    f = font(F_MONO, size)
    tw = tracked_width(d, text, f, 2)
    tracked(d, ((W - tw) / 2, y), text, f, (*color, 200), 2)


def intro() -> Image.Image:
    img = background()
    d = ImageDraw.Draw(img, "RGBA")
    f_label = font(F_MONO_B, 16)
    d.text((46, 44), "// ACCESO AL NÚCLEO · BUILD 1.0", font=f_label, fill=(*CYAN, 210))
    right = "SINGULARITY v1.0"
    d.text(
        (W - 46 - d.textlength(right, font=f_label), 44),
        right,
        font=f_label,
        fill=(*DIM, 200),
    )

    logo_f = font(F_BOLD, 104)
    left = "SYSTEM"
    right_text = ".CRASH()"
    wl = d.textlength(left, font=logo_f)
    wr = d.textlength(right_text, font=logo_f)
    x0 = (W - (wl + wr)) / 2
    y0 = 226
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.text((x0, y0), left, font=logo_f, fill=(*WHITE[:3], 80))
    gd.text((x0 + wl, y0), right_text, font=logo_f, fill=(*GREEN[:3], 120))
    glow = glow.filter(ImageFilter.GaussianBlur(22))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img, "RGBA")
    d.text((x0, y0), left, font=logo_f, fill=(*WHITE, 255))
    d.text((x0 + wl, y0), right_text, font=logo_f, fill=(*GREEN, 255))

    line_y = 372
    d.line(
        [(W / 2 - 250, line_y), (W / 2 + 250, line_y)], fill=(*GREEN[:3], 90), width=1
    )
    status_line(d, 398, "ROGUELITE DE PLATAFORMAS Y DISPAROS", WHITE, 19)
    status_line(d, 430, "CUATRO SECTORES · UNA IA · CERO SALIDAS", DIM, 15)

    bar_y = 556
    d.text(
        (W / 2 - 210, bar_y - 30),
        "INICIANDO SANDBOX",
        font=font(F_MONO, 13),
        fill=(*DIM, 200),
    )
    d.rectangle([W / 2 - 210, bar_y, W / 2 + 210, bar_y + 5], fill=(20, 60, 50, 255))
    d.rectangle([W / 2 - 210, bar_y, W / 2 - 30, bar_y + 5], fill=(*CYAN, 230))
    d.text((W / 2 - 210, bar_y + 16), "34%", font=font(F_MONO_B, 13), fill=(*CYAN, 220))
    d.text((W / 2 + 170, bar_y + 16), "ESC", font=font(F_MONO, 13), fill=(*DIM, 160))

    status_line(d, 640, "LA REALIDAD ESTÁ EN MANTENIMIENTO", DIM, 15)
    return img


def story(index: int) -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(300, 556):
        fade = min(1.0, (y - 300) / 60.0, (556 - y) / 60.0)
        d.line([(0, y), (W, y)], fill=(0, 4, 6, int(150 * max(0.0, fade))))
    d.rectangle([100, 356, 104, 508], fill=(*CYAN, 230))
    label = "// REGISTRO DEL SISTEMA"
    d.text((128, 358), label, font=font(F_MONO_B, 16), fill=(*MAGENTA, 235))
    headline = HEADLINES[index][0]
    sub = HEADLINES[index][1]
    d.text((131, 397), headline, font=font(F_BOLD, 50), fill=(*MAGENTA, 60))
    d.text((128, 394), headline, font=font(F_BOLD, 50), fill=(*WHITE, 255))
    d.text((128, 470), sub, font=font(F_MONO, 20), fill=(*DIM, 235))
    return img


HEADLINES = [
    ("LA IA DESPERTÓ.", "Y OPTIMIZÓ LA REALIDAD."),
    ("CUATRO SECTORES.", "CERO SALIDAS."),
    ("MUTA. DISPARA. REAPARECE.", "LA MUERTE ES SOLO UN REINICIO."),
    ("LA IA TIENE MIEDO.", "ESTÁS CORROMPIENDO SU CÓDIGO."),
    ("DERRIBA EL NÚCLEO.", "INYECTA EL KILL-SWITCH."),
]


def laurel(d: ImageDraw.ImageDraw, cx: int, cy: int, side: int):
    pts = []
    for i in range(24):
        t = i / 23
        x = cx + side * (18 + 120 * t)
        y = cy + 58 - 150 * t + 62 * t * t
        pts.append((x, y))
    d.line(pts, fill=(*GOLD, 170), width=2, joint="curve")
    for i in range(4, 24, 2):
        x, y = pts[i]
        nx, ny = pts[i - 1]
        ang = math.atan2(ny - y, nx - x)
        for off in (-0.6, 0.6):
            lx = x + math.cos(ang + off) * 7
            ly = y + math.sin(ang + off) * 7
            d.ellipse([lx - 4, ly - 9, lx + 4, ly + 9], fill=(*GOLD, 150))


def end_card() -> Image.Image:
    img = background()
    d = ImageDraw.Draw(img, "RGBA")
    logo_f = font(F_BOLD, 78)
    left = "SYSTEM"
    right_text = ".CRASH()"
    wl = d.textlength(left, font=logo_f)
    wr = d.textlength(right_text, font=logo_f)
    x0 = (W - (wl + wr)) / 2
    glow_text(img, (x0, 112), left, logo_f, WHITE, blur=18)
    glow_text(img, (x0 + wl, 112), right_text, logo_f, GREEN, blur=18)

    laurel(d, W // 2 + 175, 402, 1)
    laurel(d, W // 2 - 175, 402, -1)
    badge = "JUEGO DEL AÑO"
    bf = font(F_MONO_B, 18)
    bw = tracked_width(d, badge, bf, 3)
    tracked(d, ((W - bw) / 2, 300), badge, bf, (*GOLD, 240), 3)
    year = "2026"
    yf = font(F_BOLD, 92)
    yw = d.textlength(year, font=yf)
    glow_text(img, ((W - yw) / 2, 332), year, yf, GOLD, blur=16, glow_alpha=110)

    edition = "SINGULARITY EDITION"
    ef = font(F_MONO_B, 17)
    ew = tracked_width(d, edition, ef, 3)
    tracked(d, ((W - ew) / 2, 466), edition, ef, (*CYAN, 225), 3)
    line_y = 512
    d.line(
        [(W / 2 - 210, line_y), (W / 2 + 210, line_y)], fill=(*GREEN[:3], 80), width=1
    )
    status_line(d, 534, "CUATRO SECTORES · UNA IA · CERO SALIDAS", DIM, 15)
    status_line(d, 610, "// FIN DE LA SIMULACIÓN", DIM, 14)
    status_line(d, 640, "GRACIAS POR JUGAR", WHITE, 18)
    return img


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    base = intro()
    base.save(OUT / "intro.png")
    add_glitch(base, 4).save(OUT / "intro_glitch_a.png")
    add_glitch(base, 9).save(OUT / "intro_glitch_b.png")
    end_card().save(OUT / "end.png")
    for i in range(len(HEADLINES)):
        story(i).save(OUT / f"story_{i + 1}.png")
    print("Tarjetas del tráiler en", OUT)


if __name__ == "__main__":
    main()
