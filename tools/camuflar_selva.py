"""Camuflado de selva (pedido do Lucas, 23/12): assa nas texturas o verde-oliva, o marrom apagado, a areia e o quase
preto da foto dele, em manchas. Nada é calculado no jogo: cada ponto da textura recebe o tom pela posição dele no
modelo, então a mancha passa de uma face para a outra sem emenda.

Uso (da pasta do jogo):  python tools/camuflar_selva.py
Precisa de numpy e Pillow. Depois, abrir o projeto no Godot (ou `--headless --import`) para reimportar.

Pode rodar de novo quantas vezes quiser: parte sempre dos arquivos de antes do camuflado (guardados no git) e dos
originais em C:/Zombie/downloads (só leitura), nunca do que ele mesmo pintou."""
import base64, io, json, struct, subprocess
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
# os modelos de antes do camuflado de selva (objetos do git, do commit 4cb8f9a)
ORIGINAL = {"soldado": "b9164c2e5c7157e5aef8e061e0f8ca8e7dcf4cc1", "helicoptero": "0098d9feecad728cd0403b6ae627f190f47b881a",
    "caca": "d96a6c0bcbb64ad4d9a8dfc7b3094e6026599301", "caminhonete": "02159175ecaf5ea0bf00a59349f84ed1efae15dc"}
DOWN = Path("C:/Zombie/downloads")

# os 4 tons da foto (sRGB) e o verde-oliva liso do colete, capacete, joelheiras, botas e bolsos
OLIVE, BROWN, SAND, BLACK = [np.array(c, np.float32) for c in ((.27, .31, .19), (.27, .23, .17), (.50, .49, .37), (.10, .10, .07))]
GEAR = np.array((.22, .245, .15), np.float32)
# tamanho da mancha (metros): parecido nos veículos, menor na farda
SCALE_SOLDIER, SCALE_CAR, SCALE_AIR = 0.11, 0.95, 1.3
# o marrom da farda um pouco mais acinzentado que o dos veículos: no sol quente, no boneco, o da foto virava caramelo
SOLDIER_BROWN = np.array((.25, .222, .175), np.float32)
CLOTH_GAIN, GEAR_GAIN = 1.0, 0.95  # os tons da prévia aprovada, sem clarear; o equipamento um passo abaixo do pano
EDGE = 0.012       # passagem de um tom ao outro (no ruído), para a borda não serrilhar


# ---------------------------------------------------------------- as manchas
def _hash(p):
    p = np.modf(p * np.array([.1031, .1030, .0973]))[0] % 1.0
    p += (p * (p[..., [1, 0, 2]] + 33.33)).sum(-1, keepdims=True)
    return ((p[..., 0] + p[..., 1]) * p[..., 2]) % 1.0

def _noise(p):
    i = np.floor(p)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) * (f[..., 2] if dz else 1 - f[..., 2])
                out = out + w * _hash(i + np.array([dx, dy, dz], np.float64))
    return out

def _blob(p):
    warp = np.stack([_noise(p * 2.3), _noise(p * 2.3 + 7), _noise(p * 2.3 + 13)], -1)
    p = p + (warp - .5) * 1.1
    return _noise(p) * .72 + _noise(p * 3.1) * .28

def camo(pos, scale, brown=BROWN):
    """O tom (sRGB) de cada ponto de pos (N x 3, metros)."""
    p = pos.astype(np.float64) * np.array([1.0, 1.6, 1.0]) / scale
    out = np.tile(OLIVE, (len(p), 1))
    for tone, at, mul, off in ((brown, .55, 1.0, 20), (SAND, .64, 1.3, 50), (BLACK, .62, 1.15, 90)):
        m = np.clip((_blob(p * mul + off) - at) / EDGE + .5, 0, 1)[:, None].astype(np.float32)
        out = out * (1 - m) + tone * m
    return out


# ---------------------------------------------------------------- o .glb
CT = {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}

def git_bytes(name):
    return subprocess.run(["git", "cat-file", "blob", ORIGINAL[name]], cwd=ROOT, capture_output=True, check=True).stdout

def read_glb(data):
    n = struct.unpack("<I", data[12:16])[0]
    doc = json.loads(data[20:20 + n])
    o = 20 + n
    size = struct.unpack("<I", data[o:o + 4])[0]
    blob = data[o + 8:o + 8 + size]
    views = [blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in doc["bufferViews"]]
    return doc, views

def write_glb(path, doc, views):
    blob = bytearray()
    for v, data in zip(doc["bufferViews"], views):
        blob += b"\0" * (-len(blob) % 4)
        v["buffer"], v["byteOffset"], v["byteLength"] = 0, len(blob), len(data)
        blob += data
    blob += b"\0" * (-len(blob) % 4)
    doc["buffers"] = [{"byteLength": len(blob)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(blob))
        + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))

def accessor(doc, views, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    t, nc = np.dtype(CT[a["componentType"]]), NC[a["type"]]
    size = t.itemsize * nc
    stride = v.get("byteStride", size)
    raw = np.frombuffer(views[a["bufferView"]], np.uint8)
    at = a.get("byteOffset", 0) + np.arange(a["count"])[:, None] * stride + np.arange(size)[None, :]
    return np.frombuffer(raw[at].tobytes(), t).reshape(a["count"], nc)

def add_accessor(doc, views, array, kind, component, target, bounds=False):
    doc["bufferViews"].append({"buffer": 0, "byteLength": 0, "target": target})
    views.append(array.astype(CT[component]).tobytes())
    a = {"bufferView": len(views) - 1, "componentType": component, "count": len(array), "type": kind}
    if bounds:
        a["min"], a["max"] = array.min(0).tolist(), array.max(0).tolist()
    doc["accessors"].append(a)
    return len(doc["accessors"]) - 1

def image_of(doc, views, i):
    return Image.open(io.BytesIO(views[doc["images"][i]["bufferView"]]))

def set_image(doc, views, i, rgb, fmt="PNG"):
    """Troca a imagem i por rgb (H x W x 3, 0 a 1). JPEG sai sem perfil de cor: o Godot não abre JPEG com ICC."""
    out = io.BytesIO()
    Image.fromarray((np.clip(rgb, 0, 1) * 255 + .5).astype(np.uint8)).save(out, fmt, **({"quality": 90} if fmt == "JPEG" else {}))
    views[doc["images"][i]["bufferView"]] = out.getvalue()
    doc["images"][i]["mimeType"] = "image/png" if fmt == "PNG" else "image/jpeg"

def rgb01(image):
    return np.asarray(image.convert("RGB"), np.float32) / 255

def lum(rgb):
    return rgb @ np.array([.299, .587, .114], np.float32)


# ---------------------------------------------------------------- posição de cada ponto da textura
def raster(tri_uv, tri_pos, tri_label, size):
    """Para cada ponto de uma textura size=(W, H): a posição no modelo e o rótulo do triângulo que o usa (0 = nenhum).
    As beiradas se espalham alguns pontos para fora, para a borda não puxar a cor de longe."""
    W, H = size
    pos = np.zeros((H, W, 3), np.float32)
    label = np.zeros((H, W), np.int32)
    for slack in (1.0, 0.0):   # primeiro com folga de um ponto, depois o que é de fato de cada triângulo
        for uv, p, lab in zip(tri_uv, tri_pos, tri_label):
            q = uv * (W, H)
            det = (q[1, 1] - q[2, 1]) * (q[0, 0] - q[2, 0]) + (q[2, 0] - q[1, 0]) * (q[0, 1] - q[2, 1])
            if abs(det) < 1e-9:
                continue
            x0, y0 = np.floor(q.min(0) - slack).astype(int)
            x1, y1 = np.ceil(q.max(0) + slack).astype(int)
            xs, ys = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
            l0 = ((q[1, 1] - q[2, 1]) * (xs - q[2, 0]) + (q[2, 0] - q[1, 0]) * (ys - q[2, 1])) / det
            l1 = ((q[2, 1] - q[0, 1]) * (xs - q[2, 0]) + (q[0, 0] - q[2, 0]) * (ys - q[2, 1])) / det
            ls = np.stack([l0, l1, 1 - l0 - l1], -1)
            # a folga de cada canto, em coordenada baricêntrica (um ponto de distância do lado oposto)
            sides = np.array([np.linalg.norm(q[(k + 2) % 3] - q[(k + 1) % 3]) for k in range(3)])
            inside = (ls >= -(slack * sides / abs(det) + 1e-4)).all(-1)
            if not inside.any():
                continue
            ix, iy = np.floor(xs[inside]).astype(int) % W, np.floor(ys[inside]).astype(int) % H
            pos[iy, ix] = np.clip(ls[inside], 0, 1) @ p
            label[iy, ix] = lab
    for _ in range(6):
        for shift, ax in ((1, 0), (-1, 0), (1, 1), (-1, 1)):
            take = (label == 0) & (np.roll(label, shift, ax) != 0)
            pos[take] = np.roll(pos, shift, ax)[take]
            label[take] = np.roll(label, shift, ax)[take]
    return pos, label

def triangles(doc, views, prim):
    a = prim["attributes"]
    index = accessor(doc, views, prim["indices"]).reshape(-1, 3).astype(int)
    return index, accessor(doc, views, a["POSITION"]), accessor(doc, views, a["TEXCOORD_0"])

def components(index, position):
    """A que peça solta cada triângulo pertence (vértices no mesmo lugar contam como um só)."""
    _, weld = np.unique(np.round(position, 4), axis=0, return_inverse=True)
    weld = weld.ravel()
    parent = np.arange(weld.max() + 1)
    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    for t in index:
        root = find(weld[t[0]])
        for k in t[1:]:
            parent[find(weld[k])] = root
    return np.array([find(weld[t[0]]) for t in index])


# ---------------------------------------------------------------- soldado (jogador, atirador e piloto)
FABRIC_TRIS = (4308, 1336, 648, 564)   # peças de pano do material 0: calça, mangas, gola e a máscara do rosto

def soldier():
    path = "assets/models/soldier2/soldado.glb"
    doc, views = read_glb(git_bytes("soldado"))
    for slot, prim in enumerate(doc["meshes"][0]["primitives"]):
        texture = doc["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
        image = doc["textures"][texture]["source"]
        rgb = rgb01(image_of(doc, views, image))
        H, W = rgb.shape[:2]
        index, position, uv = triangles(doc, views, prim)
        comp = components(index, position)
        ids, part, count = np.unique(comp, return_inverse=True, return_counts=True)
        fabric_part = np.array([slot == 0 and c in FABRIC_TRIS for c in count])
        pos, label = raster(uv[index], position[index], part.ravel() + 1, (W, H))
        light = lum(rgb)
        fabric = np.concatenate([[False], fabric_part])[label]
        out = rgb.copy()
        if fabric.any():
            # o desenho de quadradinhos some na mediana e no borrão; as dobras, que são maiores, ficam
            flat = np.where(fabric, light, np.median(light[fabric]))
            soft = Image.fromarray((flat * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(2))
            fold = np.asarray(soft, np.float32) / 255
            shade = np.clip(fold / np.median(fold[fabric]), .35, 1.4)[fabric]
            out[fabric] = np.minimum(camo(pos[fabric], SCALE_SOLDIER, SOLDIER_BROWN) * shade[:, None] * CLOTH_GAIN, SAND)   # a areia não estoura
        for k, is_fabric in enumerate(fabric_part):
            own = label == k + 1
            if is_fabric or not own.any():
                continue
            middle = np.median(light[own])
            if middle < .05:   # o que é preto (cinto, armação, óculos) continua preto
                continue
            out[own] = GEAR * GEAR_GAIN * np.clip((light[own] / middle) ** .5, .4, 1.5)[:, None]
        set_image(doc, views, image, out)
        # o modelo vinha a 80%: a 100% o soldado continua fácil de achar no mato e à noite
        doc["materials"][prim["material"]]["pbrMetallicRoughness"]["baseColorFactor"] = [1, 1, 1, 1]
    write_glb(ROOT / path, doc, views)


# ---------------------------------------------------------------- helicóptero e caça (só trocam a imagem)
def paint_air(doc, views, image, original, material, dark, light_at, fmt):
    """A tinta cinza de fora (pouca cor e clara o bastante) vira camuflado; o metal escuro, o preto e as peças coloridas
    ficam. As linhas de chapa e a sujeira vêm do brilho do original. Os dois lados usam |x|: onde a textura é
    espelhada, o mesmo ponto serve aos dois sem emenda."""
    size = image_of(doc, views, image).size
    rgb = rgb01(Image.open(original).convert("RGB").resize(size, Image.LANCZOS))
    W, H = size
    tri_uv, tri_pos = [], []
    for mesh in doc["meshes"]:
        for prim in mesh["primitives"]:
            if doc["materials"][prim["material"]]["name"] == material:
                index, position, uv = triangles(doc, views, prim)
                tri_uv += list(uv[index])
                tri_pos += list(position[index])
    pos, label = raster(tri_uv, tri_pos, np.ones(len(tri_uv), int), size)
    pos[..., 0] = np.abs(pos[..., 0])
    mx, mn = rgb.max(-1), rgb.min(-1)
    light = lum(rgb)
    sat = np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-6), 0)
    paint = np.clip((.22 - sat) / .08, 0, 1) * np.clip((light - dark) / (light_at - dark), 0, 1) * (label > 0)
    ref = np.median(light[paint > .9])
    at = paint > 0
    out = rgb.copy()
    # um pouco abaixo do tom cheio: a pintura lisa do céu aberto ficava clara demais, a areia parecia branca
    tone = camo(pos[at], SCALE_AIR) * np.clip((light[at] / ref) ** .8, .2, 1.1)[:, None] * .82
    out[at] = rgb[at] * (1 - paint[at][:, None]) + tone * paint[at][:, None]
    set_image(doc, views, image, out, fmt)

def dim_decals(doc, views, material, ceiling=.27):
    """As letras e plaquinhas do pacote (imagem com transparência) continuam, mas as claras viravam retângulos quase
    brancos no camuflado (no azul ficavam escuras): nenhum ponto passa de ceiling."""
    pbr = next(m for m in doc["materials"] if m["name"] == material)["pbrMetallicRoughness"]
    image = doc["textures"][pbr["baseColorTexture"]["index"]]["source"]
    rgba = np.array(image_of(doc, views, image).convert("RGBA"))
    rgba[..., :3] = np.minimum(rgba[..., :3], int(ceiling * 255))
    out = io.BytesIO()
    Image.fromarray(rgba).save(out, "PNG")
    views[doc["images"][image]["bufferView"]] = out.getvalue()

def helicopter():
    doc, views = read_glb(git_bytes("helicoptero"))
    image = next(n for n, i in enumerate(doc["images"]) if i["name"].startswith("uh1y_fora"))
    doc["images"][image]["name"] = "uh1y_fora_camo_selva"
    paint_air(doc, views, image, DOWN / "resgate-helicoptero/uh-1y-venom/textures/Tex_0018_1_dds_baseColor.png",
        "Tex_0018_1_dds", .08, .18, "PNG")
    dim_decals(doc, views, "Material__3")
    write_glb(ROOT / "assets/resgate/uh1y_camo_selva.glb", doc, views)

def jet():
    doc, views = read_glb(git_bytes("caca"))
    image = [i["name"] for i in doc["images"]].index("caca_pele_camuflada")
    paint_air(doc, views, image, DOWN / "resgate-helicoptero/f-35a/textures/mat_4_baseColor.jpeg", "mat_4", .08, .16, "JPEG")
    write_glb(ROOT / "assets/resgate/f35_camo_selva.glb", doc, views)


# ---------------------------------------------------------------- caminhonete e caminhão (textura própria, sem repetir)
def unwrap(index, position, size, pad=3):
    """Abre os triângulos numa textura quadrada sem sobrepor: cada pedaço ligado que olha para o mesmo lado vira uma
    ilha. Devolve, por canto de triângulo, o vértice de origem, e os novos vértices e UVs."""
    tri = position[index]
    normal = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    axis = np.abs(normal).argmax(1)
    side = axis * 2 + (normal[np.arange(len(tri)), axis] < 0)
    charts = []
    for s in range(6):
        ids = np.nonzero(side == s)[0]
        if len(ids) == 0:
            continue
        comp = components(index[ids], position)
        charts += [(s // 2, ids[comp == c]) for c in np.unique(comp)]
    boxes = []
    for axis_of, ids in charts:
        keep = [a for a in (0, 1, 2) if a != axis_of]
        if keep == [1, 2]:
            keep = [2, 1]
        flat = tri[ids][:, :, keep]
        low = flat.reshape(-1, 2).min(0)
        boxes.append((flat - low, flat.reshape(-1, 2).max(0) - low))

    def pack(density):
        order = sorted(range(len(boxes)), key=lambda i: -boxes[i][1][1])
        x = y = row = 0
        at = [None] * len(boxes)
        for i in order:
            w, h = np.ceil(boxes[i][1] * density).astype(int) + 2 * pad
            if x + w > size:
                x, y, row = 0, y + row, 0
            if w > size or y + h > size:
                return None
            at[i] = (x + pad, y + pad)
            x, row = x + w, max(row, h)
        return at

    low, high = 1.0, 2000.0
    for _ in range(30):
        mid = (low + high) / 2
        low, high = (mid, high) if pack(mid) else (low, mid)
    at = pack(low)
    corner_uv = np.zeros((len(index), 3, 2))
    corner_chart = np.zeros(len(index), int)
    for i, (_, ids) in enumerate(charts):
        corner_uv[ids] = (boxes[i][0] * low + at[i]) / size
        corner_chart[ids] = i
    keys = np.stack([index.ravel(), np.repeat(corner_chart, 3)], 1)
    _, first, inverse = np.unique(keys, axis=0, return_index=True, return_inverse=True)
    return inverse.ravel().reshape(-1, 3), index.ravel()[first], corner_uv.reshape(-1, 2)[first]

def new_primitive(doc, views, prim, index, size, material):
    """Uma primitiva com os triângulos dados de prim, UV própria, e o camuflado assado para ela."""
    a = prim["attributes"]
    position = accessor(doc, views, a["POSITION"])
    normal = accessor(doc, views, a["NORMAL"])
    new_index, source, uv = unwrap(index, position, size)
    p = position[source]
    pos, label = raster(uv[new_index], p[new_index], np.ones(len(new_index), int), (size, size))
    rgb = np.tile(OLIVE, (size, size, 1))
    rgb[label > 0] = camo(pos[label > 0], SCALE_CAR)
    attributes = {"POSITION": add_accessor(doc, views, p, "VEC3", 5126, 34962, True),
        "NORMAL": add_accessor(doc, views, normal[source], "VEC3", 5126, 34962),
        "TEXCOORD_0": add_accessor(doc, views, uv, "VEC2", 5126, 34962)}
    indices = add_accessor(doc, views, new_index.reshape(-1, 1), "SCALAR", 5125, 34963)
    return {"attributes": attributes, "indices": indices, "material": material}, rgb

def pickup():
    path = "assets/models/arena/Vehicle_Pickup.glb"
    doc, views = read_glb(git_bytes("caminhonete"))
    material = next(n for n, m in enumerate(doc["materials"]) if m["name"].startswith("Camo"))
    doc["materials"][material]["name"] = "CamoSelva"
    image = next(n for n, i in enumerate(doc["images"]) if i["name"].startswith("Camo"))
    doc["images"][image]["name"] = "CamoSelva"
    size = image_of(doc, views, image).size[0]
    for mesh in doc["meshes"]:
        for n, prim in enumerate(mesh["primitives"]):
            if prim["material"] == material:
                index = accessor(doc, views, prim["indices"]).reshape(-1, 3).astype(int)
                mesh["primitives"][n], rgb = new_primitive(doc, views, prim, index, size, material)
                set_image(doc, views, image, rgb)
    compact(doc, views)
    write_glb(ROOT / path, doc, views)

# as cores da paleta do kit que são lataria (o resto é pneu, vidro, calota, grade e bagageiro)
TRUCK_PAINT = [(88, 88, 88), (90, 75, 62), (104, 122, 101), (117, 122, 106), (139, 117, 94), (146, 60, 18),
    (147, 158, 62), (151, 156, 130), (192, 191, 188), (199, 207, 179)]

def plow_of(index, position):
    """Os triângulos das peças soltas que formam a pá: ficam todas na frente (+z), abaixo do para-brisa."""
    comp = components(index, position)
    out = np.zeros(len(index), bool)
    for c in np.unique(comp):
        p = position[index[comp == c]].reshape(-1, 3)
        if p[:, 2].min() >= 1.4 and p[:, 2].max() >= 2.15 and p[:, 1].max() <= 1.6:
            out[comp == c] = True
    return out

def truck():
    doc = json.loads((DOWN / "zombie-apocalypse-kit/Vehicles/glTF/Vehicle_Truck_Armored.gltf").read_text())
    blob = base64.b64decode(doc["buffers"][0]["uri"].split(",", 1)[1])
    views = [blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in doc["bufferViews"]]
    atlas = np.asarray(image_of(doc, views, 0).convert("RGB"))
    names = [m["name"] for m in doc["materials"]]
    doc["materials"][names.index("BrakeLight")] = {"name": "LanternaTraseira", "doubleSided": True, "pbrMetallicRoughness":
        {"baseColorFactor": [.162, .007, .006, 1], "metallicFactor": 0, "roughnessFactor": .4}}
    doc["materials"][names.index("Headlights")] = {"name": "FarolApagado", "doubleSided": True, "pbrMetallicRoughness":
        {"baseColorFactor": [.089, .102, .133, 1], "metallicFactor": 0, "roughnessFactor": .25}}
    size = 1024
    doc["materials"].append({"name": "CamoSelva", "doubleSided": True, "pbrMetallicRoughness":
        {"baseColorTexture": {"index": len(doc["textures"])}, "metallicFactor": 0, "roughnessFactor": .85}})
    doc["textures"].append({"sampler": 0, "source": len(doc["images"])})
    mesh = next(m for m in doc["meshes"] if len(m["primitives"]) > 1)
    body = next(p for p in mesh["primitives"] if p["material"] == names.index("Atlas"))
    index, position, uv = triangles(doc, views, body)
    mid = uv[index].mean(1) % 1
    color = atlas[(mid[:, 1] * atlas.shape[0]).astype(int), (mid[:, 0] * atlas.shape[1]).astype(int)]
    painted = (color[:, None, :] == np.array(TRUCK_PAINT)[None]).all(2).any(1)
    camo_material = len(doc["materials"]) - 1
    # a pá de aço da frente (a chapa inclinada com rebites e a lâmina com nervuras) fica na cor original do pacote
    # (decisão final do Lucas, 23/12)
    plow = plow_of(index, position)
    camo_prim, rgb = new_primitive(doc, views, body, index[painted & ~plow], size, camo_material)
    body["indices"] = add_accessor(doc, views, index[~painted | plow].reshape(-1, 1), "SCALAR", 5125, 34963)
    mesh["primitives"].append(camo_prim)
    doc["bufferViews"].append({"buffer": 0, "byteLength": 0})
    views.append(b"")
    doc["images"].append({"name": "CamoSelva", "mimeType": "image/png", "bufferView": len(views) - 1})
    set_image(doc, views, len(doc["images"]) - 1, rgb)
    compact(doc, views)
    write_glb(ROOT / "assets/models/arena/caminhao_militar.glb", doc, views)

def compact(doc, views):
    """Joga fora os acessores e blocos que ninguém mais usa (a geometria trocada)."""
    used = []
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            used += list(p["attributes"].values()) + [p["indices"]]
    for skin in doc.get("skins", []):
        used.append(skin["inverseBindMatrices"])
    for anim in doc.get("animations", []):
        for s in anim["samplers"]:
            used += [s["input"], s["output"]]
    used = sorted(set(used))
    new = {old: i for i, old in enumerate(used)}
    for mesh in doc["meshes"]:
        for p in mesh["primitives"]:
            p["attributes"] = {k: new[v] for k, v in p["attributes"].items()}
            p["indices"] = new[p["indices"]]
    doc["accessors"] = [doc["accessors"][i] for i in used]
    keep = sorted({a["bufferView"] for a in doc["accessors"]} | {i["bufferView"] for i in doc["images"]})
    new = {old: i for i, old in enumerate(keep)}
    for item in doc["accessors"] + doc["images"]:
        item["bufferView"] = new[item["bufferView"]]
    doc["bufferViews"] = [doc["bufferViews"][i] for i in keep]
    views[:] = [views[i] for i in keep]


if __name__ == "__main__":
    import sys
    parts = {"soldado": soldier, "helicoptero": helicopter, "caca": jet, "caminhonete": pickup, "caminhao": truck}
    for name in sys.argv[1:] or parts:
        parts[name]()
        print("pintado:", name)
