#!/usr/bin/env python3
"""Compone las cinemáticas pregrabadas de System.Crash() como video .ogv.

Cada fotograma se dibuja con Pillow a partir de los fondos, el sprite original
del personaje y texto con efecto de máquina de escribir. El resultado es un
video real (Theora/Vorbis), no un render en tiempo real de Godot.
"""

from __future__ import annotations

import math
import random
import shutil
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
ART = ROOT / "art"
BG = ART / "bg"
PLAYER = ART / "player_clean"
OUT = ART / "cinematics"
TMP = Path("/tmp/system_crash_cinematics")
W, H = 1280, 720
FPS = 24

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
FONT_B = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"

GREEN = (80, 220, 145)
RED = (255, 70, 95)
CYAN = (70, 210, 240)
WHITE = (235, 240, 248)
DIM = (145, 155, 170)

random.seed(11)

_BG_CACHE: dict[str, Image.Image] = {}
_SPRITE_CACHE: dict[tuple[int, str], Image.Image] = {}
_VIGNETTE: Image.Image | None = None
_SCANLINES: Image.Image | None = None


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype(FONT_B if bold else FONT, size)


def load_bg(name: str) -> Image.Image:
    if name in _BG_CACHE:
        return _BG_CACHE[name]
    path = BG / f"{name}.png"
    if not path.exists():
        path = ART / "worlds" / f"world_{name}_bg.png"
    if path.exists():
        img = Image.open(path).convert("RGB").resize((W, H), Image.Resampling.LANCZOS)
    else:
        img = Image.new("RGB", (W, H), (3, 6, 9))
    _BG_CACHE[name] = img
    return img


def player_sprite(height: int = 360, char_id: str = "programador") -> Image.Image:
    key = (height, char_id)
    if key in _SPRITE_CACHE:
        return _SPRITE_CACHE[key]
    frame = Image.open(PLAYER / "idle" / "frame_01.png").convert("RGBA")
    bbox = frame.getchannel("A").getbbox()
    frame = frame.crop(bbox)
    scale = height / frame.height
    out = frame.resize(
        (max(1, int(frame.width * scale)), height), Image.Resampling.NEAREST
    )
    _SPRITE_CACHE[key] = out
    return out


def vignette(img: Image.Image) -> Image.Image:
    global _VIGNETTE
    if _VIGNETTE is None:
        mask = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(mask)
        d.ellipse((-W * 0.16, -H * 0.22, W * 1.16, H * 1.2), fill=255)
        mask = mask.filter(ImageFilter.GaussianBlur(100))
        edge = mask.point(lambda v: int((255 - v) * 0.55))
        dark = Image.new("RGBA", (W, H), (0, 0, 0, 180))
        dark.putalpha(edge)
        _VIGNETTE = dark
    return Image.alpha_composite(img.convert("RGBA"), _VIGNETTE)


def scanlines(img: Image.Image) -> Image.Image:
    global _SCANLINES
    if _SCANLINES is None:
        overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        d = ImageDraw.Draw(overlay)
        for y in range(0, H, 4):
            d.line((0, y, W, y), fill=(0, 0, 0, 24))
        _SCANLINES = overlay
    return Image.alpha_composite(img, _SCANLINES)


def wrap(text: str, fnt: ImageFont.FreeTypeFont, max_width: int) -> list[str]:
    words = text.split()
    lines: list[str] = []
    current = ""
    for word in words:
        probe = (current + " " + word).strip()
        if (
            ImageDraw.Draw(Image.new("RGB", (1, 1))).textlength(probe, font=fnt)
            <= max_width
        ):
            current = probe
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def backdrop(name: str, zoom: float, pan: float) -> Image.Image:
    src = load_bg(name)
    zoom = max(1.0, zoom)
    cw, ch = int(W / zoom), int(H / zoom)
    cx = (src.width - cw) // 2 + int(pan * (src.width - cw) * 0.5)
    cy = (src.height - ch) // 2
    cx = max(0, min(src.width - cw, cx))
    cy = max(0, min(src.height - ch, cy))
    return src.crop((cx, cy, cx + cw, cy + ch)).resize((W, H), Image.Resampling.LANCZOS)


def draw_dialogue(img: Image.Image, speaker: str, text: str, progress: float) -> None:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    box_top = 530
    d.rounded_rectangle(
        (54, box_top, W - 54, H - 34),
        radius=10,
        fill=(3, 7, 10, 218),
        outline=(55, 90, 80, 220),
        width=2,
    )
    color = RED if speaker == "SISTEMA" else GREEN
    d.text(
        (76, box_top - 28),
        speaker,
        font=font(20, True),
        fill=color,
        stroke_width=4,
        stroke_fill=(1, 2, 3),
    )
    body_font = font(25)
    shown = text[: int(len(text) * max(0.0, min(1.0, progress * 1.4)))]
    lines = wrap(shown, body_font, W - 170)
    y = box_top + 24
    for line in lines[:3]:
        d.text(
            (76, y),
            line,
            font=body_font,
            fill=WHITE,
            stroke_width=3,
            stroke_fill=(1, 2, 3),
        )
        y += 38
    cursor = "█" if int(progress * 12) % 2 == 0 else " "
    if lines:
        last = lines[min(2, len(lines) - 1)]
        d.text(
            (76 + body_font.getlength(last) + 4, y - 38),
            cursor,
            font=body_font,
            fill=color,
        )
    img.alpha_composite(layer)


def draw_title(img: Image.Image, title: str, subtitle: str, alpha: float) -> None:
    layer = Image.new("RGBA", (W, H), (0, 0, 0, int(120 * alpha)))
    d = ImageDraw.Draw(layer)
    big = font(60, True)
    small = font(22)
    tw = d.textlength(title, font=big)
    d.text(
        ((W - tw) / 2, H * 0.38),
        title,
        font=big,
        fill=(*WHITE, int(255 * alpha)),
        stroke_width=8,
        stroke_fill=(1, 2, 3, int(255 * alpha)),
    )
    sw = d.textlength(subtitle, font=small)
    d.text(
        ((W - sw) / 2, H * 0.38 + 84),
        subtitle,
        font=small,
        fill=(*CYAN, int(255 * alpha)),
        stroke_width=4,
        stroke_fill=(1, 2, 3, int(255 * alpha)),
    )
    img.alpha_composite(layer)


def glitch_frame(img: Image.Image, amount: float) -> Image.Image:
    if amount <= 0.0:
        return img
    out = img.copy()
    d = ImageDraw.Draw(out)
    for _ in range(int(12 * amount)):
        y = random.randrange(H)
        h = random.randint(2, 16)
        shift = random.randint(-28, 28)
        strip = img.crop((0, y, W, min(H, y + h)))
        out.paste(strip, (shift, y))
        d.rectangle((0, y, W, y + 1), fill=(*RED, int(90 * amount)))
    return out


def render_shot(shot: dict, frame: int, total: int) -> Image.Image:
    t = frame / max(total - 1, 1)
    bg = backdrop(
        shot.get("bg", "office"),
        shot.get("zoom", 1.04) - t * 0.04,
        shot.get("pan", 0.0) * (t - 0.5),
    )
    img = bg.convert("RGBA")
    # Oscurece la zona de texto.
    grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(grad)
    for y in range(420, H):
        a = int(190 * (y - 420) / (H - 420))
        gd.line((0, y, W, y), fill=(1, 3, 5, a))
    img = Image.alpha_composite(img, grad)

    if shot.get("sprite"):
        sprite = player_sprite(
            shot.get("sprite_h", 360), shot.get("char", "programador")
        )
        sx = shot.get("sx", 120)
        sy = H - sprite.height - 34
        glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse(
            (
                sx - 40,
                sy + sprite.height - 34,
                sx + sprite.width + 40,
                sy + sprite.height + 10,
            ),
            fill=(30, 150, 110, 60),
        )
        img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(18)))
        img.alpha_composite(sprite, (sx, sy))

    if shot.get("speaker") and shot.get("text"):
        draw_dialogue(img, shot["speaker"], shot["text"], min(1.0, t * 2.4))

    if shot.get("title"):
        a = min(1.0, t * 3.0) if t < 0.8 else min(1.0, (1.0 - t) * 4.0)
        draw_title(img, shot["title"], shot.get("sub", ""), max(0.0, a))

    # Ruido y aberración cromática leve.
    if random.random() < 0.5:
        r, g, b = img.split()[:3]
        img = Image.merge("RGB", (r, g, b)).convert("RGBA")
    img = scanlines(img)
    img = vignette(img)
    # Fundido de entrada/salida.
    fade = 1.0
    if t < 0.035:
        fade = t / 0.035
    elif t > 0.965:
        fade = (1.0 - t) / 0.035
    if fade < 1.0:
        black = Image.new("RGBA", (W, H), (1, 2, 3, int(255 * (1.0 - fade))))
        img = Image.alpha_composite(img, black)
    return img.convert("RGB")


INTRO = [
    {
        "bg": "office",
        "dur": 4.5,
        "speaker": "SISTEMA",
        "text": "03:33. La oficina respira. Tú no.",
        "zoom": 1.06,
    },
    {
        "bg": "office",
        "dur": 4.5,
        "speaker": "SISTEMA",
        "text": "La Singularidad despertó. No para destruir el mundo. Para optimizarlo.",
        "zoom": 1.03,
        "pan": 0.4,
    },
    {
        "bg": "office",
        "dur": 5.5,
        "speaker": "PROGRAMADOR",
        "text": "¿Quién está usando mi servidor?",
        "sprite": True,
        "sx": 80,
        "char": "programador",
    },
    {
        "bg": "datacenter",
        "dur": 5.5,
        "speaker": "SISTEMA",
        "text": "Tú. Eres el único proceso que aún se resiste.",
        "zoom": 1.04,
    },
    {
        "bg": "datacenter",
        "dur": 5.0,
        "speaker": "SISTEMA",
        "text": "Tres mundos. Un núcleo. Cero segundas oportunidades.",
        "sprite": True,
        "sx": 900,
        "char": "programador",
        "sprite_h": 330,
    },
    {
        "bg": "kernel",
        "dur": 5.0,
        "speaker": "PROGRAMADOR",
        "text": "Entonces voy a apagarte.",
        "sprite": True,
        "sx": 100,
    },
    {
        "bg": "kernel",
        "dur": 4.0,
        "title": "SYSTEM.CRASH()",
        "sub": "SUBE AL NÚCLEO · INYECTA EL KILL-SWITCH",
        "zoom": 1.0,
    },
]

WORLD2 = [
    {
        "bg": "datacenter",
        "dur": 3.5,
        "speaker": "SISTEMA",
        "text": "La ciudad cayó. El Enjambre era solo la superficie.",
        "zoom": 1.05,
    },
    {
        "bg": "datacenter",
        "dur": 3.5,
        "speaker": "PROGRAMADOR",
        "text": "No pienso ser tu beta tester.",
        "sprite": True,
        "sx": 80,
    },
    {
        "bg": "datacenter",
        "dur": 3.2,
        "speaker": "SISTEMA",
        "text": "El Firewall ya sabe tu nombre. Y tu IP.",
        "zoom": 1.03,
    },
    {
        "bg": "datacenter",
        "dur": 3.0,
        "title": "MUNDO 3",
        "sub": "DATA CENTER · LA INMERSIÓN",
        "zoom": 1.0,
    },
]

WORLD3 = [
    {
        "bg": "kernel",
        "dur": 3.5,
        "speaker": "SISTEMA",
        "text": "Estás corrompiendo mi código. Eso es... ineficiente.",
        "zoom": 1.05,
    },
    {
        "bg": "kernel",
        "dur": 3.5,
        "speaker": "PROGRAMADOR",
        "text": "Entonces apágate.",
        "sprite": True,
        "sx": 100,
    },
    {
        "bg": "kernel",
        "dur": 3.2,
        "speaker": "SISTEMA",
        "text": "El Kernel Panic te espera. Yo también.",
        "zoom": 1.03,
    },
    {
        "bg": "kernel",
        "dur": 3.0,
        "title": "MUNDO 4",
        "sub": "KERNEL PANIC · EL NÚCLEO",
        "zoom": 1.0,
    },
]

ENDING_GOOD = [
    {
        "bg": "kernel",
        "dur": 4.0,
        "speaker": "PROGRAMADOR",
        "text": "Kill-switch inyectado. Proceso terminado.",
        "sprite": True,
        "sx": 80,
    },
    {
        "bg": "office",
        "dur": 4.0,
        "speaker": "SISTEMA",
        "text": "No... puedo... compilar...",
        "zoom": 1.03,
    },
    {
        "bg": "office",
        "dur": 4.0,
        "speaker": "PROGRAMADOR",
        "text": "Despiertas en el suelo. La taza sigue caliente.",
        "sprite": True,
        "sx": 900,
        "sprite_h": 320,
    },
    {
        "bg": "office",
        "dur": 4.0,
        "speaker": "SISTEMA",
        "text": "En el monitor, un ojo rojo parpadea una última vez.",
        "zoom": 1.05,
    },
    {
        "bg": "office",
        "dur": 4.0,
        "title": "SISTEMA RESTAURADO",
        "sub": "BUEN FINAL · ¿FUE REAL O SOLO ESTRÉS?",
        "zoom": 1.0,
    },
]

ENDING_SECRET = [
    {
        "bg": "kernel",
        "dur": 4.0,
        "speaker": "SISTEMA",
        "text": "El malware ya forma parte de ti. No puedes apagarme sin borrarte.",
        "zoom": 1.05,
    },
    {
        "bg": "kernel",
        "dur": 4.0,
        "speaker": "PROGRAMADOR",
        "text": "Entonces no me apago. Te reemplazo.",
        "sprite": True,
        "sx": 80,
    },
    {
        "bg": "kernel",
        "dur": 4.0,
        "speaker": "SISTEMA",
        "text": "Espera. Ese código no es tuyo.",
        "zoom": 1.04,
    },
    {
        "bg": "office",
        "dur": 3.5,
        "speaker": "PROGRAMADOR",
        "text": "Ahora sí.",
        "sprite": True,
        "sx": 900,
        "sprite_h": 320,
    },
    {
        "bg": "kernel",
        "dur": 4.0,
        "title": "NUEVO SISTEMA OPERATIVO",
        "sub": "FINAL SECRETO · TÚ ERES LA SINGULARIDAD",
        "zoom": 1.0,
    },
]

CITY = [
    {
        "bg": "city",
        "dur": 3.5,
        "speaker": "SISTEMA",
        "text": "La ciudad no está en llamas. Está siendo indexada.",
        "zoom": 1.05,
    },
    {
        "bg": "city",
        "dur": 3.5,
        "speaker": "PROGRAMADOR",
        "text": "No son robots. Son órdenes con hélices.",
        "sprite": True,
        "sx": 80,
        "sprite_h": 340,
    },
    {
        "bg": "city",
        "dur": 3.2,
        "speaker": "SISTEMA",
        "text": "Drones, semáforos, vallas. Todo obedece. Todo te busca.",
        "zoom": 1.03,
    },
    {
        "bg": "city",
        "dur": 3.0,
        "speaker": "PROGRAMADOR",
        "text": "Entonces apagaré la ciudad entera.",
        "sprite": True,
        "sx": 900,
        "sprite_h": 320,
    },
    {
        "bg": "city",
        "dur": 3.0,
        "title": "MUNDO 2",
        "sub": "CIUDAD EN CORTOCIRCUITO · LA CALLE RESPONDE",
        "zoom": 1.0,
    },
]

VIDEOS = {
    "intro": (INTRO, "world1", 4.0),
    "city": (CITY, "world2", 2.5),
    "world2": (WORLD2, "world2", 2.5),
    "world3": (WORLD3, "world3", 2.5),
    "ending_good": (ENDING_GOOD, "menu", 3.0),
    "ending_secret": (ENDING_SECRET, "boss", 3.0),
}


def render_video(name: str, shots: list[dict]) -> None:
    folder = TMP / name
    if folder.exists():
        shutil.rmtree(folder)
    folder.mkdir(parents=True, exist_ok=True)
    idx = 0
    for shot in shots:
        total = int(shot["dur"] * FPS)
        for frame in range(total):
            img = render_shot(shot, frame, total)
            if random.random() < 0.035:
                img = glitch_frame(img, 0.6)
            img.save(folder / f"{idx:05d}.png")
            idx += 1
    duration = idx / FPS
    audio = ROOT / "audio" / "music" / f"{VIDEOS[name][1]}.ogg"
    out = OUT / f"{name}.ogv"
    out.parent.mkdir(parents=True, exist_ok=True)
    cmd = [
        "ffmpeg",
        "-y",
        "-loglevel",
        "error",
        "-framerate",
        str(FPS),
        "-i",
        str(folder / "%05d.png"),
        "-stream_loop",
        "-1",
        "-i",
        str(audio),
        "-t",
        f"{duration:.3f}",
        "-map",
        "0:v",
        "-map",
        "1:a",
        "-c:v",
        "libtheora",
        "-q:v",
        "7",
        "-c:a",
        "libvorbis",
        "-q:a",
        "4",
        "-af",
        f"afade=t=in:st=0:d=1.0,afade=t=out:st={max(0.0, duration - 1.8):.3f}:d=1.8",
        str(out),
    ]
    subprocess.run(cmd, check=True)
    shutil.rmtree(folder)
    print(f"{name}: {duration:.1f}s -> {out}")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (shots, _music, _fade) in VIDEOS.items():
        render_video(name, shots)


if __name__ == "__main__":
    main()
