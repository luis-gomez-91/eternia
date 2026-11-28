"""Genera el aro del Sacerdote: un toro low-poly con caras planas (halo.glb).

Es una pieza simple, sin Meshy: en Roblox va en Neon y no lleva textura.
Diámetro exterior 1, acostado en el plano XZ (el agujero mira hacia arriba).

Uso: python3 -I assets/models/priest/make_halo.py
"""

import json
import math
import struct
import sys
from pathlib import Path

SEGMENTS = 20  # alrededor del aro
SIDES = 6  # alrededor del tubo
TUBE = 0.06  # radio del tubo, con diámetro exterior 1
RING = 0.5 - TUBE


def point(i, j):
    a = 2 * math.pi * i / SEGMENTS
    b = 2 * math.pi * j / SIDES
    r = RING + TUBE * math.cos(b)
    return (r * math.cos(a), TUBE * math.sin(b), r * math.sin(a))


def main():
    positions, normals = [], []
    for i in range(SEGMENTS):
        for j in range(SIDES):
            p00, p10 = point(i, j), point(i + 1, j)
            p01, p11 = point(i, j + 1), point(i + 1, j + 1)
            for tri in ((p00, p01, p11), (p00, p11, p10)):
                u = [tri[1][k] - tri[0][k] for k in range(3)]
                v = [tri[2][k] - tri[0][k] for k in range(3)]
                n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
                length = math.sqrt(sum(c * c for c in n)) or 1
                n = tuple(c / length for c in n)
                for p in tri:
                    positions.append(p)
                    normals.append(n)
    count = len(positions)
    pos_bytes = b"".join(struct.pack("<3f", *p) for p in positions)
    nor_bytes = b"".join(struct.pack("<3f", *n) for n in normals)
    binary = pos_bytes + nor_bytes
    lo = [min(p[k] for p in positions) for k in range(3)]
    hi = [max(p[k] for p in positions) for k in range(3)]
    gltf = {
        "asset": {"version": "2.0", "generator": "eternia make_halo.py"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": "PriestHalo"}],
        "meshes": [{"name": "PriestHalo", "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1}, "material": 0}]}],
        "materials": [{"name": "Halo", "pbrMetallicRoughness": {"baseColorFactor": [1, 0.86, 0.55, 1], "metallicFactor": 0, "roughnessFactor": 1}}],
        "buffers": [{"byteLength": len(binary)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": 0, "byteLength": len(pos_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": len(pos_bytes), "byteLength": len(nor_bytes), "target": 34962},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": count, "type": "VEC3", "min": lo, "max": hi},
            {"bufferView": 1, "componentType": 5126, "count": count, "type": "VEC3"},
        ],
    }
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    binary += b"\0" * (-len(binary) % 4)
    total = 12 + 8 + len(js) + 8 + len(binary)
    out = Path(__file__).with_name("halo.glb")
    with open(out, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(binary), 0x004E4942) + binary)
    print(f"{out}: {count // 3} triángulos", file=sys.stderr)


if __name__ == "__main__":
    main()
