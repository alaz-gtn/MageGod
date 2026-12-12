"""Dibuja las texturas del proc de Clearcasting (Arcane Concentration) desde la 1.7.9: tres orbes
arcanos girando a tu alrededor a la altura de la cintura, con su estela.

- orbit_glow.tga y orbit_core.tga: 16 fotogramas (4x4 de 256x128) de tres orbes en una elipse vista un
  poco desde arriba, girando un tercio de vuelta: con tres orbes iguales, la vuelta empalma. Los de
  delante (abajo) más grandes y fuertes que los de detrás. El brillo lleva además la elipse, tenue.

Todo en blanco: el color lo pone el juego (SetVertexColor) y la transparencia es la intensidad.
Uso: python -I make_orbit.py <carpeta media del addon>
Necesita: pip install pillow
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

SS = 4  # se dibuja grande y se reduce para suavizar bordes
COLS, ROWS = 4, 4
FRAMES = COLS * ROWS
FW, FH = 256, 128  # un fotograma
RX, RY = 100, 30  # la elipse, en píxeles finales
ORBS = 3
TRAIL = 48  # puntos de la estela de cada orbe: muchos, para que se vea continua
TRAIL_ARC = 1.1  # lo largo de la estela, en radianes


def stretch(img, gain):
    return img.point(lambda v: min(255, int(v * gain)))


def white(alpha):
    img = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
    img.putalpha(alpha)
    return img


def spot(angle):
    """Un punto de la elipse (abajo es delante)"""
    return (FW / 2 + RX * math.cos(angle)) * SS, (FH / 2 + RY * math.sin(angle)) * SS


def depth(angle):
    """0.45 detrás, 1 delante"""
    return 0.45 + 0.55 * (1 + math.sin(angle)) / 2


def dot(d, x, y, r, power):
    d.ellipse((x - r, y - r, x + r, y + r), fill=int(255 * min(1.0, power)))


def orbs_layer(turn, scale, power=1.0, star=False):
    img = Image.new("L", (FW * SS, FH * SS), 0)
    d = ImageDraw.Draw(img)
    for i in range(ORBS):
        a = (turn + i) * math.tau / ORBS
        # La estela, de lo más viejo a lo más nuevo: cada vez más gruesa y fuerte
        for k in range(TRAIL, 0, -1):
            b = a - TRAIL_ARC * k / TRAIL
            x, y = spot(b)
            fade = (1 - k / TRAIL) ** 1.6
            dot(d, x, y, 2.2 * scale * SS * depth(b) * (0.35 + 0.65 * fade), power * fade * depth(b))
        x, y = spot(a)
        dep = depth(a)
        dot(d, x, y, 4.5 * scale * SS * dep, power * dep)
        if star:
            # Un destello de cuatro puntas sobre cada orbe
            length, width = 11 * SS * dep, max(1, round(0.9 * SS * dep))
            fill = int(255 * min(1.0, power * dep))
            d.line((x - length, y, x + length, y), fill=fill, width=width)
            d.line((x, y - length * 0.7, x, y + length * 0.7), fill=fill, width=width)
    return img


def path_layer():
    """La elipse por la que van, fina y tenue"""
    img = Image.new("L", (FW * SS, FH * SS), 0)
    d = ImageDraw.Draw(img)
    steps = 160
    for k in range(steps):
        a0, a1 = math.tau * k / steps, math.tau * (k + 1) / steps
        d.line((*spot(a0), *spot(a1)), fill=int(70 * depth(a0)), width=2 * SS)
    return img


def frame(turn, path):
    glow = ImageChops.add(stretch(orbs_layer(turn, 3.0).filter(ImageFilter.GaussianBlur(5 * SS)), 2.4),
                          stretch(orbs_layer(turn, 1.8).filter(ImageFilter.GaussianBlur(1.6 * SS)), 1.4))
    glow = ImageChops.add(glow, path)
    core = ImageChops.add(orbs_layer(turn, 1.0, star=True).filter(ImageFilter.GaussianBlur(0.35 * SS)),
                          orbs_layer(turn, 1.6, 0.45).filter(ImageFilter.GaussianBlur(0.9 * SS)))
    return [layer.resize((FW, FH), Image.LANCZOS) for layer in (glow, core)]


def sheets():
    path = path_layer().filter(ImageFilter.GaussianBlur(2 * SS))
    glow_sheet = Image.new("L", (FW * COLS, FH * ROWS), 0)
    core_sheet = Image.new("L", (FW * COLS, FH * ROWS), 0)
    for n in range(FRAMES):
        glow, core = frame(n / FRAMES, path)
        x, y = (n % COLS) * FW, (n // COLS) * FH
        glow_sheet.paste(glow, (x, y))
        core_sheet.paste(core, (x, y))
    return white(glow_sheet), white(core_sheet)


if __name__ == "__main__":
    media = Path(sys.argv[1])
    glow, core = sheets()
    glow.save(media / "orbit_glow.tga")
    core.save(media / "orbit_core.tga")
    print("orbit_glow, orbit_core")
