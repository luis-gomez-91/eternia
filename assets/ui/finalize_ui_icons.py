"""Pasa los candidatos elegidos de los iconos de interfaz a assets/ui/<Id>.png (256 x 256).

Los candidatos son glifos blancos sobre negro; aquí el brillo pasa a ser la
transparencia: el PNG queda blanco con alfa, para teñirlo desde el código
(ImageColor3). Se recorta al glifo, se centra con margen y se deja cuadrado.

Uso: python3 -I assets/ui/finalize_ui_icons.py
Solo se sube lo que sale de aquí (nunca un candidato): mirar cada PNG entero antes.
"""

import os

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
CANDIDATES = os.path.join(HERE, "candidates")
OUT = 256
FILL = 0.74  # el glifo ocupa esta fracción del lado

CHOSEN = {
    "Attack": "gemini-3.1-flash-image_1.jpg",
    "Backpack": "gemini-3.1-flash-image_1.jpg",
    "City": "gemini-3.1-flash-image_1.jpg",
    "Dodge": "gemini-3.1-flash-image_2.jpg",
    "Jump": "gemini-3.1-flash-image_2.jpg",
    "Options": "gemini-3.1-flash-image_1.jpg",
    "Party": "gemini-3.1-flash-image_2.jpg",
    "Skills": "gemini-3.1-flash-image_2.jpg",
    "SwapTarget": "gemini-3.1-flash-image_1.jpg",
}
BORDER = 0.05  # franja del borde que se descarta (marcas y marcos que a veces pinta la IA)


def to_alpha(image: Image.Image) -> Image.Image:
    gray = image.convert("L")
    # Refuerza el contraste: negro puro = 0, blanco = 255, con bordes suaves.
    alpha = gray.point(lambda v: 0 if v < 24 else (255 if v > 200 else int((v - 24) * 255 / 176)))
    margin = int(image.width * BORDER)
    alpha.paste(0, (0, 0, image.width, margin))
    alpha.paste(0, (0, image.height - margin, image.width, image.height))
    alpha.paste(0, (0, 0, margin, image.height))
    alpha.paste(0, (image.width - margin, 0, image.width, image.height))
    glyph = Image.new("RGBA", image.size, (255, 255, 255, 0))
    glyph.putalpha(alpha)
    return glyph


for ability_id, file in CHOSEN.items():
    glyph = to_alpha(Image.open(os.path.join(CANDIDATES, ability_id, file)))
    box = glyph.getchannel("A").getbbox()
    glyph = glyph.crop(box)
    scale = OUT * FILL / max(glyph.size)
    glyph = glyph.resize((max(1, round(glyph.width * scale)), max(1, round(glyph.height * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", (OUT, OUT), (255, 255, 255, 0))
    canvas.paste(glyph, ((OUT - glyph.width) // 2, (OUT - glyph.height) // 2), glyph)
    canvas.save(os.path.join(HERE, f"{ability_id}.png"))
    print(ability_id)
