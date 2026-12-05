"""Recorta el arma del ícono de un único para usarla como imagen de referencia.

Toma el original de 1024 px (assets/icons/items/candidates/<Id>/), lo gira hasta
dejar el arma de pie, quita el fondo y lo cambia por gris liso. El resultado va a
assets/models/uniques/<Id>.png; de ahí, a `store_image` y `generate_mesh`
(hintImage) del MCP de Studio. El resplandor que quede alrededor se vuelve
geometría: mirar el recorte antes de generar. Si generate_mesh no muestra
hintImage, ver en CLAUDE.md cómo se hace solo con texto.

Los de la Tumba (oro y turquesa con franjas azules sobre fondo azul) van con
--gold: el azul solo cuenta como arma si queda entre partes doradas.

Uso:
  uv run --no-project --python 3.12 --with opencv-python-headless python -I \
    assets/models/uniques/cut_icon.py KragMace [--angle 45]
  ... cut_icon.py PharaohStaff --gold --angle 38 --band 61

Retoques, en píxeles del PNG que sale: --trim come el halo del borde, --erase
borra un polígono ("x,y x,y x,y"), --line dibuja la cuerda de un arco y --stretch
("desde,hasta,veces") alarga un tramo del mango, para los bastones (al final).
--warm ("x,y,radio") pasa a dorado un círculo en el que se coló el color del fondo.
"""

import argparse
import glob
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
GREY = 215
STRING = (60, 120, 165)


def ellipse(size):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (size, size))


def biggest(mask):
    _, labels, stats, _ = cv2.connectedComponentsWithStats(mask)
    return (labels == 1 + np.argmax(stats[1:, 4])).astype(np.uint8)


def by_border(image):
    # Color del fondo: el del borde del ícono. Lo que se le parece en tono y no
    # brilla es fondo o resplandor.
    hsv = cv2.cvtColor(image, cv2.COLOR_BGR2HSV).astype(int)
    border = np.concatenate([hsv[:20].reshape(-1, 3), hsv[-20:].reshape(-1, 3)])
    hue = int(np.median(border[:, 0]))
    distance = np.abs(hsv[..., 0] - hue)
    near = (np.minimum(distance, 180 - distance) < 20) & (hsv[..., 1] > 90)
    object_ = ((~near) & (hsv[..., 2] > 45)) | (hsv[..., 2] > 200)
    mask = np.where(object_, cv2.GC_PR_FGD, cv2.GC_PR_BGD).astype(np.uint8)
    mask[cv2.erode(object_.astype(np.uint8), np.ones((5, 5))) == 1] = cv2.GC_FGD
    mask[:12], mask[-12:], mask[:, :12], mask[:, -12:] = (cv2.GC_BGD,) * 4
    cv2.grabCut(image, mask, None, np.zeros((1, 65)), np.zeros((1, 65)), 8, cv2.GC_INIT_WITH_MASK)
    keep = np.isin(mask, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8)
    return cv2.morphologyEx(keep, cv2.MORPH_CLOSE, np.ones((9, 9)))


def by_gold(image, band):
    # Oro, turquesa y plata: el verde no queda muy por debajo del azul. Después se
    # cierran las franjas azules (`band`: su alto en el mango) y los huecos chicos.
    blue, green = image[..., 0].astype(int), image[..., 1].astype(int)
    keep = ((green > blue * 0.75) & (image.max(axis=2) > 70)).astype(np.uint8)
    keep = cv2.morphologyEx(keep, cv2.MORPH_OPEN, np.ones((3, 3)))
    keep = cv2.morphologyEx(keep, cv2.MORPH_CLOSE, ellipse(27))
    keep = cv2.morphologyEx(keep, cv2.MORPH_CLOSE, np.ones((band, 1)))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(1 - keep)
    for hole in range(1, count):
        if stats[hole, 4] < 3000:
            keep[labels == hole] = 1
    return keep


def points(text):
    return np.array([[int(value) for value in point.split(",")] for point in text.split()])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("item")
    parser.add_argument("--angle", type=float, default=45)
    parser.add_argument("--gold", action="store_true")
    parser.add_argument("--band", type=int, default=31)
    parser.add_argument("--trim", type=int, default=0)
    parser.add_argument("--erase", action="append", default=[])
    parser.add_argument("--line")
    parser.add_argument("--stretch")
    parser.add_argument("--warm")
    args = parser.parse_args()

    sources = sorted(glob.glob(os.path.join(ROOT, "assets/icons/items/candidates", args.item, "*")))
    if not sources:
        sys.exit(f"No hay original del ícono {args.item}")
    image = cv2.imread(sources[0])
    size = image.shape[0]
    side = int(size * 1.42)
    turn = cv2.getRotationMatrix2D((size / 2, size / 2), args.angle, 1)
    turn[:, 2] += (side - size) / 2

    def stand(picture, border, flags=cv2.INTER_AREA):
        return cv2.warpAffine(picture, turn, (side, side), flags=flags, borderValue=border)

    if args.gold:
        image = stand(image, (60, 0, 0))
        keep = by_gold(image, args.band)
    else:
        keep = stand(by_border(image), 0, cv2.INTER_NEAREST)
        image = stand(image, (GREY,) * 3)
    if args.trim:
        keep = cv2.erode(keep, ellipse(2 * args.trim + 1))
    image[biggest(keep) == 0] = GREY

    out = cv2.resize(image, (1024, 1024), interpolation=cv2.INTER_AREA)
    for polygon in args.erase:
        cv2.fillPoly(out, [points(polygon)], (GREY,) * 3)
    if args.warm:
        x, y, radius = (int(value) for value in args.warm.split(","))
        inside = cv2.circle(np.zeros((1024, 1024), np.uint8), (x, y), radius, 1, -1) == 1
        out[inside, 0] = np.minimum(out[inside, 0], out[inside, 1] * 0.45)
    if args.line:
        start, end = points(args.line).tolist()
        cv2.line(out, start, end, STRING, 6, cv2.LINE_AA)
    if args.stretch:
        top, bottom, times = (float(value) for value in args.stretch.split(","))
        top, bottom = int(top), int(bottom)
        shaft = cv2.resize(out[top:bottom], (1024, int((bottom - top) * times)), interpolation=cv2.INTER_CUBIC)
        out = np.vstack([out[:top], shaft, out[bottom:]])
        # De vuelta a un cuadrado, con el mismo gris a los lados.
        extra = out.shape[0] - 1024
        out = cv2.copyMakeBorder(out, 0, 0, extra // 2, extra - extra // 2, cv2.BORDER_CONSTANT, value=(GREY,) * 3)
        out = cv2.resize(out, (1024, 1024), interpolation=cv2.INTER_AREA)
    path = os.path.join(HERE, f"{args.item}.png")
    cv2.imwrite(path, out)
    print(os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
