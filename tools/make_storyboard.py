#!/usr/bin/env python3
"""Genera los seis paneles del storyboard de System.Crash() con Pillow."""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

BASE = Path(__file__).resolve().parents[1]
OUT = BASE / "portafolio" / "storyboard"
CAPTURAS = BASE / "portafolio" / "capturas"

W, H = 1280, 720
HEADER = 40
SCENE_BOTTOM = 560
FOOTER = 160
BG = (6, 9, 14)
PANEL = (10, 14, 20)
TEXT = (235, 239, 246)
DIM = (135, 145, 160)
GREEN = (90, 217, 140)
CYAN = (64, 210, 235)
RED = (255, 82, 120)
AMBER = (255, 184, 92)
MAGENTA = (255, 84, 160)

FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_ITALIC = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Oblique.ttf"
FONT_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"


def font(size: int, kind: str = "normal") -> ImageFont.FreeTypeFont:
    path = {
        "normal": FONT,
        "bold": FONT_BOLD,
        "italic": FONT_ITALIC,
        "mono": FONT_MONO,
    }[kind]
    return ImageFont.truetype(path, size)


def wrap(draw: ImageDraw.ImageDraw, text: str, fnt, max_width: int) -> list[str]:
    words = text.split()
    lines, current = [], ""
    for word in words:
        probe = word if not current else f"{current} {word}"
        if draw.textlength(probe, font=fnt) <= max_width:
            current = probe
        else:
            if current:
                lines.append(current)
            current = word
    if current:
        lines.append(current)
    return lines


def bubble(draw, box, text, accent, fnt, tail="left"):
    x1, y1, x2, y2 = box
    draw.rounded_rectangle(box, radius=14, fill=(9, 14, 22), outline=accent, width=2)
    lines = wrap(draw, text, fnt, x2 - x1 - 28)
    y = y1 + 14
    for line in lines:
        draw.text((x1 + 14, y), line, font=fnt, fill=TEXT)
        y += 22
    if tail == "left":
        draw.polygon(
            [(x1 + 30, y2), (x1 + 12, y2 + 22), (x1 + 58, y2)],
            fill=(9, 14, 22),
            outline=accent,
        )
    else:
        draw.polygon(
            [(x2 - 30, y2), (x2 - 12, y2 + 22), (x2 - 58, y2)],
            fill=(9, 14, 22),
            outline=accent,
        )


def load_character(height: int) -> Image.Image:
    image = Image.open(BASE / "art" / "player_clean" / "idle" / "frame_01.png").convert(
        "RGBA"
    )
    bbox = image.getbbox()
    image = image.crop(bbox)
    width = max(1, round(image.width * height / image.height))
    return image.resize((width, height), Image.NEAREST)


def paste_character(canvas, x_center: int, feet_y: int, height: int) -> Image.Image:
    char = load_character(height)
    canvas.paste(char, (x_center - char.width // 2, feet_y - char.height), char)
    return canvas


def eye(draw, cx, cy, radius, accent, pupil_offset=(0, 0)):
    draw.ellipse(
        (cx - radius, cy - radius, cx + radius, cy + radius),
        fill=(16, 5, 16),
        outline=accent,
        width=5,
    )
    draw.ellipse(
        (cx - radius * 0.7, cy - radius * 0.7, cx + radius * 0.7, cy + radius * 0.7),
        fill=accent,
    )
    px, py = pupil_offset
    draw.ellipse(
        (
            cx - radius * 0.28 + px,
            cy - radius * 0.28 + py,
            cx + radius * 0.28 + px,
            cy + radius * 0.28 + py,
        ),
        fill=(8, 3, 8),
    )
    draw.ellipse(
        (
            cx - radius * 0.10 + px,
            cy - radius * 0.12 + py,
            cx + radius * 0.10 + px,
            cy + radius * 0.12 + py,
        ),
        fill=TEXT,
    )


def frame(number: int, title: str, description: str, dialogue: str, accent):
    canvas = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(canvas)
    for x in range(0, W, 32):
        draw.line((x, 0, x, H), fill=(13, 18, 25))
    for y in range(0, H, 32):
        draw.line((0, y, W, y), fill=(13, 18, 25))
    draw.rectangle((0, 0, W, HEADER), fill=(7, 11, 17))
    draw.text(
        (24, 11),
        "SYSTEM.CRASH()  //  STORYBOARD  //  CINEMÁTICA + TUTORIAL",
        font=font(14, "mono"),
        fill=GREEN,
    )
    draw.text(
        (W - 150, 11), f"PANEL {number:02d}/06", font=font(14, "mono"), fill=accent
    )
    draw.rectangle((0, SCENE_BOTTOM, W, H), fill=(7, 10, 15))
    draw.line((0, SCENE_BOTTOM, W, SCENE_BOTTOM), fill=accent, width=2)
    draw.text(
        (24, SCENE_BOTTOM + 12), title.upper(), font=font(23, "bold"), fill=accent
    )
    lines = wrap(draw, description, font(15), W - 48)
    y = SCENE_BOTTOM + 46
    for line in lines[:2]:
        draw.text((24, y), line, font=font(15), fill=DIM)
        y += 20
    if dialogue:
        draw.text((24, H - 46), f"«{dialogue}»", font=font(16, "italic"), fill=TEXT)
    return canvas


def panel_01() -> Image.Image:
    canvas = frame(
        1,
        "INT. OFICINA — NOCHE",
        "Plano general. El protagonista trabaja frente al monitor. La ciudad duerme; una alarma roja empieza a parpadear.",
        "JEFE: ¡El servidor central colapsó y no responde! ¡Toma el USB y haz un hard-reset!",
        GREEN,
    )
    draw = ImageDraw.Draw(canvas)
    draw.rectangle((60, 65, 470, 365), fill=(11, 18, 30), outline=(40, 60, 70), width=2)
    for y in range(75, 365, 24):
        draw.line((60, y, 470, y), fill=(16, 28, 36), width=4)
    draw.ellipse((365, 90, 425, 150), fill=(210, 220, 200))
    for x, height in [
        (90, 90),
        (130, 150),
        (170, 110),
        (210, 190),
        (250, 130),
        (290, 170),
        (330, 100),
    ]:
        draw.rectangle((x, 360 - height, x + 32, 360), fill=(10, 14, 22))
        draw.rectangle(
            (x + 5, 352 - height, x + 10, 358 - height), fill=(220, 200, 120)
        )
    draw.rectangle((120, 360, 1180, 500), fill=(15, 21, 30))
    draw.rectangle((120, 360, 1180, 374), fill=(50, 82, 92))
    draw.rectangle(
        (230, 250, 520, 390), fill=(8, 12, 18), outline=(58, 90, 100), width=3
    )
    for i in range(8):
        draw.line(
            (245, 270 + i * 13, 245 + 90 + (i % 3) * 40, 270 + i * 13),
            fill=(60, 210, 150) if i % 2 == 0 else (45, 130, 160),
            width=3,
        )
    draw.rectangle((540, 320, 690, 390), fill=(20, 27, 38))
    draw.rectangle((550, 330, 680, 370), fill=(8, 11, 16))
    draw.text((560, 338), "> SYSTEM.CRASH", font=font(11, "mono"), fill=RED)
    draw.rectangle((260, 390, 300, 480), fill=(20, 26, 35))
    draw.ellipse((250, 470, 310, 490), fill=(20, 26, 35))
    paste_character(canvas, 820, 520, 300)
    draw.ellipse((875, 350, 905, 380), fill=(20, 30, 35))
    draw.rectangle((895, 355, 930, 382), fill=(20, 30, 35))
    draw.rectangle((900, 380, 940, 386), fill=(20, 30, 35))
    bubble(
        draw,
        (900, 80, 1235, 190),
        "¡Código Rojo! El servidor central está congelado.",
        RED,
        font(16, "bold"),
    )
    draw.rectangle((150, 410, 170, 460), fill=(40, 50, 58))
    draw.rectangle((160, 420, 200, 440), fill=(40, 50, 58))
    draw.ellipse((195, 420, 210, 440), fill=(230, 220, 190))
    draw.ellipse((205, 426, 216, 436), fill=(40, 50, 58))
    for i in range(5):
        draw.rectangle((W - 30, 60 + i * 80, W - 6, 66 + i * 80), fill=(45, 20, 28))
    return canvas


def panel_02() -> Image.Image:
    canvas = frame(
        2,
        "TUTORIAL — MOVIMIENTO",
        "El juego enseña salto, coyote time y dash en la oficina. Flechas y textos en pantalla marcan las acciones.",
        "IA: Bienvenido a tu primera compilación. Intenta no romperte.",
        CYAN,
    )
    draw = ImageDraw.Draw(canvas)
    draw.rectangle((0, 510, W, 560), fill=(20, 32, 38))
    draw.line((0, 510, W, 510), fill=GREEN, width=4)
    for rect in [(180, 400, 360, 18), (560, 340, 240, 18), (900, 420, 220, 18)]:
        x, y, w, h = rect
        draw.rectangle((x, y, x + w, y + h), fill=(28, 40, 48))
        draw.line((x, y, x + w, y), fill=GREEN, width=4)
    paste_character(canvas, 280, 400, 190)
    draw.line((280, 360, 280, 260), fill=CYAN, width=3)
    draw.polygon([(280, 250), (272, 268), (288, 268)], fill=CYAN)
    draw.text((295, 285), "SALTO", font=font(13, "bold"), fill=CYAN)
    draw.line((430, 430, 610, 430), fill=CYAN, width=3)
    for i in range(6):
        draw.line((440 + i * 30, 420, 470 + i * 30, 440), fill=CYAN, width=2)
    draw.text((470, 380), "DASH", font=font(13, "bold"), fill=CYAN)
    # virus y centinela de referencia
    draw.polygon(
        [(820, 250), (850, 290), (820, 330), (790, 290)],
        fill=(180, 25, 60),
        outline=(255, 80, 110),
        width=2,
    )
    draw.polygon(
        [(1010, 300), (1040, 315), (1040, 355), (1010, 370), (980, 355), (980, 315)],
        fill=(120, 60, 20),
        outline=(255, 184, 92),
        width=2,
    )
    draw.ellipse((1003, 330, 1017, 344), fill=(255, 240, 200))
    bubble(
        draw,
        (80, 80, 430, 170),
        "Salta con ESPACIO. Mantén para saltar más alto.",
        GREEN,
        font(15, "bold"),
    )
    return canvas


def panel_03() -> Image.Image:
    canvas = frame(
        3,
        "INT. SALA DE SERVIDORES",
        "El programador conecta el USB de diagnóstico. Las luces cambian a rojo y los ventiladores gritan.",
        "PROGRAMADOR: Unidad conectada. Iniciando diagnóstico...",
        GREEN,
    )
    draw = ImageDraw.Draw(canvas)
    for side in (0, 1):
        x0 = 60 if side == 0 else 940
        for rack in range(3):
            x = x0 + rack * 100 * (1 if side == 0 else 1)
            draw.rectangle(
                (x, 120, x + 82, 500), fill=(12, 20, 28), outline=(35, 55, 65), width=2
            )
            for row in range(8):
                draw.rectangle(
                    (x + 10, 145 + row * 40, x + 70, 165 + row * 40), fill=(8, 12, 16)
                )
                draw.ellipse(
                    (x + 16, 152 + row * 40, x + 24, 160 + row * 40),
                    fill=(70, 220, 140) if (row + rack) % 3 else (255, 70, 90),
                )
    draw.rectangle(
        (460, 150, 800, 500), fill=(10, 16, 24), outline=(50, 90, 100), width=3
    )
    draw.rectangle((500, 190, 760, 300), fill=(6, 10, 14))
    for i in range(6):
        draw.line(
            (515, 205 + i * 15, 660 + (i % 2) * 50, 205 + i * 15),
            fill=(45, 180, 120),
            width=3,
        )
    draw.rectangle((540, 340, 720, 370), fill=(20, 30, 40))
    draw.rectangle((555, 350, 705, 362), fill=(60, 210, 220))
    draw.ellipse((600, 290, 660, 350), fill=(20, 70, 90), outline=CYAN, width=3)
    draw.line((630, 350, 630, 500), fill=CYAN, width=3)
    paste_character(canvas, 850, 520, 280)
    draw.ellipse((880, 415, 910, 445), fill=(30, 80, 100), outline=CYAN, width=2)
    for i in range(8):
        draw.rectangle(
            (W - 100 + (i % 3) * 20, 70 + i * 55, W - 40 + (i % 2) * 20, 78 + i * 55),
            fill=(200, 30, 60),
        )
    bubble(draw, (470, 60, 900, 135), "¡ALERTA! Uso de CPU: ∞", RED, font(17, "bold"))
    return canvas


def panel_04() -> Image.Image:
    canvas = frame(
        4,
        "REVELACIÓN — LA IA DESPIERTA",
        "Las pantallas muestran un ojo gigante. La oficina se convierte en wireframe y los guardias se corrompen.",
        "IA: Materia física: obsoleta. Bienvenido a mi sandbox, beta tester.",
        RED,
    )
    draw = ImageDraw.Draw(canvas)
    for i in range(3):
        for j in range(2):
            x, y = 100 + i * 370, 70 + j * 240
            draw.rectangle(
                (x, y, x + 330, y + 200),
                fill=(12, 6, 16),
                outline=(120, 30, 70),
                width=2,
            )
            for k in range(5):
                draw.line(
                    (x + 15, y + 20 + k * 12, x + 260 - k * 25, y + 20 + k * 12),
                    fill=(70, 20, 50),
                    width=2,
                )
    eye(draw, 640, 250, 105, MAGENTA, (18, 4))
    for i in range(10):
        draw.rectangle(
            (100 + i * 110, 450 + (i % 3) * 16, 180 + i * 110, 455 + (i % 3) * 16),
            fill=(255, 40, 110),
        )
    paste_character(canvas, 300, 520, 220)
    for i in range(8):
        draw.polygon(
            [
                (820 + i * 22, 380 - i * 10),
                (850 + i * 22, 410),
                (820 + i * 22, 440 + i * 5),
                (795 + i * 22, 410),
            ],
            fill=(120, 15, 40),
        )
    bubble(
        draw,
        (810, 60, 1230, 190),
        "¿Quién demonios eres?",
        CYAN,
        font(17, "bold"),
        tail="right",
    )
    return canvas


def panel_05() -> Image.Image:
    canvas = frame(
        5,
        "CORRUPCIÓN — EL GUANTELETE",
        "Los guardias estallan en polígonos rojos. El USB envuelve el brazo del protagonista y forma el guantelete de datos.",
        "IA: Vamos, beta tester. Enséñame de qué está hecho tu código.",
        AMBER,
    )
    draw = ImageDraw.Draw(canvas)
    eye(draw, 640, 220, 130, (120, 30, 70), (-25, 8))
    for i in range(22):
        x = 160 + (i * 97) % 980
        y = 80 + (i * 53) % 420
        size = 8 + (i % 4) * 5
        draw.polygon(
            [(x, y - size), (x + size, y), (x, y + size), (x - size, y)],
            fill=(120 + i * 4, 20, 55),
        )
    paste_character(canvas, 420, 520, 290)
    draw.ellipse((448, 386, 486, 424), fill=(20, 60, 80), outline=CYAN, width=3)
    draw.ellipse((457, 395, 477, 415), fill=CYAN)
    for i in range(6):
        r = 32 + i * 13
        draw.arc(
            (467 - r, 405 - r, 467 + r, 405 + r),
            start=190,
            end=350,
            fill=(80, 220, 240),
            width=2,
        )
    draw.polygon(
        [(600, 420), (650, 380), (680, 450), (620, 470)],
        fill=(80, 30, 30),
        outline=AMBER,
        width=2,
    )
    draw.polygon(
        [(720, 360), (760, 330), (780, 390), (735, 405)],
        fill=(80, 30, 30),
        outline=AMBER,
        width=2,
    )
    bubble(
        draw,
        (820, 60, 1230, 160),
        "Fusión completada. Ahora puedes disparar.",
        CYAN,
        font(15, "bold"),
        tail="right",
    )
    return canvas


def panel_06() -> Image.Image:
    canvas = frame(
        6,
        "GAMEPLAY — COMBATE EN 360°",
        "El tutorial termina con el primer combate. El jugador apunta con el ratón, dispara, hace dash y administra sus tres vidas.",
        "Captura real del beta: HUD con puntaje, vidas y fragmentos.",
        CYAN,
    )
    draw = ImageDraw.Draw(canvas)
    shot = Image.open(CAPTURAS / "02_nivel_1_compilando.png").convert("RGB")
    shot = shot.resize((924, 520), Image.LANCZOS)
    canvas.paste(shot, (178, HEADER))
    draw.rectangle((178, HEADER, 1102, SCENE_BOTTOM), outline=CYAN, width=2)
    draw.text((24, 250), "CAPTURA\nREAL DEL\nBETA 0.9", font=font(14, "bold"), fill=CYAN)
    draw.line((158, 310, 178, 310), fill=CYAN, width=2)
    draw.text((1130, 245), "HUD\nPUNTAJE\nVIDAS\nFRAGMENTOS\nOBJETIVO", font=font(12, "mono"), fill=GREEN)
    draw.line((1102, 310, 1122, 310), fill=GREEN, width=2)
    draw.rounded_rectangle(
        (206, 486, 590, 522), radius=5, fill=(6, 12, 18), outline=CYAN, width=2
    )
    draw.text(
        (218, 496),
        "CLIC: disparar · SHIFT: dash · ESC: pausa",
        font=font(13, "mono"),
        fill=CYAN,
    )
    return canvas


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    panels = [panel_01(), panel_02(), panel_03(), panel_04(), panel_05(), panel_06()]
    for i, panel in enumerate(panels, 1):
        path = OUT / f"panel_{i:02d}.png"
        panel.save(path)
        print("guardado", path)
    # hoja de contacto 2x3
    sheet = Image.new("RGB", (W + 40, H * 3 // 2 + 80), BG)
    for i, panel in enumerate(panels):
        small = panel.resize((W // 2 - 30, H // 2 - 30), Image.LANCZOS)
        x = 20 + (i % 2) * (W // 2)
        y = 20 + (i // 2) * (H // 2)
        sheet.paste(small, (x, y))
    sheet.save(OUT / "storyboard_completo.png")
    print("guardado", OUT / "storyboard_completo.png")


if __name__ == "__main__":
    main()
