"""Recorta el arma del ícono de un único para usarla como imagen de referencia.

Toma el original de 1024 px (assets/icons/items/candidates/<Id>/), lo gira hasta
dejar el arma de pie, quita el fondo y lo cambia por gris liso. El resultado va a
assets/models/uniques/<Id>.png; de ahí, a `store_image` y `generate_mesh`
(hintImage) del MCP de Studio. El resplandor que quede alrededor se vuelve
geometría: mirar el recorte antes de generar.

Uso:
  uv run --no-project --python 3.12 --with opencv-python-headless python -I \
    assets/models/uniques/cut_icon.py KragMace [ángulo, 45 por defecto]
"""

import glob
import os
import sys

import cv2
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
GREY = 215


def main():
    item = sys.argv[1]
    angle = float(sys.argv[2]) if len(sys.argv) > 2 else 45
    sources = sorted(glob.glob(os.path.join(ROOT, "assets/icons/items/candidates", item, "*")))
    if not sources:
        sys.exit(f"No hay original del ícono {item}")
    image = cv2.imread(sources[0])
    size = image.shape[0]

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
    keep = cv2.morphologyEx(keep, cv2.MORPH_CLOSE, np.ones((9, 9)))
    _, labels, stats, _ = cv2.connectedComponentsWithStats(keep)
    keep = labels == 1 + np.argmax(stats[1:, 4])
    image[~keep] = GREY

    side = int(size * 1.42)
    turn = cv2.getRotationMatrix2D((size / 2, size / 2), angle, 1)
    turn[:, 2] += (side - size) / 2
    out = cv2.warpAffine(image, turn, (side, side), flags=cv2.INTER_AREA, borderValue=(GREY,) * 3)
    path = os.path.join(HERE, f"{item}.png")
    cv2.imwrite(path, cv2.resize(out, (1024, 1024), interpolation=cv2.INTER_AREA))
    print(os.path.relpath(path, ROOT))


if __name__ == "__main__":
    main()
