"""Pasa los candidatos elegidos a íconos finales: assets/icons/<clase>/<Id>.png.

Recorta un borde claro si la IA pintó un marco, deja el cuadrado centrado y lo
achica a 256 x 256 (PNG opaco, GUIA-VISUAL.md, Íconos). Para cambiar un ícono,
se cambia su candidato en CHOSEN y se vuelve a correr.

Uso: python3 -I assets/icons/finalize_icons.py
"""

import json
import os

from PIL import Image, ImageStat

HERE = os.path.dirname(os.path.abspath(__file__))
CANDIDATES = os.path.join(HERE, "candidates")
OUT = 256
MAX_TRIM = 0.08  # como mucho se recorta esta fracción por lado

# Candidato elegido por habilidad (archivo dentro de candidates/<Id>/).
CHOSEN = {
    "Cleave": "gemini-3.1-flash-image_3.jpg",
    "BattleShout": "gemini-3.1-flash-image_3.jpg",
    "Charge": "gemini-3.1-flash-image_2.jpg",
    "Whirlwind": "gemini-3.1-flash-image_1.jpg",
    "HolyStrike": "gemini-3.1-flash-image_3.jpg",
    "Consecration": "gemini-3.1-flash-image_2.jpg",
    "HealingLight": "gemini-3.1-flash-image_2.jpg",
    "DawnHammer": "gemini-3.1-flash-image_1.jpg",
    "PowerShot": "gemini-3.1-flash-image_1.jpg",
    "ArrowRain": "gemini-3.1-flash-image_1.jpg",
    "Disengage": "gemini-3.1-flash-image_1.jpg",
    "Volley": "gemini-3.1-flash-image_1.jpg",
    "ArcaneOrb": "gemini-3.1-flash-image_1.jpg",
    "Blink": "gemini-3.1-flash-image_1.jpg",
    "Fireball": "gemini-3.1-flash-image_1.jpg",
    "MeteorShower": "gemini-3.1-flash-image_1.jpg",
    "Smite": "gemini-3.1-flash-image_1.jpg",
    "Heal": "gemini-3.1-flash-image_1.jpg",
    "HolyNova": "gemini-3.1-flash-image_1.jpg",
    "DivineHymn": "gemini-3.1-flash-image_1.jpg",
    "Corruption": "gemini-3.1-flash-image_1.jpg",
    "DrainLife": "gemini-3.1-flash-image_1.jpg",
    "ShadowBlast": "gemini-3.1-flash-image_1.jpg",
    "ShadowPact": "gemini-3.1-flash-image_1.jpg",
    # Mage de Fuego (Fase 2)
    "ManaBarrier": "gemini-3.1-flash-image_1.jpg",
    "FlameWall": "gemini-3.1-flash-image_1.jpg",
    "Phoenix": "gemini-3.1-flash-image_1.jpg",
    "Ignition": "gemini-3.1-flash-image_1.jpg",
    "RisingHeat": "gemini-3.1-flash-image_1.jpg",
    "EmberSkin": "gemini-3.1-flash-image_1.jpg",
    "Pyromaniac": "gemini-3.1-flash-image_1.jpg",
    "IceLance": "gemini-3.1-flash-image_1.jpg",
    "FrostNova": "gemini-3.1-flash-image_1.jpg",
    "Blizzard": "gemini-3.1-flash-image_1.jpg",
    "IceAge": "gemini-3.1-flash-image_1.jpg",
    "Shatter": "gemini-3.1-flash-image_1.jpg",
    "BitingCold": "gemini-3.1-flash-image_1.jpg",
    "FrostArmor": "gemini-3.1-flash-image_1.jpg",
    "Frostbite": "gemini-3.1-flash-image_1.jpg",
    "ArcaneBlast": "gemini-3.1-flash-image_1.jpg",
    "ArcaneMissiles": "gemini-3.1-flash-image_1.jpg",
    "ArcanePower": "gemini-3.1-flash-image_1.jpg",
    "Singularity": "gemini-3.1-flash-image_1.jpg",
    "Clearcasting": "gemini-3.1-flash-image_1.jpg",
    "ArcaneSurge": "gemini-3.1-flash-image_1.jpg",
    "Displacement": "gemini-3.1-flash-image_1.jpg",
    "ArcaneMastery": "gemini-3.1-flash-image_1.jpg",
    "MortalStrike": "gemini-3.1-flash-image_1.jpg",
    "Execute": "gemini-3.1-flash-image_2.jpg",
    "Avatar": "gemini-3.1-flash-image_1.jpg",
    "Bloodthirst": "gemini-3.1-flash-image_2.jpg",
    "Recklessness": "gemini-3.1-flash-image_1.jpg",
    "HeroicLeap": "gemini-3.1-flash-image_1.jpg",
    "Massacre": "gemini-3.1-flash-image_1.jpg",
    "ShieldSlam": "gemini-3.1-flash-image_1.jpg",
    "Taunt": "gemini-3.1-flash-image_1.jpg",
    "ShieldWall": "gemini-3.1-flash-image_1.jpg",
    "Bastion": "gemini-3.1-flash-image_1.jpg",
    "DeepWounds": "gemini-3.1-flash-image_2.jpg",
    "CrushingBlow": "gemini-3.1-flash-image_1.jpg",
    "Precision": "gemini-3.1-flash-image_1.jpg",
    "Tactician": "gemini-3.1-flash-image_1.jpg",
    "Enrage": "gemini-3.1-flash-image_1.jpg",
    "Frenzy": "gemini-3.1-flash-image_1.jpg",
    "Insatiable": "gemini-3.1-flash-image_1.jpg",
    "Relentless": "gemini-3.1-flash-image_1.jpg",
    "Block": "gemini-3.1-flash-image_1.jpg",
    "IronSkin": "gemini-3.1-flash-image_1.jpg",
    "Revenge": "gemini-3.1-flash-image_1.jpg",
    "Unbreakable": "gemini-3.1-flash-image_1.jpg",
    "HolyShield": "gemini-3.1-flash-image_1.jpg",
    "Judgment": "gemini-3.1-flash-image_1.jpg",
    "DevotionAura": "gemini-3.1-flash-image_1.jpg",
    "DivineDefender": "gemini-3.1-flash-image_1.jpg",
    "HolyLight": "gemini-3.1-flash-image_1.jpg",
    "BeaconOfLight": "gemini-3.1-flash-image_1.jpg",
    "LayOnHands": "gemini-3.1-flash-image_1.jpg",
    "Dawn": "gemini-3.1-flash-image_1.jpg",
    "Verdict": "gemini-3.1-flash-image_1.jpg",
    "DivineStorm": "gemini-3.1-flash-image_1.jpg",
    "HammerOfWrath": "gemini-3.1-flash-image_1.jpg",
    "AvengingWrath": "gemini-3.1-flash-image_1.jpg",
    "HallowedGround": "gemini-3.1-flash-image_1.jpg",
    "FaithShield": "gemini-3.1-flash-image_1.jpg",
    "UnwaveringFaith": "gemini-3.1-flash-image_1.jpg",
    "RighteousHand": "gemini-3.1-flash-image_1.jpg",
    "InfusionOfLight": "gemini-3.1-flash-image_1.jpg",
    "RadiantLight": "gemini-3.1-flash-image_1.jpg",
    "JudgmentOfLight": "gemini-3.1-flash-image_1.jpg",
    "Wisdom": "gemini-3.1-flash-image_1.jpg",
    "SealOfRighteousness": "gemini-3.1-flash-image_1.jpg",
    "ArtOfWar": "gemini-3.1-flash-image_1.jpg",
    "Zeal": "gemini-3.1-flash-image_1.jpg",
    "CrusaderLight": "gemini-3.1-flash-image_1.jpg",
    # Ranger: Tirador, Bestias y Trampero (Fase 2)
    "AimedShot": "gemini-3.1-flash-image_1.jpg",
    "RapidFire": "gemini-3.1-flash-image_1.jpg",
    "Trueshot": "gemini-3.1-flash-image_1.jpg",
    "ArrowStorm": "gemini-3.1-flash-image_1.jpg",
    "CarefulAim": "gemini-3.1-flash-image_1.jpg",
    "Sniper": "gemini-3.1-flash-image_1.jpg",
    "ParthianShot": "gemini-3.1-flash-image_1.jpg",
    "Lethality": "gemini-3.1-flash-image_1.jpg",
    "CallBeast": "gemini-3.1-flash-image_1.jpg",
    "BestialWrath": "gemini-3.1-flash-image_1.jpg",
    "KillCommand": "gemini-3.1-flash-image_1.jpg",
    "Stampede": "gemini-3.1-flash-image_1.jpg",
    "PackLeader": "gemini-3.1-flash-image_1.jpg",
    "WildBond": "gemini-3.1-flash-image_1.jpg",
    "Loyalty": "gemini-3.1-flash-image_1.jpg",
    "Coordination": "gemini-3.1-flash-image_1.jpg",
    "FrostTrap": "gemini-3.1-flash-image_1.jpg",
    "PoisonBomb": "gemini-3.1-flash-image_1.jpg",
    "Net": "gemini-3.1-flash-image_1.jpg",
    "Minefield": "gemini-3.1-flash-image_1.jpg",
    "ToxicArrows": "gemini-3.1-flash-image_1.jpg",
    "Toxins": "gemini-3.1-flash-image_1.jpg",
    "SharpTraps": "gemini-3.1-flash-image_1.jpg",
    "ToxicHarvest": "gemini-3.1-flash-image_1.jpg",
    # Sacerdote: Luz, Disciplina y Sombra (Fase 2)
    "Renew": "gemini-3.1-flash-image_1.jpg",
    "CircleOfHealing": "gemini-3.1-flash-image_1.jpg",
    "HolyWord": "gemini-3.1-flash-image_1.jpg",
    "HolyFire": "gemini-3.1-flash-image_1.jpg",
    "Prayer": "gemini-3.1-flash-image_1.jpg",
    "BlindingLight": "gemini-3.1-flash-image_1.jpg",
    "DivineGrace": "gemini-3.1-flash-image_1.jpg",
    "LightShield": "gemini-3.1-flash-image_1.jpg",
    "Penance": "gemini-3.1-flash-image_1.jpg",
    "Atonement": "gemini-3.1-flash-image_1.jpg",
    "Barrier": "gemini-3.1-flash-image_1.jpg",
    "Contrition": "gemini-3.1-flash-image_1.jpg",
    "BorrowedTime": "gemini-3.1-flash-image_1.jpg",
    "Grace": "gemini-3.1-flash-image_1.jpg",
    "Mercy": "gemini-3.1-flash-image_1.jpg",
    "ShadowPain": "gemini-3.1-flash-image_1.jpg",
    "MindFlay": "gemini-3.1-flash-image_1.jpg",
    "Shadowform": "gemini-3.1-flash-image_1.jpg",
    "Void": "gemini-3.1-flash-image_1.jpg",
    "DarkThoughts": "gemini-3.1-flash-image_1.jpg",
    "Despair": "gemini-3.1-flash-image_1.jpg",
    "Agony": "gemini-3.1-flash-image_2.jpg",
    "VampiricEmbrace": "gemini-3.1-flash-image_1.jpg",
    # Brujo de Maldiciones, Invocación y Caos (Fase 2)
    "CurseOfWeakness": "gemini-3.1-flash-image_1.jpg",
    "SeedOfCorruption": "gemini-3.1-flash-image_1.jpg",
    "SoulHarvest": "gemini-3.1-flash-image_1.jpg",
    "Plague": "gemini-3.1-flash-image_1.jpg",
    "Malignancy": "gemini-3.1-flash-image_1.jpg",
    "SoulSiphon": "gemini-3.1-flash-image_1.jpg",
    "Torment": "gemini-3.1-flash-image_1.jpg",
    "Misery": "gemini-3.1-flash-image_1.jpg",
    "SummonImp": "gemini-3.1-flash-image_1.jpg",
    "SummonGuardian": "gemini-3.1-flash-image_1.jpg",
    "Offering": "gemini-3.1-flash-image_1.jpg",
    "ColossalDemon": "gemini-3.1-flash-image_1.jpg",
    "DemonicMastery": "gemini-3.1-flash-image_1.jpg",
    "FelPact": "gemini-3.1-flash-image_1.jpg",
    "DemonicWard": "gemini-3.1-flash-image_1.jpg",
    "Demonfire": "gemini-3.1-flash-image_1.jpg",
    "ChaosBolt": "gemini-3.1-flash-image_1.jpg",
    "Immolate": "gemini-3.1-flash-image_1.jpg",
    "RainOfFire": "gemini-3.1-flash-image_1.jpg",
    "Cataclysm": "gemini-3.1-flash-image_1.jpg",
    "ChaoticEnergy": "gemini-3.1-flash-image_1.jpg",
    "Conflagration": "gemini-3.1-flash-image_1.jpg",
    "Pyroclasm": "gemini-3.1-flash-image_1.jpg",
    "Ruin": "gemini-3.1-flash-image_1.jpg",
}


def trim_light_border(img):
    """Quita un marco claro pintado en los bordes (líneas casi blancas)."""
    gray = img.convert("L")
    w, h = gray.size
    limit = int(min(w, h) * MAX_TRIM)

    def bright(box):
        return ImageStat.Stat(gray.crop(box)).mean[0] > 170

    left = top = 0
    right, bottom = w, h
    while left < limit and bright((left, 0, left + 1, h)):
        left += 1
    while right > w - limit and bright((right - 1, 0, right, h)):
        right -= 1
    while top < limit and bright((0, top, w, top + 1)):
        top += 1
    while bottom > h - limit and bright((0, bottom - 1, w, bottom)):
        bottom -= 1
    if (left, top, right, bottom) != (0, 0, w, h):
        # un poco más hacia adentro, para no dejar el borde suave del marco
        pad = int(min(w, h) * 0.015)
        img = img.crop((left + pad, top + pad, right - pad, bottom - pad))
    return img


def center_square(img):
    w, h = img.size
    side = min(w, h)
    x, y = (w - side) // 2, (h - side) // 2
    return img.crop((x, y, x + side, y + side))


def main():
    with open(os.path.join(HERE, "prompts.json")) as f:
        prompts = json.load(f)
    for ability_id, file in CHOSEN.items():
        folder = prompts["abilities"][ability_id]["class"]
        img = Image.open(os.path.join(CANDIDATES, ability_id, file)).convert("RGB")
        img = center_square(trim_light_border(img)).resize((OUT, OUT), Image.LANCZOS)
        out = os.path.join(HERE, folder, f"{ability_id}.png")
        os.makedirs(os.path.dirname(out), exist_ok=True)
        img.save(out)
        print(f"{folder}/{ability_id}.png  <-  {ability_id}/{file}")


if __name__ == "__main__":
    main()
