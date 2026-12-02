"""Genera los objetos de escenario de la tarea 15 con la API de Meshy (imagen a 3D).

Una imagen por objeto (recortada de la hoja elegida en assets/concepts/zone1) →
malla de topología inteligente con textura. Guarda el .glb junto a la imagen y
anota el id de tarea en assets/models/zone1/tasks.json. La clave va en .env
(MESHY_API_KEY).

Uso: python3 -I assets/models/zone1/meshy_generate.py city/fountain:900 den/crystals:500 ...
(cada pieza lleva su objetivo de triángulos después de los dos puntos)
"""

import base64
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
TASKS = os.path.join(HERE, "tasks.json")
API = "https://api.meshy.ai/openapi/v1/image-to-3d"


def key():
    with open(os.path.join(ROOT, ".env")) as f:
        for line in f:
            name, _, value = line.strip().partition("=")
            if name == "MESHY_API_KEY":
                return value.strip().strip('"')
    sys.exit("Falta MESHY_API_KEY en .env")


def call(method, url, body=None):
    """curl con la clave por la entrada estándar (-H @-) y el cuerpo por un archivo."""
    import tempfile

    cmd = ["curl", "-s", "--max-time", "120", "-X", method, "-H", "@-", "-H", "Content-Type: application/json"]
    path = None
    if body is not None:
        with tempfile.NamedTemporaryFile("w", suffix=".json", delete=False) as f:
            json.dump(body, f)
            path = f.name
        cmd += ["--data-binary", f"@{path}"]
    try:
        out = subprocess.run(cmd + [url], input=f"Authorization: Bearer {key()}\n", capture_output=True, text=True)
    finally:
        if path:
            os.unlink(path)
    return json.loads(out.stdout) if out.stdout.strip() else {}


def load():
    return json.load(open(TASKS)) if os.path.exists(TASKS) else {}


def main():
    jobs = [a.split(":") for a in sys.argv[1:]]
    tasks = load()
    started = {}
    for piece, tris in jobs:
        space, name = piece.split("/")
        with open(os.path.join(HERE, space, f"{name}.png"), "rb") as f:
            uri = "data:image/png;base64," + base64.b64encode(f.read()).decode()
        res = call(
            "POST",
            API,
            {
                "image_url": uri,
                "model_type": "smart-topology",
                "ai_model": "meshy-t2",
                "topology": "triangle",
                "target_polycount": int(tris),
                "should_texture": True,
                "texture_model": "meshy-n1",
                "enable_pbr": False,
            },
        )
        if "result" not in res:
            print(piece, "ERROR", res)
            continue
        started[piece] = res["result"]
        tasks[piece] = {"meshyTaskId": res["result"], "objetivo": int(tris)}
        print(piece, "→", res["result"], flush=True)
        json.dump(tasks, open(TASKS, "w"), indent=2, ensure_ascii=False)
    pending = dict(started)
    while pending:
        time.sleep(15)
        for piece, task in list(pending.items()):
            info = call("GET", f"{API}/{task}")
            status = info.get("status")
            if status == "SUCCEEDED":
                url = info["model_urls"]["glb"]
                space, name = piece.split("/")
                dest = os.path.join(HERE, space, f"{name}.glb")
                subprocess.run(["curl", "-s", "-o", dest, url], check=True)
                tasks[piece]["archivo"] = f"zone1/{piece}.glb"
                print(piece, "listo", flush=True)
                del pending[piece]
            elif status in ("FAILED", "CANCELED"):
                print(piece, status, info.get("task_error"), flush=True)
                del pending[piece]
        json.dump(tasks, open(TASKS, "w"), indent=2, ensure_ascii=False)


main()
