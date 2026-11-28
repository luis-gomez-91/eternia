"""Pasa una malla GLB de Meshy a sombreado plano (caras visibles, estilo low-poly).

Meshy entrega normales suaves, así que las formas facetadas se ven como bolas
brillantes en Roblox. Este script separa los vértices de cada triángulo y les pone
la normal de su cara, orientada como las normales originales. Copia la textura
tal cual. En Roblox, usar un material mate (Fabric) en el follaje: con
SmoothPlastic las caras planas que miran al sol se ven blancas. Escribe <nombre>-flat.glb al lado.

Con --texture N reduce la textura a N px (las piezas de silueta usan 256).

Uso:
  python3 -I assets/models/flat_shade.py assets/models/claro/pine.glb [...]
  python3 -I assets/models/flat_shade.py --texture 256 assets/models/ranger/hood.glb
"""

import io
import json
import math
import struct
import sys

SIZES = {5120: 1, 5121: 1, 5122: 2, 5123: 2, 5125: 4, 5126: 4}
FMT = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}
COMPONENTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def read(gltf, binary, index):
    acc = gltf["accessors"][index]
    view = gltf["bufferViews"][acc["bufferView"]]
    n = COMPONENTS[acc["type"]]
    size = SIZES[acc["componentType"]] * n
    stride = view.get("byteStride", size)
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    fmt = "<" + FMT[acc["componentType"]] * n
    return [struct.unpack_from(fmt, binary, start + i * stride) for i in range(acc["count"])]


def flatten(path, texture=None):
    data = open(path, "rb").read()
    json_len = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20 : 20 + json_len])
    bin_start = 20 + json_len + 8
    binary = bytearray(data[bin_start : bin_start + struct.unpack_from("<I", data, 20 + json_len)[0]])

    def add(values, fmt, ctype, kind, with_bounds):
        while len(binary) % 4:
            binary.append(0)
        offset = len(binary)
        for v in values:
            binary.extend(struct.pack("<" + fmt, *v))
        gltf["bufferViews"].append({"buffer": 0, "byteOffset": offset, "byteLength": len(binary) - offset})
        acc = {"bufferView": len(gltf["bufferViews"]) - 1, "componentType": ctype, "count": len(values), "type": kind}
        if with_bounds:
            acc["min"] = [min(v[i] for v in values) for i in range(len(values[0]))]
            acc["max"] = [max(v[i] for v in values) for i in range(len(values[0]))]
        gltf["accessors"].append(acc)
        return len(gltf["accessors"]) - 1

    triangles = 0
    for mesh in gltf["meshes"]:
        for prim in mesh["primitives"]:
            attrs = prim["attributes"]
            pos = read(gltf, binary, attrs["POSITION"])
            uv = read(gltf, binary, attrs["TEXCOORD_0"]) if "TEXCOORD_0" in attrs else None
            smooth = read(gltf, binary, attrs["NORMAL"]) if "NORMAL" in attrs else None
            idx = [i[0] for i in read(gltf, binary, prim["indices"])]
            new_pos, new_uv, new_nrm = [], [], []
            for t in range(0, len(idx), 3):
                a, b, c = (pos[idx[t + k]] for k in range(3))
                u = [b[i] - a[i] for i in range(3)]
                v = [c[i] - a[i] for i in range(3)]
                n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
                length = math.sqrt(sum(x * x for x in n)) or 1.0
                n = [x / length for x in n]
                # algunos triángulos de Meshy vienen con el orden al revés: la cara
                # mira hacia donde apuntan sus normales suaves
                if smooth and sum(n[i] * sum(smooth[idx[t + k]][i] for k in range(3)) for i in range(3)) < 0:
                    n = [-x for x in n]
                for k in range(3):
                    new_pos.append(pos[idx[t + k]])
                    new_nrm.append(n)
                    if uv:
                        new_uv.append(uv[idx[t + k]])
            triangles += len(idx) // 3
            prim["attributes"] = {
                "POSITION": add(new_pos, "fff", 5126, "VEC3", True),
                "NORMAL": add(new_nrm, "fff", 5126, "VEC3", False),
            }
            if uv:
                prim["attributes"]["TEXCOORD_0"] = add(new_uv, "ff", 5126, "VEC2", False)
            prim["indices"] = add([(i,) for i in range(len(new_pos))], "I", 5125, "SCALAR", False)

    if texture:
        from PIL import Image

        for image in gltf.get("images", []):
            view = gltf["bufferViews"][image["bufferView"]]
            start = view.get("byteOffset", 0)
            img = Image.open(io.BytesIO(binary[start : start + view["byteLength"]])).convert("RGB")
            buf = io.BytesIO()
            img.resize((texture, texture), Image.LANCZOS).save(buf, "PNG")
            while len(binary) % 4:
                binary.append(0)
            gltf["bufferViews"].append({"buffer": 0, "byteOffset": len(binary), "byteLength": len(buf.getvalue())})
            binary.extend(buf.getvalue())
            image["bufferView"] = len(gltf["bufferViews"]) - 1
            image["mimeType"] = "image/png"

    while len(binary) % 4:
        binary.append(0)
    gltf["buffers"][0]["byteLength"] = len(binary)
    js = json.dumps(gltf, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    out = path[:-4] + "-flat.glb"
    with open(out, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(binary)))
        f.write(struct.pack("<II", len(js), 0x4E4F534A) + js)
        f.write(struct.pack("<II", len(binary), 0x004E4942) + binary)
    print(f"{out}: {triangles} triángulos")


if __name__ == "__main__":
    args = sys.argv[1:]
    size = None
    if args[:1] == ["--texture"]:
        size = int(args[1])
        args = args[2:]
    for p in args:
        flatten(p, size)
