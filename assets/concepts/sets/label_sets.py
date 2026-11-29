"""Pone los nombres sobre los conceptos 2D de los sets de apariencia.

Toma un candidato de candidates/<Id>/ y le agrega arriba el nombre del set y de
dónde sale (campo "label" de prompts.json) y abajo el tipo de armadura y las
clases que usan cada figura. Guarda <Id>/<candidato>_labeled.png junto al original.
Con --sheet arma además una lámina con todos los que se pasen (sheet.png).

Uso:
  python3 -I assets/concepts/sets/label_sets.py RootGuardian/gemini-3.1-flash-image_1.jpg
  python3 -I assets/concepts/sets/label_sets.py RootGuardian/x.jpg Standardbearer/y.jpg --sheet
"""

import argparse
import json
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
CANDIDATES = os.path.join(HERE, "candidates")
FONT = "/System/Library/Fonts/Supplemental/Arial Bold.ttf"
FONT_REGULAR = "/System/Library/Fonts/Supplemental/Arial.ttf"
TYPES = [("Placa", "Warrior, Paladín"), ("Cuero", "Ranger"), ("Tela", "Mage, Sacerdote, Brujo")]
BG = (40, 42, 48)
TEXT = (242, 238, 228)
MUTED = (185, 190, 197)


def label(path, info):
    image = Image.open(path).convert("RGB")
    w, h = image.size
    top, bottom = int(h * 0.16), int(h * 0.12)
    out = Image.new("RGB", (w, h + top + bottom), BG)
    out.paste(image, (0, top))
    draw = ImageDraw.Draw(out)
    title = ImageFont.truetype(FONT, int(top * 0.38))
    sub = ImageFont.truetype(FONT_REGULAR, int(top * 0.22))
    draw.text((w / 2, top * 0.36), info["name"], font=title, fill=TEXT, anchor="mm")
    draw.text((w / 2, top * 0.76), info["source"], font=sub, fill=MUTED, anchor="mm")
    kind = ImageFont.truetype(FONT, int(bottom * 0.3))
    classes = ImageFont.truetype(FONT_REGULAR, int(bottom * 0.22))
    for i, (armor, who) in enumerate(TYPES):
        x = w * (i + 0.5) / 3
        draw.text((x, h + top + bottom * 0.33), armor, font=kind, fill=TEXT, anchor="mm")
        draw.text((x, h + top + bottom * 0.7), who, font=classes, fill=MUTED, anchor="mm")
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("candidates", nargs="+", help="<Id>/<archivo> dentro de candidates/")
    parser.add_argument("--sheet", action="store_true")
    args = parser.parse_args()
    with open(os.path.join(HERE, "prompts.json")) as f:
        sets = json.load(f)["abilities"]
    done = []
    for rel in args.candidates:
        set_id = rel.split("/")[0]
        out = label(os.path.join(CANDIDATES, rel), sets[set_id]["label"])
        dest = os.path.join(CANDIDATES, os.path.splitext(rel)[0] + "_labeled.png")
        out.save(dest)
        done.append(out)
        print(dest)
    if args.sheet and done:
        cols = 2
        tw = 900
        thumbs = [im.resize((tw, int(im.height * tw / im.width))) for im in done]
        th = max(t.height for t in thumbs)
        rows = (len(thumbs) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * tw, rows * th), BG)
        for i, t in enumerate(thumbs):
            sheet.paste(t, ((i % cols) * tw, (i // cols) * th))
        dest = os.path.join(CANDIDATES, "sheet.png")
        sheet.save(dest)
        print(dest)


if __name__ == "__main__":
    main()
