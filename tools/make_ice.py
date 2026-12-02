"""Dibuja las texturas de hielo de la barra de escudos (Barrera de hielo).

- ice_bar.tga (256x32): hielo que se repite a lo ancho sin que se note la costura: facetas de cristal
  con sus aristas brillantes, unas grietas finas y escarcha en los bordes de arriba y de abajo.
- ice_shine.tga (64x32): una franja de luz en diagonal, suave, que recorre la barra de vez en cuando.

Todo en blanco: el color lo pone el juego (SetVertexColor) y la transparencia es la intensidad.
Uso: python -I make_ice.py <carpeta media del addon>
Necesita: pip install pillow
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

W, H = 256, 32
SS = 4  # se dibuja grande y se reduce para suavizar bordes


def tiled(draw_fn, w, h):
    """Dibuja tres veces seguidas a lo ancho y se queda con la del medio: así se repite sin costura."""
    big = Image.new("L", (w * 3 * SS, h * SS), 0)
    draw_fn(big)
    return big.crop((w * SS, 0, w * 2 * SS, h * SS)).resize((w, h), Image.LANCZOS)


def facets(rng):
    # Puntos repartidos y repetidos en las tres copias: las facetas encajan de un lado al otro
    base = [(rng.uniform(0, W), rng.uniform(-4, H + 4)) for _ in range(22)]
    pts = [(x + k * W, y) for k in range(3) for x, y in base]

    def draw(img):
        px = img.load()
        bw, bh = img.size
        for y in range(0, bh, 2):
            for x in range(0, bw, 2):
                fx, fy = x / SS, y / SS
                d = sorted((fx - px_) ** 2 + (fy - py_) ** 2 for px_, py_ in pts)[:2]
                edge = math.sqrt(d[1]) - math.sqrt(d[0])  # cerca de 0 en la arista entre dos facetas
                v = 0
                if edge < 1.1:
                    v = int(200 * (1 - edge / 1.1))
                else:
                    v = int(26 + 20 * (math.sin(fx * 0.7 + fy * 1.3) * 0.5 + 0.5))  # el cuerpo, apenas
                for dy in (0, 1):
                    for dx in (0, 1):
                        if x + dx < bw and y + dy < bh:
                            px[x + dx, y + dy] = v
    return tiled(draw, W, H)


def cracks(rng):
    lines = []
    for _ in range(5):
        x, y = rng.uniform(0, W), rng.uniform(4, H - 4)
        ang = rng.uniform(-0.6, 0.6) + (math.pi if rng.random() < 0.5 else 0)
        seg = [(x, y)]
        for _ in range(rng.randint(3, 6)):
            ang += rng.uniform(-0.7, 0.7)
            step = rng.uniform(5, 14)
            x, y = x + math.cos(ang) * step, max(1, min(H - 1, y + math.sin(ang) * step * 0.5))
            seg.append((x, y))
        lines.append(seg)

    def draw(img):
        d = ImageDraw.Draw(img)
        for k in range(3):
            for seg in lines:
                d.line([((x + k * W) * SS, y * SS) for x, y in seg], fill=150, width=SS)
    return tiled(draw, W, H)


def frost_edges(rng):
    spikes = [(rng.uniform(0, W), rng.uniform(2, 6), rng.choice((0, 1))) for _ in range(60)]

    def draw(img):
        d = ImageDraw.Draw(img)
        for k in range(3):
            for x, length, bottom in spikes:
                x0 = (x + k * W) * SS
                y0 = (H if bottom else 0) * SS
                tip = (H - length if bottom else length) * SS
                d.polygon([(x0 - 1.5 * SS, y0), (x0 + 1.5 * SS, y0), (x0 + rng.uniform(-1, 1) * SS, tip)], fill=120)
        # Una línea fina de luz arriba: el canto del hielo
        d.rectangle((0, 0, img.size[0], SS), fill=255)
    return tiled(draw, W, H).filter(ImageFilter.GaussianBlur(0.4))


def to_tga(alpha, path):
    img = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
    img.putalpha(alpha)
    img.save(path)


def shine():
    w, h = 64, 32
    img = Image.new("L", (w * SS, h * SS), 0)
    d = ImageDraw.Draw(img)
    # Una franja inclinada, más fuerte en el centro
    for i in range(w * SS):
        t = abs(i - w * SS / 2) / (w * SS / 2)
        v = int(255 * max(0, 1 - t) ** 2)
        d.line([(i - h * SS * 0.5, h * SS), (i + h * SS * 0.5, 0)], fill=v, width=2)
    return img.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1))


def main(out):
    out = Path(out)
    rng = random.Random(11426)  # Barrera de hielo
    bar = ImageChops.lighter(ImageChops.lighter(facets(rng), cracks(rng)), frost_edges(rng))
    to_tga(bar, out / "ice_bar.tga")
    to_tga(shine(), out / "ice_shine.tga")
    print("ice_bar.tga, ice_shine.tga ->", out)


if __name__ == "__main__":
    main(sys.argv[1])
