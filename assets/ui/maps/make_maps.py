"""Arma los PNG de los mapas con lo que capture.luau escribió en el registro de Studio.

Uso: python3 assets/ui/maps/make_maps.py [registro.log]  (sin registro: el último que tenga mapas)
"""
import glob
import math
import os
import re
import sys

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
WATER = (70, 132, 165)
VOID = (38, 62, 84)
# Las mallas con textura llegan grises o blancas: color de los objetos de cada zona.
PROPS = {"Shadowwood": (44, 92, 56), "RedSands": (150, 88, 58), "City": (176, 104, 78)}
BASEPLATE = (99, 95, 98)  # suelo del place, escondido bajo el mar de la ciudad
ROW = re.compile(r"MAPROW (\w+) (\d+) (\d+) ([0-9a-f]+)")
END = re.compile(r"MAPEND (\w+) (\d+)\s*$")


def find_log():
    logs = glob.glob(os.path.expanduser("~/Library/Logs/Roblox/*.log"))
    for path in sorted(logs, key=os.path.getmtime, reverse=True):
        with open(path, errors="ignore") as f:
            if any(END.search(line) for line in f):
                return path
    sys.exit("No hay mapas en los registros de Studio: correr capture.luau en Play")


rows, sizes = {}, {}
with open(sys.argv[1] if len(sys.argv) > 1 else find_log(), errors="ignore") as f:
    for line in f:
        if m := ROW.search(line):
            rows.setdefault(m[1], {}).setdefault(int(m[2]), {})[int(m[3])] = m[4]
        elif m := END.search(line):
            sizes[m[1]] = int(m[2])

for zone, size in sizes.items():
    data = [[None] * size for _ in range(size)]
    for y in range(size):
        text = "".join(rows[zone][y][k] for k in sorted(rows[zone][y]))
        assert len(text) == size * 10, f"{zone}: fila {y} incompleta"
        for x in range(size):
            p = text[x * 10 : x * 10 + 10]
            color = tuple(int(p[i : i + 2], 16) for i in (0, 2, 4))
            data[y][x] = (color, int(p[6:9], 16) / 10, int(p[9]))
    image = Image.new("RGB", (size, size))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            color, height, kind = data[y][x]
            if kind in (1, 3):
                pixels[x, y] = WATER if kind == 1 else VOID
                continue
            if kind == 2 and max(abs(a - b) for a, b in zip(color, BASEPLATE)) < 4:
                pixels[x, y] = WATER
                continue
            if kind == 2 and min(color) > 120 and max(color) - min(color) < 14:
                color = PROPS.get(zone, color)
            # Luz desde el noroeste según la pendiente.
            left, up = data[y][max(x - 1, 0)], data[max(y - 1, 0)][x]
            slope = (height - left[1]) + (height - up[1])
            light = 1.06 + 0.32 * math.tanh(slope / 3)
            pixels[x, y] = tuple(min(255, int(c * light)) for c in color)
    image = image.filter(ImageFilter.MedianFilter(3))
    image = ImageEnhance.Brightness(ImageEnhance.Color(image).enhance(1.15)).enhance(1.1)
    if zone == "City":  # la fuente de la plaza central
        ImageDraw.Draw(image).ellipse((241, 222, 271, 252), fill=WATER, outline=(225, 215, 195), width=3)
    image.save(os.path.join(HERE, f"{zone}.png"))
    print(zone, size)
