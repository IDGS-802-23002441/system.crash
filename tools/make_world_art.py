#!/usr/bin/env python3
"""Genera el arte procedural de personajes, objetos y escenarios.

Todo se dibuja sin antialias, con contornos oscuros y paletas limitadas, para
que combine con el pixel art del jugador. Salida: art/worlds y art/sprites.
"""

import math
import os
import random

from PIL import Image, ImageDraw

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(BASE, "art")
SPRITES = os.path.join(ARTE, "sprites")
MUNDOS = os.path.join(ARTE, "worlds")

OSCURO = (10, 8, 16, 255)


def lienzo(ancho, alto):
    return Image.new("RGBA", (ancho, alto), (0, 0, 0, 0))


def poligono(dibujo, puntos, relleno, borde=OSCURO, grosor=3):
    dibujo.polygon(puntos, fill=relleno)
    if grosor > 0:
        dibujo.line(puntos + [puntos[0]], fill=borde, width=grosor, joint="curve")


def degradado(ancho, alto, arriba, abajo):
    imagen = lienzo(ancho, alto)
    dibujo = ImageDraw.Draw(imagen)
    for y in range(alto):
        t = y / max(alto - 1, 1)
        color = tuple(int(arriba[i] + (abajo[i] - arriba[i]) * t) for i in range(3))
        dibujo.line([(0, y), (ancho, y)], fill=color + (255,))
    return imagen


def dither(dibujo, caja, color, paso=2, fase=0):
    x0, y0, x1, y1 = caja
    for y in range(y0, y1, paso):
        for x in range(x0 + fase, x1, paso * 2):
            dibujo.point((x, y), fill=color)


def ruido(dibujo, caja, colores, cantidad, semilla):
    rng = random.Random(semilla)
    x0, y0, x1, y1 = caja
    for _ in range(cantidad):
        x = rng.randrange(x0, max(x0 + 1, x1))
        y = rng.randrange(y0, max(y0 + 1, y1))
        dibujo.point((x, y), fill=rng.choice(colores))


def guardar_spriteframes(ruta, animaciones):
    """animaciones: [(nombre, fps, loop, [rutas relativas al proyecto])]"""
    recursos = []
    ids = {}
    for _, _, _, rutas in animaciones:
        for camino in rutas:
            if camino not in ids:
                ids[camino] = "r%d" % (len(ids) + 1)
                recursos.append(camino)

    lineas = [
        '[gd_resource type="SpriteFrames" load_steps=%d format=3]' % (len(ids) + 1),
        "",
    ]
    for camino, identificador in ids.items():
        lineas.append(
            '[ext_resource type="Texture2D" path="%s" id="%s"]'
            % (camino, identificador)
        )
    lineas += ["", "[resource]", "animations = ["]

    bloques = []
    for nombre, fps, loop, rutas in animaciones:
        cuerpo = ",\n".join(
            '{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}' % ids[camino]
            for camino in rutas
        )
        bloques.append(
            '"frames": [\n%s\n],\n"loop": %s,\n"name": &"%s",\n"speed": %s'
            % (cuerpo, "true" if loop else "false", nombre, fps)
        )
    lineas.append(",\n".join("{\n" + b + "\n}" for b in bloques) + "]")
    with open(ruta, "w") as archivo:
        archivo.write("\n".join(lineas) + "\n")


def guardar_frames(carpeta, animaciones):
    os.makedirs(carpeta, exist_ok=True)
    salida = []
    for nombre, fps, loop, imagenes in animaciones:
        rutas = []
        for i, imagen in enumerate(imagenes, 1):
            archivo = "%s_%02d.png" % (nombre, i)
            imagen.save(os.path.join(carpeta, archivo))
            rutas.append(
                "res://art/sprites/%s/%s" % (os.path.basename(carpeta), archivo)
            )
        salida.append((nombre, fps, loop, rutas))
    relacion = os.path.join(carpeta, "frames.tres")
    guardar_spriteframes(relacion, salida)


# --------------------------------------------------------------------------- #
# Personajes
# --------------------------------------------------------------------------- #


def virus(frame, total=4):
    lado = 64
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    pulso = (0, 2, 0, -2)[frame % 4]
    radio = 23 + pulso // 2
    centro = lado // 2

    for extra, alfa in ((8, 26), (4, 54)):
        dibujo.ellipse(
            [
                centro - radio - extra,
                centro - radio - extra,
                centro + radio + extra,
                centro + radio + extra,
            ],
            fill=(255, 40, 80, alfa),
        )

    puntos = [
        (centro, centro - radio),
        (centro + radio, centro),
        (centro, centro + radio),
        (centro - radio, centro),
    ]
    poligono(dibujo, puntos, (156, 22, 48, 255), OSCURO, 3)

    # Fachada superior iluminada y sombra inferior.
    dibujo.polygon(
        [
            (centro, centro - radio + 4),
            (centro + 3, centro - 2),
            (centro - radio + 10, centro - 2),
        ],
        fill=(214, 54, 80, 255),
    )
    dibujo.polygon(
        [
            (centro, centro + radio - 4),
            (centro - 2, centro + 3),
            (centro + radio - 10, centro + 3),
        ],
        fill=(96, 10, 30, 255),
    )

    # Ojo.
    ojo_y = centro + (1, 0, -1, 0)[frame % 4]
    dibujo.ellipse(
        [centro - 11, ojo_y - 11, centro + 11, ojo_y + 11], fill=(24, 4, 12, 255)
    )
    dibujo.ellipse(
        [centro - 8, ojo_y - 8, centro + 8, ojo_y + 8], fill=(255, 238, 240, 255)
    )
    pupila_x = centro + (-1, 1, 0, -1)[frame % 4]
    dibujo.ellipse(
        [pupila_x - 3, ojo_y - 3, pupila_x + 3, ojo_y + 3], fill=(200, 16, 58, 255)
    )

    # Púas.
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        punta = (centro + dx * (radio + 7), centro + dy * (radio + 7))
        base_a = (centro + dx * radio + dy * 4, centro + dy * radio + dx * 4)
        base_b = (centro + dx * radio - dy * 4, centro + dy * radio - dx * 4)
        poligono(dibujo, [punta, base_a, base_b], (120, 14, 40, 255), OSCURO, 2)
    return imagen


def centinela(frame):
    lado = 64
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    centro = lado // 2
    flotar = (0, 1, 0, -1)[frame % 4]

    for extra, alfa in ((9, 24), (4, 52)):
        dibujo.ellipse(
            [8 - extra, 10 - extra + flotar, 56 + extra, 58 + extra + flotar],
            fill=(255, 160, 40, alfa),
        )

    puntos = [
        (centro, centro - 25 + flotar),
        (centro + 22, centro - 12 + flotar),
        (centro + 22, centro + 12 + flotar),
        (centro, centro + 25 + flotar),
        (centro - 22, centro + 12 + flotar),
        (centro - 22, centro - 12 + flotar),
    ]
    poligono(dibujo, puntos, (196, 110, 24, 255), OSCURO, 3)

    # Placa interior y remaches.
    placa = [
        (centro, centro - 17 + flotar),
        (centro + 15, centro - 8 + flotar),
        (centro + 15, centro + 8 + flotar),
        (centro, centro + 17 + flotar),
        (centro - 15, centro + 8 + flotar),
        (centro - 15, centro - 8 + flotar),
    ]
    poligono(dibujo, placa, (122, 64, 16, 255), (46, 22, 6, 255), 2)
    for px, py in (
        (centro, centro - 21 + flotar),
        (centro + 18, centro + flotar),
        (centro - 18, centro + flotar),
        (centro, centro + 21 + flotar),
    ):
        dibujo.rectangle([px - 1, py - 1, px + 1, py + 1], fill=(92, 48, 10, 255))

    # Aletas.
    dibujo.rectangle(
        [2, centro - 5 + flotar, 10, centro + 5 + flotar], fill=(60, 34, 14, 255)
    )
    dibujo.rectangle(
        [53, centro - 5 + flotar, 61, centro + 5 + flotar], fill=(60, 34, 14, 255)
    )
    dibujo.line(
        [2, centro - 5 + flotar, 10, centro - 5 + flotar],
        fill=(226, 150, 52, 255),
        width=1,
    )
    dibujo.line(
        [53, centro - 5 + flotar, 61, centro - 5 + flotar],
        fill=(226, 150, 52, 255),
        width=1,
    )

    # Ojo con pupila desplazada.
    desplazamientos = ((2, 0), (0, 2), (-2, 0), (0, -2))
    dx, dy = desplazamientos[frame % 4]
    dibujo.ellipse(
        [centro - 11, centro - 11 + flotar, centro + 11, centro + 11 + flotar],
        fill=(24, 12, 6, 255),
    )
    dibujo.ellipse(
        [centro - 8, centro - 8 + flotar, centro + 8, centro + 8 + flotar],
        fill=(255, 242, 214, 255),
    )
    dibujo.ellipse(
        [
            centro - 4 + dx,
            centro - 4 + dy + flotar,
            centro + 4 + dx,
            centro + 4 + dy + flotar,
        ],
        fill=(84, 34, 8, 255),
    )
    dibujo.ellipse(
        [
            centro - 2 + dx,
            centro - 3 + dy + flotar,
            centro + 1 + dx,
            centro + dy + flotar,
        ],
        fill=(255, 255, 255, 255),
    )

    # Antena.
    dibujo.line(
        [centro, centro - 25 + flotar, centro, centro - 31 + flotar],
        fill=(60, 34, 14, 255),
        width=2,
    )
    brillo = (255, 90, 90, 255) if frame % 2 else (255, 210, 120, 255)
    dibujo.rectangle(
        [centro - 1, centro - 33 + flotar, centro + 1, centro - 31 + flotar],
        fill=brillo,
    )
    return imagen


def boss(frame, total=6):
    lado = 192
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    centro = lado // 2
    giro = frame * (math.tau / total)

    dibujo.ellipse([10, 10, lado - 10, lado - 10], fill=(120, 16, 60, 34))
    dibujo.ellipse([24, 24, lado - 24, lado - 24], fill=(150, 20, 70, 40))

    # Anillos partidos.
    for indice, radio in enumerate((82, 68, 54)):
        color = ((255, 82, 148, 210), (255, 140, 180, 170), (90, 220, 235, 150))[indice]
        inicio = giro * (1 if indice % 2 == 0 else -1) + indice * 0.7
        for tramo in range(3):
            a0 = inicio + tramo * (math.tau / 3)
            a1 = a0 + math.tau / 3 - 0.45
            dibujo.arc(
                [centro - radio, centro - radio, centro + radio, centro + radio],
                math.degrees(a0),
                math.degrees(a1),
                fill=color,
                width=4,
            )

    # Bits de datos.
    for i in range(8):
        angulo = -giro * 1.4 + math.tau * i / 8
        x = centro + math.cos(angulo) * 76
        y = centro + math.sin(angulo) * 76
        dibujo.rectangle([x - 3, y - 3, x + 3, y + 3], fill=(70, 230, 245, 190))

    # Núcleo.
    dibujo.ellipse(
        [centro - 46, centro - 46, centro + 46, centro + 46], fill=(18, 4, 14, 240)
    )
    dibujo.ellipse(
        [centro - 38, centro - 38, centro + 38, centro + 38], fill=(206, 24, 88, 255)
    )
    dibujo.ellipse(
        [centro - 26, centro - 26, centro + 26, centro + 26], fill=(70, 8, 32, 255)
    )
    pupila_x = centro + int(math.cos(giro) * 9)
    pupila_y = centro + int(math.sin(giro) * 7)
    dibujo.ellipse(
        [pupila_x - 10, pupila_y - 10, pupila_x + 10, pupila_y + 10],
        fill=(255, 246, 236, 255),
    )
    dibujo.ellipse(
        [pupila_x - 5, pupila_y - 5, pupila_x + 5, pupila_y + 5],
        fill=(224, 20, 76, 255),
    )
    dibujo.ellipse(
        [pupila_x + 1, pupila_y - 4, pupila_x + 4, pupila_y - 1],
        fill=(255, 255, 255, 255),
    )
    return imagen


def jefe_tareas(frame):
    lado = 160
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    flotar = (0, 2, 0, -2)[frame % 4]
    cx = 80

    # Cables sueltos detrás.
    for i in range(3):
        y0 = 96 + i * 12
        dibujo.line(
            [(20, y0), (8, y0 + 18), (14, y0 + 30), (4, y0 + 44)],
            fill=(34, 30, 28, 255),
            width=3,
        )
        dibujo.line(
            [(140, y0), (152, y0 + 18), (146, y0 + 30), (156, y0 + 44)],
            fill=(34, 30, 28, 255),
            width=3,
        )

    # Carrito con ruedas.
    dibujo.rectangle([28, 128 + flotar, 132, 150 + flotar], fill=(48, 44, 42, 255))
    dibujo.rectangle([28, 128 + flotar, 132, 132 + flotar], fill=(72, 66, 60, 255))
    for x in (46, 96):
        dibujo.ellipse(
            [x - 7, 146 + flotar, x + 7, 158 + flotar], fill=(18, 16, 16, 255)
        )
        dibujo.ellipse(
            [x - 3, 150 + flotar, x + 3, 156 + flotar], fill=(90, 84, 78, 255)
        )

    # Cuerpo de impresora.
    poligono(
        dibujo,
        [
            (34, 90 + flotar),
            (126, 90 + flotar),
            (126, 130 + flotar),
            (34, 130 + flotar),
        ],
        (96, 90, 80, 255),
        OSCURO,
        3,
    )
    dibujo.rectangle([42, 96 + flotar, 104, 104 + flotar], fill=(28, 26, 24, 255))
    papel = 116 + (frame % 3) * 4
    dibujo.rectangle([50, 104 + flotar, 96, papel + flotar], fill=(214, 210, 196, 255))
    dibujo.line(
        [54, 110 + flotar, 92, 110 + flotar], fill=(120, 140, 120, 255), width=1
    )
    for i in range(3):
        dibujo.ellipse(
            [110, 100 + i * 10 + flotar, 116, 106 + i * 10 + flotar],
            fill=(40, 36, 34, 255),
        )
    dibujo.rectangle([110, 100 + flotar, 116, 102 + flotar], fill=(90, 210, 120, 255))
    dibujo.rectangle([110, 110 + flotar, 116, 112 + flotar], fill=(230, 180, 70, 255))
    dibujo.rectangle([110, 120 + flotar, 116, 122 + flotar], fill=(220, 70, 70, 255))

    # Monitor-cabeza.
    poligono(
        dibujo,
        [(40, 22 + flotar), (120, 22 + flotar), (120, 92 + flotar), (40, 92 + flotar)],
        (74, 70, 64, 255),
        OSCURO,
        4,
    )
    dibujo.rectangle([48, 30 + flotar, 112, 84 + flotar], fill=(10, 34, 26, 255))
    for linea in range(0, 54, 3):
        dibujo.line(
            [48, 30 + linea + flotar, 112, 30 + linea + flotar],
            fill=(24, 66, 48, 255),
            width=1,
        )
    # Ojos enojados.
    for lado_ojo in (-1, 1):
        ox = cx + lado_ojo * 18
        dibujo.polygon(
            [
                (ox - 9, 46 + flotar),
                (ox + 9, 42 + flotar),
                (ox + 9, 54 + flotar),
                (ox - 9, 58 + flotar),
            ],
            fill=(235, 240, 225, 255),
        )
        pupila = 2 if frame % 2 else -2
        dibujo.ellipse(
            [ox + pupila - 3, 47 + flotar, ox + pupila + 3, 53 + flotar],
            fill=(210, 30, 60, 255),
        )
    dibujo.line(
        [cx - 12, 66 + flotar, cx + 12, 72 + flotar], fill=(180, 60, 60, 255), width=3
    )

    # Antena con luz de aviso.
    dibujo.line([cx, 22 + flotar, cx, 8 + flotar], fill=(60, 54, 50, 255), width=3)
    luz = (255, 70, 70, 255) if frame % 2 else (255, 180, 90, 255)
    dibujo.ellipse([cx - 4, 2 + flotar, cx + 4, 10 + flotar], fill=luz)

    # Brazos de cable con enchufe.
    for lado_brazo in (-1, 1):
        x0 = 38 if lado_brazo < 0 else 122
        x1 = 10 if lado_brazo < 0 else 150
        dibujo.line(
            [(x0, 76 + flotar), (x1, 86 + flotar), (x1, 106 + flotar)],
            fill=(30, 26, 24, 255),
            width=4,
        )
        dibujo.rectangle(
            [x1 - 4, 104 + flotar, x1 + 4, 114 + flotar], fill=(120, 92, 40, 255)
        )
        dibujo.rectangle(
            [x1 - 1, 114 + flotar, x1 + 1, 120 + flotar], fill=(200, 180, 120, 255)
        )
    return imagen


def jefe_firewall(frame):
    ancho, alto = 96, 240
    imagen = lienzo(ancho, alto)
    dibujo = ImageDraw.Draw(imagen)
    rng = random.Random(41 + frame)

    dibujo.rectangle([8, 10, ancho - 8, alto - 6], fill=(38, 12, 20, 255))

    # Ladrillos de estática.
    for fila, y in enumerate(range(10, alto - 8, 12)):
        desplazamiento = 0 if fila % 2 == 0 else 8
        for x in range(6 - desplazamiento, ancho - 6, 16):
            color = rng.choice(
                [(58, 18, 30, 255), (48, 14, 24, 255), (70, 22, 34, 255)]
            )
            dibujo.rectangle([x, y, x + 14, y + 10], fill=color)
            dibujo.line([x, y + 10, x + 14, y + 10], fill=(20, 6, 12, 255), width=1)

    # Grietas de fuego.
    for _ in range(9):
        x = rng.randrange(10, ancho - 12)
        y = rng.randrange(16, alto - 30)
        largo = rng.randrange(8, 26)
        dibujo.line(
            [(x, y), (x + rng.randrange(-4, 5), y + largo)],
            fill=(255, rng.randrange(90, 160), 40, 210),
            width=2,
        )

    # Llamas en el borde superior.
    for i in range(0, ancho - 8, 8):
        alto_llama = 10 + (i * 7 + frame * 5) % 18
        dibujo.polygon(
            [(i + 8, 14), (i + 12, 14 - alto_llama), (i + 16, 14)],
            fill=(255, 120 + (i % 3) * 30, 40, 220),
        )

    # Ojo central.
    cx, cy = ancho // 2, 118
    dibujo.ellipse([cx - 22, cy - 16, cx + 22, cy + 16], fill=(18, 4, 8, 255))
    dibujo.ellipse([cx - 17, cy - 11, cx + 17, cy + 11], fill=(255, 226, 200, 255))
    mira = (2, 1, -1, 2)[frame % 4]
    dibujo.ellipse(
        [cx - 6 + mira, cy - 6, cx + 6 + mira, cy + 6], fill=(220, 30, 60, 255)
    )
    dibujo.ellipse(
        [cx - 2 + mira, cy - 4, cx + 2 + mira, cy - 1], fill=(255, 255, 255, 255)
    )

    # Bandas de glitch cian.
    for _ in range(4):
        y = rng.randrange(20, alto - 20)
        x = rng.randrange(6, 40)
        dibujo.rectangle(
            [x, y, x + rng.randrange(20, 50), y + 2], fill=(70, 230, 245, 190)
        )

    # Ruido de estática.
    for _ in range(60):
        x = rng.randrange(8, ancho - 8)
        y = rng.randrange(12, alto - 8)
        dibujo.point(
            (x, y),
            fill=rng.choice(
                [(255, 240, 220, 120), (255, 100, 80, 120), (30, 10, 16, 160)]
            ),
        )
    return imagen


# --------------------------------------------------------------------------- #
# Objetos
# --------------------------------------------------------------------------- #


def portal(frame, total=6):
    lado = 96
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    centro = lado // 2
    giro = frame * (math.tau / total)

    dibujo.ellipse([6, 6, lado - 6, lado - 6], fill=(40, 210, 240, 22))
    dibujo.ellipse([18, 18, lado - 18, lado - 18], fill=(40, 210, 240, 26))

    for indice, radio in enumerate((38, 29, 20)):
        color = ((70, 230, 250, 230), (170, 248, 255, 210), (255, 255, 255, 190))[
            indice
        ]
        inicio = giro * (1 if indice % 2 == 0 else -1)
        for tramo in range(3):
            a0 = inicio + tramo * (math.tau / 3)
            a1 = a0 + math.tau / 3 - 0.5
            dibujo.arc(
                [centro - radio, centro - radio, centro + radio, centro + radio],
                math.degrees(a0),
                math.degrees(a1),
                fill=color,
                width=3,
            )

    dibujo.ellipse(
        [centro - 9, centro - 9, centro + 9, centro + 9], fill=(30, 150, 190, 170)
    )
    dibujo.ellipse(
        [centro - 4, centro - 4, centro + 4, centro + 4], fill=(255, 255, 255, 230)
    )
    return imagen


def pickup(frame):
    lado = 32
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    centro = lado // 2
    mitad = (8, 6, 2, 6)[frame % 4]

    dibujo.ellipse([3, 3, lado - 3, lado - 3], fill=(50, 220, 250, 26))
    puntos = [
        (centro, centro - 11),
        (centro + mitad, centro),
        (centro, centro + 11),
        (centro - mitad, centro),
    ]
    poligono(dibujo, puntos, (44, 214, 240, 255), (12, 40, 56, 255), 2)
    if mitad > 3:
        dibujo.rectangle(
            [centro - 1, centro - 4, centro + 1, centro + 4], fill=(230, 255, 255, 255)
        )
    return imagen


def bala_jugador(frame):
    lado = 16
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    alfa = 120 if frame % 2 else 190
    dibujo.line([1, 8, 9, 8], fill=(60, 220, 250, alfa), width=3)
    dibujo.ellipse([8, 4, 15, 11], fill=(40, 150, 190, 200))
    dibujo.ellipse([9, 5, 14, 10], fill=(120, 240, 255, 255))
    dibujo.ellipse([11, 7, 14, 9], fill=(255, 255, 255, 255))
    return imagen


def bala_enemiga(frame):
    lado = 16
    imagen = lienzo(lado, lado)
    dibujo = ImageDraw.Draw(imagen)
    pulso = 1 if frame % 2 else 0
    dibujo.ellipse(
        [1 - pulso, 1 - pulso, 15 + pulso, 15 + pulso], fill=(255, 40, 80, 40)
    )
    dibujo.ellipse([3, 3, 13, 13], fill=(120, 10, 30, 255))
    dibujo.ellipse([4, 4, 12, 12], fill=(255, 60, 90, 255))
    dibujo.ellipse([6, 6, 10, 10], fill=(255, 210, 220, 255))
    return imagen


# --------------------------------------------------------------------------- #
# Escenarios
# --------------------------------------------------------------------------- #


def oscurecer(imagen, factor):
    """Baja el brillo del fondo para que las siluetas del juego se lean."""
    rojo, verde, azul, alfa = imagen.split()
    bajar = lambda v: int(v * factor)
    return Image.merge(
        "RGBA", (rojo.point(bajar), verde.point(bajar), azul.point(bajar), alfa)
    )


def fondo_mundo_1():
    ancho, alto = 1152, 648
    imagen = degradado(ancho, alto, (9, 14, 21), (16, 26, 35))
    dibujo = ImageDraw.Draw(imagen)
    tenue = lienzo(ancho, alto)
    td = ImageDraw.Draw(tenue)
    rng = random.Random(11)

    # Techo con luces fluorescentes.
    dibujo.rectangle([0, 0, ancho, 54], fill=(12, 19, 27, 255))
    for x in range(80, ancho, 210):
        dibujo.rectangle([x, 16, x + 96, 24], fill=(26, 40, 50, 255))
        td.rectangle([x + 4, 24, x + 92, 28], fill=(58, 122, 88, 70))
        td.rectangle([x + 20, 24, x + 76, 26], fill=(120, 220, 160, 90))

    # Cubículos y monitores al fondo.
    for x in range(-20, ancho, 150):
        alto_mueble = rng.randrange(120, 190)
        dibujo.rectangle([x, alto - alto_mueble, x + 130, alto], fill=(13, 20, 27, 255))
        dibujo.rectangle(
            [x + 6, alto - alto_mueble + 6, x + 124, alto - 6], fill=(16, 24, 33, 255)
        )
        monitor_y = alto - alto_mueble + 26
        dibujo.rectangle(
            [x + 30, monitor_y, x + 100, monitor_y + 54], fill=(18, 28, 36, 255)
        )
        dibujo.rectangle(
            [x + 34, monitor_y + 4, x + 96, monitor_y + 50], fill=(22, 58, 44, 255)
        )
        for linea in range(4):
            td.rectangle(
                [
                    x + 40,
                    monitor_y + 12 + linea * 8,
                    x + 40 + rng.randrange(20, 50),
                    monitor_y + 14 + linea * 8,
                ],
                fill=(70, 180, 118, 130),
            )
        dibujo.rectangle(
            [x + 58, monitor_y + 54, x + 72, monitor_y + 60], fill=(10, 16, 22, 255)
        )

    # Separadores de tela.
    for x in range(60, ancho, 300):
        dibujo.rectangle([x, 360, x + 220, 470], fill=(19, 28, 38, 255))
        dibujo.rectangle([x, 360, x + 220, 368], fill=(28, 40, 52, 255))
        for y in range(380, 470, 24):
            dibujo.line([x + 8, y, x + 212, y], fill=(15, 22, 30, 255), width=2)

    # Líneas de glitch verdes y suciedad.
    for _ in range(26):
        x = rng.randrange(0, ancho - 160)
        y = rng.randrange(70, alto - 40)
        largo = rng.randrange(30, 150)
        td.rectangle(
            [x, y, x + largo, y + rng.choice([1, 1, 2])],
            fill=(80, 200, 130, rng.randrange(30, 80)),
        )
    ruido(td, (0, 0, ancho, alto), [(120, 200, 160, 40), (30, 50, 60, 40)], 900, 5)

    # Scanlines.
    for y in range(0, alto, 3):
        td.line([0, y, ancho, y], fill=(0, 0, 0, 26))
    imagen.alpha_composite(tenue)
    return oscurecer(imagen, 0.78)


def fondo_mundo_2():
    ancho, alto = 1152, 648
    imagen = degradado(ancho, alto, (4, 10, 17), (8, 28, 40))
    dibujo = ImageDraw.Draw(imagen)
    tenue = lienzo(ancho, alto)
    td = ImageDraw.Draw(tenue)
    rng = random.Random(22)

    # Racks de servidores.
    for x in range(-10, ancho, 128):
        altura = rng.randrange(230, 330)
        y0 = alto - altura
        dibujo.rectangle([x, y0, x + 104, alto], fill=(8, 18, 28, 255))
        dibujo.rectangle([x + 4, y0 + 4, x + 100, alto - 4], fill=(10, 24, 36, 255))
        for fila in range(y0 + 14, alto - 10, 18):
            dibujo.rectangle([x + 10, fila, x + 94, fila + 10], fill=(12, 30, 44, 255))
            for led in range(3):
                color = (
                    (40, 200, 230, 200) if rng.random() > 0.3 else (255, 90, 120, 190)
                )
                td.rectangle(
                    [x + 18 + led * 10, fila + 4, x + 21 + led * 10, fila + 7],
                    fill=color,
                )

    # Cables gruesos con brillo cian.
    for _ in range(12):
        x0 = rng.randrange(0, ancho)
        y0 = rng.randrange(40, 300)
        puntos = []
        for paso in range(0, 101, 5):
            t = paso / 100
            x = x0 + t * rng.randrange(120, 420)
            y = y0 + math.sin(t * math.pi * 2) * rng.randrange(30, 90)
            puntos.append((x, y))
        dibujo.line(puntos, fill=(6, 16, 24, 255), width=9, joint="curve")
        dibujo.line(puntos, fill=(16, 84, 106, 255), width=4, joint="curve")
        td.line(puntos, fill=(60, 210, 240, 110), width=1, joint="curve")

    # Lluvia de código.
    for columna in range(0, ancho, 26):
        x = columna + rng.randrange(0, 8)
        y = rng.randrange(0, 260)
        for _ in range(rng.randrange(3, 9)):
            if rng.random() > 0.55:
                td.rectangle(
                    [x, y, x + 2, y + rng.randrange(4, 14)],
                    fill=(70, 220, 245, rng.randrange(60, 150)),
                )
            y += rng.randrange(14, 30)

    # Halos de luz.
    for x in (180, 570, 960):
        td.ellipse([x - 120, 140, x + 120, 420], fill=(30, 140, 175, 24))
    ruido(td, (0, 0, ancho, alto), [(80, 220, 250, 45), (20, 60, 80, 45)], 800, 7)
    for y in range(0, alto, 3):
        td.line([0, y, ancho, y], fill=(0, 0, 0, 28))
    imagen.alpha_composite(tenue)
    return oscurecer(imagen, 0.35)


def fondo_mundo_3():
    ancho, alto = 1152, 648
    imagen = degradado(ancho, alto, (15, 6, 16), (40, 14, 32))
    tenue = lienzo(ancho, alto)
    dibujo = ImageDraw.Draw(tenue)
    rng = random.Random(33)

    # Geometría rota.
    for _ in range(18):
        cx = rng.randrange(0, ancho)
        cy = rng.randrange(20, alto - 60)
        lado = rng.randrange(50, 210)
        puntos = [
            (cx + rng.randrange(-lado, lado), cy + rng.randrange(-lado, lado)),
            (cx + rng.randrange(-lado, lado), cy + rng.randrange(-lado, lado)),
            (cx + rng.randrange(-lado, lado), cy + rng.randrange(-lado, lado)),
        ]
        color = rng.choice([(255, 70, 140, 40), (120, 40, 120, 45), (80, 220, 235, 30)])
        dibujo.polygon(puntos, outline=color, fill=None)

    # Grandes anillos de wireframe.
    for cx, cy, radio in ((260, 300, 150), (880, 260, 190)):
        for i in range(3):
            r = radio - i * 26
            dibujo.arc(
                [cx - r, cy - r, cx + r, cy + r],
                i * 40,
                i * 40 + 250,
                fill=(255, 90, 160, 55),
                width=2,
            )

    # Franjas de glitch y bloques faltantes.
    for _ in range(40):
        x = rng.randrange(0, ancho - 200)
        y = rng.randrange(0, alto)
        dibujo.rectangle(
            [x, y, x + rng.randrange(40, 200), y + rng.choice([1, 2, 3, 6])],
            fill=rng.choice([(255, 70, 140, 60), (80, 230, 240, 40), (12, 4, 14, 120)]),
        )
    for _ in range(22):
        x = rng.randrange(0, ancho)
        y = rng.randrange(0, alto)
        dibujo.rectangle(
            [x, y, x + rng.randrange(16, 70), y + rng.randrange(10, 50)],
            fill=(10, 3, 12, 140),
        )

    # Píxeles corruptos.
    ruido(
        dibujo,
        (0, 0, ancho, alto),
        [(255, 90, 160, 110), (255, 255, 255, 80), (80, 230, 240, 90)],
        1500,
        13,
    )
    for y in range(0, alto, 3):
        dibujo.line([0, y, ancho, y], fill=(0, 0, 0, 26))
    imagen.alpha_composite(tenue)
    return oscurecer(imagen, 0.8)


def panel_mundo(numero):
    base = {
        1: (
            (27, 36, 48, 255),
            (22, 30, 40, 255),
            (14, 20, 28, 255),
            (90, 200, 130, 255),
        ),
        2: (
            (16, 32, 44, 255),
            (12, 26, 38, 255),
            (7, 16, 24, 255),
            (60, 210, 240, 255),
        ),
        3: (
            (42, 18, 42, 255),
            (34, 14, 36, 255),
            (20, 8, 22, 255),
            (255, 82, 148, 255),
        ),
    }[numero]
    relleno, panel, junta, acento = base

    cuerpo = lienzo(32, 32)
    dibujo = ImageDraw.Draw(cuerpo)
    dibujo.rectangle([0, 0, 31, 31], fill=relleno)
    dibujo.rectangle([2, 2, 29, 29], fill=panel)
    dibujo.line([0, 30, 31, 30], fill=junta, width=2)
    dibujo.line([30, 0, 30, 31], fill=junta, width=2)
    for x, y in ((4, 4), (26, 4), (4, 26), (26, 26)):
        dibujo.rectangle([x, y, x + 1, y + 1], fill=acento)
    if numero == 2:
        dibujo.line([4, 16, 12, 16], fill=(30, 110, 135, 255), width=1)
        dibujo.line([12, 16, 12, 22], fill=(30, 110, 135, 255), width=1)
        dibujo.rectangle([20, 10, 21, 11], fill=acento)
    elif numero == 3:
        dibujo.line([6, 24, 12, 18, 18, 23], fill=(90, 30, 80, 255), width=1)
        dibujo.point((24, 8), fill=acento)
    else:
        dibujo.point((16, 8), fill=(40, 80, 60, 255))
    dither(dibujo, (3, 3, 29, 29), junta[:3] + (255,), 4)

    tapa = lienzo(32, 6)
    td = ImageDraw.Draw(tapa)
    td.rectangle([0, 0, 31, 5], fill=junta)
    td.line([0, 0, 31, 0], fill=acento, width=1)
    td.line(
        [0, 1, 31, 1],
        fill=tuple(min(255, c + 40) for c in acento[:3]) + (255,),
        width=1,
    )
    td.line([0, 2, 31, 2], fill=acento, width=1)
    return cuerpo, tapa


def trampa_acido(frame):
    ancho, alto = 32, 16
    imagen = lienzo(ancho, alto)
    dibujo = ImageDraw.Draw(imagen)
    rng = random.Random(7)
    dibujo.rectangle([0, 3, ancho - 1, alto - 1], fill=(26, 150, 125, 235))
    dibujo.rectangle([0, 3, ancho - 1, 5], fill=(90, 230, 195, 245))
    dibujo.line([0, 3, ancho - 1, 3], fill=(190, 255, 230, 240), width=1)
    for i in range(5):
        x = (i * 7 + frame * 3) % ancho
        y = 7 + (i * 3 + frame) % 7
        dibujo.ellipse([x - 1, y - 1, x + 1, y + 1], fill=(120, 240, 210, 170))
    for _ in range(10):
        dibujo.point(
            (rng.randrange(0, ancho), rng.randrange(6, alto)), fill=(100, 220, 190, 120)
        )
    return imagen


def trampa_corrupcion(frame):
    ancho, alto = 32, 16
    imagen = lienzo(ancho, alto)
    dibujo = ImageDraw.Draw(imagen)
    rng = random.Random(9)
    dibujo.rectangle([0, 4, ancho - 1, alto - 1], fill=(78, 10, 44, 235))
    for i in range(6):
        x = (i * 6 + frame * 2) % ancho
        altura = rng.randrange(2, 7)
        dibujo.polygon(
            [(x, 4), (x + 3, 4 - altura), (x + 6, 4)], fill=(230, 40, 100, 220)
        )
    for _ in range(14):
        x = rng.randrange(0, ancho)
        y = rng.randrange(4, alto)
        dibujo.point(
            (x, y), fill=rng.choice([(255, 90, 160, 180), (80, 230, 240, 150)])
        )
    dibujo.line([0, 4, ancho - 1, 4], fill=(255, 120, 170, 210), width=1)
    return imagen


# --------------------------------------------------------------------------- #
# Montaje
# --------------------------------------------------------------------------- #


def main():
    os.makedirs(SPRITES, exist_ok=True)
    os.makedirs(MUNDOS, exist_ok=True)

    frames = {
        "virus": [(("idle", 8.0, True, [virus(i) for i in range(4)]))],
        "centinela": [(("idle", 7.0, True, [centinela(i) for i in range(4)]))],
        "boss": [(("idle", 8.0, True, [boss(i) for i in range(6)]))],
        "jefe_tareas": [(("idle", 6.0, True, [jefe_tareas(i) for i in range(4)]))],
        "jefe_firewall": [(("idle", 8.0, True, [jefe_firewall(i) for i in range(4)]))],
        "portal": [(("idle", 10.0, True, [portal(i) for i in range(6)]))],
        "pickup": [(("idle", 8.0, True, [pickup(i) for i in range(4)]))],
        "bala_jugador": [(("fly", 12.0, True, [bala_jugador(i) for i in range(2)]))],
        "bala_enemiga": [(("fly", 10.0, True, [bala_enemiga(i) for i in range(2)]))],
        "trampa_acido": [(("idle", 6.0, True, [trampa_acido(i) for i in range(4)]))],
        "trampa_corrupcion": [
            (("idle", 6.0, True, [trampa_corrupcion(i) for i in range(4)]))
        ],
    }
    for nombre, animaciones in frames.items():
        guardar_frames(os.path.join(SPRITES, nombre), animaciones)

    for numero in (1, 2, 3):
        cuerpo, tapa = panel_mundo(numero)
        cuerpo.save(os.path.join(MUNDOS, "platform_%d_body.png" % numero))
        tapa.save(os.path.join(MUNDOS, "platform_%d_top.png" % numero))

    for numero, funcion in ((1, fondo_mundo_1), (2, fondo_mundo_2), (3, fondo_mundo_3)):
        imagen = funcion()
        imagen.save(os.path.join(MUNDOS, "world_%d_bg.png" % numero))

    print("arte generado en", ARTE)


if __name__ == "__main__":
    main()
