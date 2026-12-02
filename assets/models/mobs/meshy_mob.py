"""Concepto 2D (texto a imagen) y malla 3D (imagen a 3D) de los mobs de la tarea 15, con la API de Meshy.

Uso:
  python3 -I assets/models/mobs/meshy_mob.py concept wolf    # guarda assets/models/mobs/wolf/concept.png
  python3 -I assets/models/mobs/meshy_mob.py mesh wolf 3000  # imagen front.png -> wolf/wolf.glb
La clave va en .env (MESHY_API_KEY). Los prompts están en PROMPTS.
"""

import base64
import json
import os
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
BASE = "https://api.meshy.ai/openapi"
STYLE = (
    " Stylized low-poly 3D fantasy action RPG enemy, faceted flat-shaded geometry, flat saturated colors, "
    "clean silhouette readable from far away. Single creature shown from a three-quarter front view, full body, "
    "plain light grey background. No black outlines, no realism, no text, no blood, no wounds, no skulls, no gore."
)
PROMPTS = {
    "wolf": "A matte 3D render (not an illustration, no outline lines at all) of a big grey forest wolf on all four legs, standing alert, head low and slightly forward, thick silver-grey fur "
    "with a darker back, pale belly, small amber glowing eyes, short snout with a few small teeth, pointed ears, bushy tail.",
    "spider": "A large forest spider with a round dark purple abdomen marked with a bright acid-green diamond, "
    "eight thick jointed legs spread wide, a small head with four small amber eyes and two short green-tinged fangs.",
    "golem": "A hulking moss-covered stone golem, twice human height, standing upright, grey-green stone body, "
    "thick moss on the shoulders, huge broad shoulders and very long heavy arms reaching almost to the ground, "
    "blocky fists, a glowing purple crack on the chest, black roots pushed between the stones, two small amber eyes in a flat stone face, "
    "arms slightly away from the body.",
    "krag": "A huge fat goblin king, olive-green skin, very long pointed ears, amber glowing eyes, hunched heavy shoulders, a crown of twisted black roots with a purple gem, "
    "a mantle of brown furs, gold chains and coins hanging on his belly, holding a big root-wood scepter-mace with a large glowing purple crystal at the tip in one hand, "
    "other arm slightly away from the body, standing upright facing the camera, feet apart.",
    "grunon": "A big goblin hunter, olive-green skin, long pointed ears, amber glowing eyes, wearing a grey wolf-fur hood and a wolf-fur cloak, leather straps, iron-tipped boots, "
    "holding a long wooden harpoon with an iron tip in one hand, a rope coil on the belt, a few glowing purple root veins on the harpoon arm, other arm slightly away from the body, "
    "standing upright facing the camera, feet apart.",
    "shaman": "A goblin shaman, olive-green skin, long pointed ears, amber glowing eyes, a carved wooden mask pushed up on the forehead, a mantle of green leaves over the shoulders, "
    "holding a tall wooden staff topped with a glowing purple crystal in one hand, bone-free charms made of wood and feathers, other arm slightly away from the body, "
    "standing upright facing the camera, feet apart.",
    "scorpion": "A big desert scorpion seen from a three-quarter front view, ochre-orange segmented shell with dark red-brown pointed plates, two large pincers held forward, "
    "eight jointed legs, a long curved tail raised over its back ending in a glowing acid-green stinger, two small amber eyes.",
    "mummy": "A tall shambling mummy wrapped in dirty beige linen bandages, loose bandage ends hanging, a gold belt and gold bracers, glowing turquoise eyes in a dark gap of the wrapped face, "
    "arms hanging forward slightly away from the body, standing upright facing the camera, feet apart.",
    "bandit": "A desert bandit warrior, dark tan leather vest, a dark red cape, a blue turban with a cloth face wrap showing only the eyes, a curved scimitar in one hand, "
    "wrapped boots, other arm slightly away from the body, standing upright facing the camera, feet apart.",
    "sandguard": "A towering sandstone statue guard with a jackal head and tall ears, ochre sandstone body, a gold collar, turquoise glowing eyes, thick blocky arms, "
    "holding a long stone spear with a gold tip in one hand, standing upright facing the camera, feet apart.",
    "priest": "A thin hunched bandaged priest of the desert, beige linen bandages, a turquoise sash across the chest, a short wooden staff topped with a golden ankh symbol held in one hand, "
    "glowing turquoise eyes, standing upright facing the camera, feet apart.",
    "pharaoh": "A towering undead pharaoh king wrapped in bandages with a striped blue and gold royal headdress (nemes), a solid gold funerary face mask with calm closed features and a gold false beard, glowing turquoise eye slits, no skull, no bones, "
    "a gold crook in one hand and a gold flail in the other, a golden sun disk on the chest, broad shoulders, standing upright facing the camera, feet apart.",
}


def key():
    for line in open(os.path.join(ROOT, ".env")):
        name, _, value = line.strip().partition("=")
        if name == "MESHY_API_KEY":
            return value.strip().strip('"')
    sys.exit("Falta MESHY_API_KEY en .env")


def call(method, path, body=None):
    cmd = ["curl", "-s", "--max-time", "120", "-X", method, "-H", "@-", "-H", "Content-Type: application/json"]
    tmp = None
    if body is not None:
        f = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
        json.dump(body, f)
        f.close()
        tmp = f.name
        cmd += ["--data-binary", f"@{tmp}"]
    try:
        out = subprocess.run(cmd + [BASE + path], input=f"Authorization: Bearer {key()}\n", capture_output=True, text=True)
    finally:
        if tmp:
            os.unlink(tmp)
    return json.loads(out.stdout) if out.stdout.strip() else {}


def wait(path, task):
    while True:
        time.sleep(10)
        info = call("GET", f"{path}/{task}")
        if info.get("status") in ("SUCCEEDED", "FAILED", "CANCELED"):
            return info


def main():
    cmd, name = sys.argv[1], sys.argv[2]
    folder = os.path.join(HERE, name)
    os.makedirs(folder, exist_ok=True)
    if cmd == "concept":
        res = call("POST", "/v1/text-to-image", {"ai_model": "nano-banana-2", "prompt": PROMPTS[name] + STYLE, "aspect_ratio": "1:1"})
        task = res.get("result")
        print("tarea", task, res if not task else "")
        info = wait("/v1/text-to-image", task)
        print(info.get("status"))
        subprocess.run(["curl", "-s", "-o", os.path.join(folder, "concept.png"), info["image_urls"][0]], check=True)
    elif cmd == "mesh":
        tris = int(sys.argv[3])
        with open(os.path.join(folder, "front.png"), "rb") as f:
            uri = "data:image/png;base64," + base64.b64encode(f.read()).decode()
        res = call("POST", "/v1/image-to-3d", {
            "image_url": uri, "model_type": "smart-topology", "ai_model": "meshy-t2", "topology": "triangle",
            "target_polycount": tris, "should_texture": True, "texture_model": "meshy-n1", "enable_pbr": False,
        })
        task = res.get("result")
        print("tarea", task, res if not task else "")
        if not task:
            sys.exit(1)
        info = wait("/v1/image-to-3d", task)
        print(info.get("status"), info.get("task_error"))
        subprocess.run(["curl", "-s", "-o", os.path.join(folder, f"{name}.glb"), info["model_urls"]["glb"]], check=True)
        print("task", task)


main()
