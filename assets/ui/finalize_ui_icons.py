"""Pasa los candidatos elegidos de los iconos de interfaz a assets/ui/<Id>.png (256 x 256).

Uso: python3 -I assets/ui/finalize_ui_icons.py
Solo se sube lo que sale de aquí (nunca un candidato): mirar cada PNG entero antes.
"""

import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
CANDIDATES = os.path.join(HERE, "candidates")
OUT = 256

CHOSEN = {
    "Attack": "gemini-3.1-flash-image_1.jpg",  # el 2 trae un margen blanco
    "Backpack": "gemini-3.1-flash-image_2.jpg",
    "City": "gemini-3.1-flash-image_2.jpg",
    "Dodge": "gemini-3.1-flash-image_1.jpg",
    "Jump": "gemini-3.1-flash-image_1.jpg",
    "Options": "gemini-3.1-flash-image_1.jpg",
    "Party": "gemini-3.1-flash-image_1.jpg",
    "Skills": "gemini-3.1-flash-image_1.jpg",
    "SwapTarget": "gemini-3.1-flash-image_1.jpg",
}

for ability_id, file in CHOSEN.items():
    image = Image.open(os.path.join(CANDIDATES, ability_id, file)).convert("RGB")
    side = min(image.size)
    left, top = (image.width - side) // 2, (image.height - side) // 2
    image = image.crop((left, top, left + side, top + side)).resize((OUT, OUT), Image.LANCZOS)
    image.save(os.path.join(HERE, f"{ability_id}.png"))
    print(ability_id)
