"""Póster de jefes para el tráiler de SYSTEM.CRASH()."""

from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from PIL import ImageFilter as _IF

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art" / "trailer" / "poster_boss.png"
W, H = 1280, 720
GREEN = (122, 255, 186)
WHITE = (236, 250, 244)
DIM = (120, 152, 146)
MAGENTA = (255, 74, 118)
CYAN = (94, 226, 255)

F_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
F_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
F_MONO_B = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"


def main():
    img = Image.new("RGBA", (W, H), (6, 8, 10, 255))
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(H):
        t = max(0.0, 1.0 - abs(y - H * 0.45) / (H * 0.6)) ** 2
        d.line([(0, y), (W, y)], fill=(8, 22 + int(20 * t), 20 + int(22 * t), 255))

    boss = Image.open(ROOT / "art" / "bosses" / "swarm.png").convert("RGBA")
    boss = boss.resize((520, 520), Image.LANCZOS)
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse([W - 600, 80, W - 20, 660], fill=(255, 74, 118, 40))
    halo = halo.filter(_IF.GaussianBlur(60))
    img.alpha_composite(halo)
    img.alpha_composite(boss, (W - 560, 100))

    for y in range(0, H, 3):
        d.line([(0, y), (W, y)], fill=(0, 0, 0, 30))

    d.text(
        (70, 120),
        "// BESTIARIO DEL NÚCLEO",
        font=ImageFont.truetype(F_MONO_B, 18),
        fill=(*MAGENTA, 235),
    )
    d.text(
        (70, 160),
        "CUATRO JEFES.",
        font=ImageFont.truetype(F_BOLD, 64),
        fill=(*WHITE, 255),
    )
    d.text(
        (70, 232),
        "DOS FASES.",
        font=ImageFont.truetype(F_BOLD, 64),
        fill=(*GREEN, 255),
    )
    d.text(
        (70, 330),
        "EL ADMINISTRADOR · EL ENJAMBRE",
        font=ImageFont.truetype(F_MONO, 17),
        fill=(*DIM, 230),
    )
    d.text(
        (70, 356),
        "EL FIREWALL · LA SINGULARIDAD",
        font=ImageFont.truetype(F_MONO, 17),
        fill=(*DIM, 230),
    )
    d.line([(70, 400), (560, 400)], fill=(*GREEN[:3], 90), width=1)
    d.text(
        (70, 424),
        "BULLET HELL · OLEADAS · SIN PIEDAD",
        font=ImageFont.truetype(F_MONO_B, 19),
        fill=(*CYAN, 230),
    )
    d.text(
        (70, 620),
        "MUERE. APRENDE. REINICIA.",
        font=ImageFont.truetype(F_MONO, 16),
        fill=(*DIM, 200),
    )
    img.save(OUT)
    print("OK ->", OUT)


if __name__ == "__main__":
    main()
