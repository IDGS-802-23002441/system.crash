#!/usr/bin/env python3
"""Arma art/player_clean con los frames recortados del personaje.

- Todas las animaciones salen de sprites_recortados/ (píxeles originales).
- Solo se recorta el bbox y se apoya el frame en el lienzo 384x320 con los pies
  en y=300, que es el pivote que espera la escena. No se redibuja ni se escala.
"""

import math
import os

from PIL import Image, ImageDraw

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ARTE = os.path.join(BASE, "art", "player_clean")
RECORTES = os.path.join(BASE, "sprites_recortados")

CANVAS = (384, 320)
PIES_Y = 300

# (carpeta origen, carpeta destino, nombre de animación, fps, loop, primer frame, último frame)
# 1_idle_agachado trae de pie -> bostezo -> agachado: se parte en dos animaciones.
FUENTES = [
    ("1_idle_agachado", "idle", "idle", 2.5, True, 1, 2),
    ("1_idle_agachado", "crouch_idle", "crouch_idle", 6.0, True, 6, 9),
    ("2_correr", "run", "run", 14.0, True, 1, 99),
    ("3_salto_aire", "jump", "jump", 10.0, True, 1, 99),
    ("4_diagonal_agachado_disparo", "shoot", "shoot", 10.0, True, 1, 3),
    ("4_diagonal_agachado_disparo", "shoot_crouch_diag", "shoot_crouch_diag",
     12.0, True, 4, 7),
    ("5_herido_muerte", "death", "death", 8.0, False, 1, 99),
]

# (carpeta, nombre de animación, fps, loop)
ANIMACIONES = [
    ("idle", "idle", 2.5, True),
    ("crouch_idle", "crouch_idle", 6.0, True),
    ("run", "run", 14.0, True),
    ("jump", "jump", 10.0, True),
    ("shoot_crouch_diag", "shoot_crouch_diag", 12.0, True),
    ("death", "death", 8.0, False),
    ("shoot", "shoot", 12.0, True),
    ("run_shoot", "run_shoot", 14.0, True),
    ("dash", "dash", 15.0, True),
    ("wall_slide", "wall_slide", 8.0, True),
    ("wall_jump", "wall_jump", 10.0, True),
]


def _luz(color):
    return 0.299 * color[0] + 0.587 * color[1] + 0.114 * color[2]


def limpiar_borde(imagen, pasadas=12):
    """Borra el halo blanco que dejó el recorte sobre fondo claro.

    Solo toca píxeles del borde exterior que sean claros, sin saturación y
    bastante más luminosos que su vecino opaco más oscuro. El contorno oscuro,
    la ropa y los brillos de color se conservan.
    """
    pixeles = imagen.load()
    ancho, alto = imagen.size
    for _ in range(pasadas):
        fuera = []
        for y in range(alto):
            for x in range(ancho):
                r, g, b, a = pixeles[x, y]
                if a == 0:
                    continue
                vecinos = []
                borde = False
                for dy in (-1, 0, 1):
                    for dx in (-1, 0, 1):
                        nx, ny = x + dx, y + dy
                        if not (0 <= nx < ancho and 0 <= ny < alto):
                            continue
                        color = pixeles[nx, ny]
                        if color[3] == 0:
                            borde = True
                        else:
                            vecinos.append(_luz(color))
                if not borde or not vecinos:
                    continue
                luz = _luz((r, g, b))
                saturacion = max(r, g, b) - min(r, g, b)
                if saturacion < 30 and luz > 110 and luz > min(vecinos) + 18:
                    fuera.append((x, y))
        if not fuera:
            break
        for x, y in fuera:
            pixeles[x, y] = (0, 0, 0, 0)
    return imagen


def a_lienzo(imagen):
    bbox = imagen.getbbox()
    if not bbox:
        return None
    imagen = limpiar_borde(imagen.crop(bbox))
    lienzo = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
    lienzo.alpha_composite(
        imagen, ((CANVAS[0] - imagen.width) // 2, PIES_Y - imagen.height)
    )
    return lienzo


def frames_de(carpeta, desde=1, hasta=99):
    origen = os.path.join(RECORTES, carpeta)
    orden = sorted(f for f in os.listdir(origen) if f.endswith(".png"))[
        desde - 1 : hasta
    ]
    return [
        a_lienzo(Image.open(os.path.join(origen, f)).convert("RGBA")) for f in orden
    ]


def escribir_tres():
    ids = {}
    for carpeta, _, _, _ in ANIMACIONES:
        destino = os.path.join(ARTE, carpeta)
        if not os.path.isdir(destino):
            continue
        for nombre in sorted(f for f in os.listdir(destino) if f.endswith(".png")):
            ids["res://art/player_clean/%s/%s" % (carpeta, nombre)] = "r%d" % (
                len(ids) + 1
            )

    lineas = [
        '[gd_resource type="SpriteFrames" load_steps=%d format=3]' % (len(ids) + 1),
        "",
    ]
    for ruta, identificador in ids.items():
        lineas.append(
            '[ext_resource type="Texture2D" path="%s" id="%s"]' % (ruta, identificador)
        )
    lineas += ["", "[resource]", "animations = ["]

    bloques = []
    for carpeta, nombre, fps, loop in ANIMACIONES:
        destino = os.path.join(ARTE, carpeta)
        if not os.path.isdir(destino):
            continue
        frames = sorted(f for f in os.listdir(destino) if f.endswith(".png"))
        cuerpo = ",\n".join(
            '{\n"duration": 1.0,\n"texture": ExtResource("%s")\n}'
            % ids["res://art/player_clean/%s/%s" % (carpeta, f)]
            for f in frames
        )
        bloques.append(
            '"frames": [\n%s\n],\n"loop": %s,\n"name": &"%s",\n"speed": %s'
            % (cuerpo, "true" if loop else "false", nombre, fps)
        )
    lineas.append(",\n".join("{\n" + b + "\n}" for b in bloques) + "]")
    with open(os.path.join(ARTE, "player_frames.tres"), "w") as f:
        f.write("\n".join(lineas) + "\n")


def _base(nombre, frame=1):
    return Image.open(os.path.join(ARTE, nombre, "frame_%02d.png" % frame)).convert(
        "RGBA"
    )


def _bbox_cian(imagen):
    pixeles = imagen.load()
    ancho, alto = imagen.size
    puntos = []
    for y in range(alto):
        for x in range(ancho):
            r, g, b, a = pixeles[x, y]
            if a > 0 and b > 170 and g > 140 and r < 130:
                puntos.append((x, y))
    if not puntos:
        return None
    xs = [p[0] for p in puntos]
    ys = [p[1] for p in puntos]
    return min(xs), min(ys), max(xs), max(ys)


def _destello(capa, x, y, radio):
    dibujo = ImageDraw.Draw(capa)
    dibujo.ellipse([x - radio - 5, y - radio - 5, x + radio + 5, y + radio + 5],
                   fill=(60, 210, 255, 60))
    for i in range(8):
        angulo = i * math.tau / 8.0
        largo = radio if i % 2 == 0 else radio // 2
        punta = (x + math.cos(angulo) * largo, y + math.sin(angulo) * largo)
        dibujo.line([(x, y), punta], fill=(90, 235, 255, 190), width=2)
    dibujo.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(240, 255, 255, 245))
    dibujo.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(255, 255, 255, 255))


def _disparo_corriendo():
    for i in range(1, 9):
        imagen = _base("run", i)
        capa = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        capa.alpha_composite(imagen)
        caja = _bbox_cian(imagen)
        if caja is not None and i % 2 == 1:
            x = caja[0] + 2
            y = (caja[1] + caja[3]) // 2
            _destello(capa, x, y, 12)
        _guardar("run_shoot", i, capa)


def generar_derivadas():
    # Dash: estelas horizontales hacia atrás.
    plantilla = _base("run", 2)
    for i, (corrimiento, largo) in enumerate(((24, 80), (14, 60), (6, 40)), 1):
        capa = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        for paso, alfa in ((corrimiento + 10, 55), (corrimiento, 90)):
            eco = plantilla.copy()
            eco.putalpha(eco.getchannel("A").point(lambda v, a=alfa: v * a // 255))
            capa.alpha_composite(eco, (-paso, 0))
        dibujo = ImageDraw.Draw(capa)
        for y in (128, 186, 238):
            dibujo.line(
                [(120 - largo // 2, y), (128, y)], fill=(90, 210, 255, 130), width=2
            )
        capa.alpha_composite(plantilla)
        _guardar("dash", i, capa)

    # Deslizamiento por pared: chispas en el lado de la pared.
    plantilla = _base("jump", 3)
    for i, desplazamiento in enumerate((6, 3), 1):
        capa = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        capa.alpha_composite(plantilla, (desplazamiento, 0))
        dibujo = ImageDraw.Draw(capa)
        for chispa in range(5):
            x = 268 + (chispa * 3 + i * 4) % 9
            y = 120 + chispa * 26 + (0 if i == 1 else 6)
            dibujo.line([(x, y), (x + 6, y + 5)], fill=(255, 224, 140, 200), width=2)
        dibujo.line([(276, 90), (276, 250)], fill=(120, 220, 255, 70), width=2)
        _guardar("wall_slide", i, capa)

    # Salto de pared: impulso con chispas hacia abajo.
    plantilla = _base("jump", 1)
    for i, desplazamiento in enumerate((-6, -3), 1):
        capa = Image.new("RGBA", CANVAS, (0, 0, 0, 0))
        capa.alpha_composite(plantilla, (desplazamiento, 0))
        dibujo = ImageDraw.Draw(capa)
        for chispa in range(4):
            x = 210 + chispa * 14
            y = 300 + (chispa * 7 + i * 3) % 12
            dibujo.line([(x, y), (x - 6, y + 10)], fill=(255, 220, 130, 190), width=2)
        _guardar("wall_jump", i, capa)


def _guardar(nombre, indice, imagen):
    destino = os.path.join(ARTE, nombre)
    os.makedirs(destino, exist_ok=True)
    imagen.save(os.path.join(destino, "frame_%02d.png" % indice))


def main():
    for origen, carpeta, _, _, _, desde, hasta in FUENTES:
        frames = [f for f in frames_de(origen, desde, hasta) if f]
        destino = os.path.join(ARTE, carpeta)
        os.makedirs(destino, exist_ok=True)
        for viejo in os.listdir(destino):
            if viejo.endswith(".png"):
                os.remove(os.path.join(destino, viejo))
        for i, frame in enumerate(frames, 1):
            frame.save(os.path.join(destino, "frame_%02d.png" % i))
        print("%s: %d frames (de %s)" % (carpeta, len(frames), origen))

    base = {carpeta for _, carpeta, _, _, _, _, _ in FUENTES}
    for carpeta, _, _, _ in ANIMACIONES:
        destino = os.path.join(ARTE, carpeta)
        if carpeta not in base and os.path.isdir(destino):
            for viejo in os.listdir(destino):
                if viejo.endswith(".png"):
                    os.remove(os.path.join(destino, viejo))

    generar_derivadas()
    _disparo_corriendo()
    escribir_tres()
    print("player_frames.tres regenerado")


if __name__ == "__main__":
    main()
