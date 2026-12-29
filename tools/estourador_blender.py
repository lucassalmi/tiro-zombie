"""Trata o modelo "The Bloated One" para virar o infectado estourador (plano 28, Tarefa 1).

blender --background --python tools/estourador_blender.py

Sai: saidas/zumbi/para-mixamo/zumbi_estourador.zip (e .fbx de reserva) e
saidas/zumbi/texturas-prontas/estourador/pele_{cor,normal,aspereza,mascara}.png
Máscara: vermelho = onde incha, verde = onde brilha.
"""
import bpy, bmesh, math, os, random, zipfile
import numpy as np
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

ROOT = "C:/Zombie"
SOURCE = ROOT + "/downloads/estourador/original/scene.gltf"
TEXTURES = ROOT + "/saidas/zumbi/texturas-prontas/estourador"
FBX = ROOT + "/saidas/zumbi/para-mixamo/zumbi_estourador.fbx"
WORK = ROOT + "/saidas/zumbi/estourador.blend"

HEIGHT = 1.80
TRIANGLES = 15000
SIZE = 1024

# Bolsas de esporo: (alvo dentro do corpo, direção de fora, raio, altura). Frente é -Y.
SACS = [
    ((0.11, 0.0, 1.12), (0.55, -1.0, 0.25), 0.095, 0.062),
    ((0.14, 0.0, 0.98), (1.0, -0.75, 0.0), 0.060, 0.040),
    ((0.03, 0.0, 1.22), (0.1, -1.0, 0.55), 0.045, 0.030),
    ((-0.13, 0.0, 0.93), (-0.9, -0.8, -0.1), 0.070, 0.046),
    ((-0.07, 0.0, 1.20), (-0.35, -1.0, 0.5), 0.032, 0.022),
    ((0.05, 0.0, 1.30), (0.35, 1.0, 0.15), 0.085, 0.058),
    ((-0.07, 0.0, 1.20), (-0.5, 1.0, 0.0), 0.060, 0.040),
    ((0.02, 0.0, 1.10), (0.0, 1.0, -0.1), 0.040, 0.028),
    ((0.18, 0.0, 1.47), (0.3, 0.25, 1.0), 0.090, 0.070),
    ((0.12, 0.0, 1.45), (-0.05, 0.7, 1.0), 0.055, 0.042),
    ((0.24, 0.0, 1.47), (0.3, -0.2, 1.0), 0.040, 0.030),
]
SMALL_PER_SAC = 4
VEINS_PER_SAC = 7


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def fbm(points, scale, seed):
    off = Vector((seed * 7.31, seed * 3.17, seed * 5.53))
    return np.array([noise.fractal(Vector(p) * scale + off, 1.0, 2.0, 3) for p in points], dtype=np.float32) * 0.5 + 0.5


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SOURCE)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    for o in list(bpy.context.scene.objects):
        if o != body:
            bpy.data.objects.remove(o)
    body.data.transform(body.matrix_world)
    body.matrix_world = Matrix.Identity(4)
    body.data.transform(Matrix.Rotation(math.radians(-90), 4, "Z"))  # o rosto para -Y
    co = np.array([v.co for v in body.data.vertices])
    lo, hi = co.min(0), co.max(0)
    k = HEIGHT / (hi[2] - lo[2])
    body.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bm.to_mesh(body.data)
    bm.free()
    body.name = "alto"
    return body


def surface_point(tree, target, outward):
    d = Vector(outward).normalized()
    hit, normal, _i, _d = tree.ray_cast(Vector(target) + d * 1.5, -d)
    if hit is None:
        hit, normal, _i, _d = tree.find_nearest(Vector(target))
    return hit, normal


def grow(body):
    """Deforma o corpo pesado e devolve as máscaras por vértice."""
    rng = random.Random(28)
    mesh = body.data
    n = len(mesh.vertices)
    co = np.empty(n * 3, dtype=np.float32)
    mesh.vertices.foreach_get("co", co)
    co = co.reshape(n, 3)
    normals = np.array([v.normal for v in mesh.vertices], dtype=np.float32)
    tree = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())

    blobs = []  # (centro, raio, altura)
    for target, outward, radius, height in SACS:
        hit, normal = surface_point(tree, target, outward)
        blobs.append((hit, radius, height))
        side = normal.orthogonal().normalized()
        for i in range(SMALL_PER_SAC):
            turn = Matrix.Rotation(rng.uniform(0, math.tau), 3, normal)
            near = hit + turn @ side * radius * rng.uniform(0.85, 1.7)
            p, _n, _i, _d = tree.find_nearest(near)
            r = radius * rng.uniform(0.16, 0.38)
            blobs.append((p, r, r * rng.uniform(0.6, 0.85)))

    sac = np.zeros(n, np.float32)
    rim = np.zeros(n, np.float32)
    lift = np.zeros(n, np.float32)
    halo = np.zeros(n, np.float32)
    tip = np.zeros(n, np.float32)  # 0 na base da bolsa, 1 no alto
    lumps = fbm(co, 38.0, 1)
    for center, radius, height in blobs:
        d = np.linalg.norm(co - np.array(center, np.float32), axis=1)
        d = d * (0.94 + 0.12 * lumps)  # borda um pouco irregular
        q = np.clip(d / radius, 0.0, 1.0)
        dome = np.sqrt(np.clip(1.0 - q * q, 0.0, 1.0)) * smooth(1.0, 0.82, q)
        lift = np.maximum(lift, dome * height)
        tip = np.maximum(tip, dome)
        sac = np.maximum(sac, smooth(1.0, 0.72, q))
        rim = np.maximum(rim, smooth(0.7, 0.92, d / radius) * smooth(1.35, 1.0, d / radius))
        halo = np.maximum(halo, smooth(2.3, 0.9, d / radius))

    # veias: caminhos que saem das bolsas grandes, grudados na pele
    points, widths = [], []
    for target, outward, radius, height in SACS:
        hit, normal = surface_point(tree, target, outward)
        for i in range(VEINS_PER_SAC):
            heading = Matrix.Rotation(math.tau * i / VEINS_PER_SAC + rng.uniform(-0.3, 0.3), 3, normal) @ normal.orthogonal().normalized()
            p = hit + heading * radius * 0.7
            length = rng.randint(30, 65)
            for s in range(length):
                q, qn, _i, _d = tree.find_nearest(p)
                if q is None:
                    break
                heading = (heading - qn * heading.dot(qn)).normalized()
                heading = (Matrix.Rotation(rng.uniform(-0.45, 0.45), 3, qn) @ heading).normalized()
                p = q + heading * 0.006
                points.append(q.copy())
                widths.append(0.0062 * (1.0 - s / length) + 0.0018)
                if rng.random() < 0.03:
                    heading = Matrix.Rotation(rng.choice((-1.0, 1.0)), 3, qn) @ heading
    kd = KDTree(len(points))
    for i, p in enumerate(points):
        kd.insert(p, i)
    kd.balance()
    vein = np.zeros(n, np.float32)
    for i in range(n):
        _p, idx, d = kd.find(co[i])
        if d < widths[idx]:
            vein[i] = 1.0 - (d / widths[idx]) ** 2
    vein *= 1.0 - sac * 0.25

    # calça: da cintura (mais baixa na frente, por causa da barriga) até a barra rasgada
    y = co[:, 1]
    waist = 0.80 + 0.19 * smooth(-0.10, 0.10, y) + (fbm(co, 22.0, 2) - 0.5) * 0.05
    hem = np.where(co[:, 0] > 0, 0.30, 0.47) + (fbm(co, 14.0, 3) - 0.5) * 0.22 + (fbm(co, 70.0, 4) - 0.5) * 0.10
    pants = (co[:, 2] < waist) & (co[:, 2] > hem) & (np.abs(co[:, 0]) < 0.34)
    holes = (fbm(co, 17.0, 5) > 0.73) & (co[:, 2] < 0.72)
    pants = (pants & ~holes).astype(np.float32)
    waistband = pants * smooth(0.035, 0.012, waist - co[:, 2])
    folds = fbm(co * np.array((1.0, 1.0, 4.0), np.float32), 5.0, 6)  # vincos deitados

    # crostas de fungo: em volta das bolsas, num lado da cabeça e do ombro
    patches = fbm(co, 9.0, 7)
    head = smooth(0.14, 0.02, np.linalg.norm(co - np.array((0.09, 0.02, 1.76), np.float32), axis=1))
    fungus = smooth(0.52, 0.66, patches * 0.75 + halo * 0.22 + head * 0.35) * np.maximum(halo, head)
    fungus *= (1.0 - sac) * (1.0 - pants)
    bumps = fbm(co, 95.0, 8)

    offset = lift * (1.0 - pants * 0.7)
    offset += vein * 0.0035 * (1.0 - pants)
    offset += fungus * (0.002 + np.clip(bumps - 0.45, 0, 1) * 0.022)
    offset += pants * (0.008 + (folds - 0.5) * 0.009 + waistband * 0.006)
    co = co + normals * offset[:, None]
    mesh.vertices.foreach_set("co", co.ravel())
    mesh.update()

    # onde incha (empurrar a partir do meio da barriga, não pela normal); onde brilha: as bolsas e as veias perto delas
    belly = smooth(0.34, 0.12, np.linalg.norm((co - np.array((0.0, -0.13, 1.04), np.float32)) * np.array((0.9, 1.0, 1.1), np.float32), axis=1))
    swell = np.clip(np.maximum(belly, sac * 0.35) * (1.0 - pants * 0.8), 0, 1)  # a barriga infla; as bolsas vão junto, pouco
    glow = np.clip(sac * (0.55 + 0.45 * fbm(co, 45.0, 9)) + vein * halo * 0.7, 0, 1) * (1.0 - pants)

    return {
        "sac": sac, "tip": tip, "rim": rim * (1.0 - sac * 0.7), "vein": vein, "pants": pants, "fungus": fungus,
        "bruise": np.clip(halo * fbm(co, 13.0, 10) * 1.3, 0, 1), "swell": swell, "glow": glow,
        "mottle": fbm(co, 7.0, 11), "blotch": fbm(co, 24.0, 12), "grain": fbm(co, 120.0, 13),
        "stretch": smooth(0.68, 0.80, fbm(co * np.array((3.2, 1.0, 0.55), np.float32), 13.0, 14)) * belly * (1.0 - sac),
    }


def store(body, masks):
    for name, values in masks.items():
        attr = body.data.attributes.new(name, "FLOAT", "POINT")
        attr.data.foreach_set("value", values.astype(np.float32))


class Nodes:
    """Atalho para montar o material do corpo pesado."""
    def __init__(self, mat):
        self.tree = mat.node_tree

    def add(self, kind, **props):
        node = self.tree.nodes.new(kind)
        for k, v in props.items():
            setattr(node, k, v)
        return node

    def link(self, a, b):
        self.tree.links.new(a, b)

    def attr(self, name):
        return self.add("ShaderNodeAttribute", attribute_name=name).outputs["Fac"]

    def scaled(self, socket, k):
        node = self.add("ShaderNodeMath", operation="MULTIPLY")
        node.use_clamp = True
        self.link(socket, node.inputs[0])
        node.inputs[1].default_value = k
        return node.outputs[0]

    def mix(self, a, b, fac, blend="MIX"):
        node = self.add("ShaderNodeMix", data_type="RGBA", blend_type=blend)
        node.clamp_factor = True
        if isinstance(fac, float):
            node.inputs[0].default_value = fac
        else:
            self.link(fac, node.inputs[0])
        for socket, value in ((node.inputs[6], a), (node.inputs[7], b)):
            if isinstance(value, tuple):
                socket.default_value = (*[srgb(c) for c in value], 1.0)
            else:
                self.link(value, socket)
        return node.outputs[2]

    def value_mix(self, a, b, fac):
        node = self.add("ShaderNodeMix", data_type="FLOAT")
        self.link(fac, node.inputs[0])
        if isinstance(a, float):
            node.inputs[2].default_value = a
        else:
            self.link(a, node.inputs[2])
        node.inputs[3].default_value = b
        return node.outputs[0]


def srgb(c):
    c /= 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def paint(body):
    """Monta as cores e a aspereza por cima da textura original. Devolve (cor, aspereza, máscara)."""
    mat = body.data.materials[0]
    n = Nodes(mat)
    bsdf = next(x for x in n.tree.nodes if x.type == "BSDF_PRINCIPLED")
    original = bsdf.inputs["Base Color"].links[0].from_socket

    skin = n.mix(original, (182, 188, 146), 0.75, "MULTIPLY")
    skin = n.mix(skin, (146, 150, 122), n.scaled(n.attr("mottle"), 0.55))
    dark = n.add("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
    n.link(n.attr("blotch"), dark.inputs["Value"])
    dark.inputs["From Min"].default_value = 0.55
    dark.inputs["From Max"].default_value = 0.72
    skin = n.mix(skin, (86, 74, 78), n.scaled(dark.outputs[0], 0.6))
    skin = n.mix(skin, (105, 58, 82), n.scaled(n.attr("bruise"), 0.85))
    skin = n.mix(skin, (112, 66, 82), n.scaled(n.attr("stretch"), 0.6))
    skin = n.mix(skin, (70, 52, 80), n.scaled(n.attr("vein"), 0.8))
    skin = n.mix(skin, (96, 24, 22), n.scaled(n.attr("rim"), 0.95))
    # bolsa inflamada: vermelha escura na base, esverdeada no meio, clara no alto, com veias por cima
    pus = n.mix((98, 38, 36), (116, 122, 46), n.scaled(n.attr("tip"), 1.7))
    high_tip = n.add("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
    n.link(n.attr("tip"), high_tip.inputs["Value"])
    high_tip.inputs["From Min"].default_value = 0.7
    high_tip.inputs["From Max"].default_value = 1.0
    pus = n.mix(pus, (182, 180, 94), high_tip.outputs[0])
    pus = n.mix(pus, (74, 78, 26), n.scaled(n.attr("blotch"), 0.65))
    pus = n.mix(pus, (86, 34, 48), n.scaled(n.attr("vein"), 0.9))
    skin = n.mix(skin, pus, n.attr("sac"))
    crust = n.mix((128, 122, 88), (182, 176, 132), n.attr("grain"))
    crust = n.mix(crust, (74, 70, 44), n.scaled(n.attr("blotch"), 0.6))
    skin = n.mix(skin, crust, n.attr("fungus"))
    cloth = n.mix((46, 56, 68), (78, 90, 104), n.attr("mottle"))  # brim velho
    cloth = n.mix(cloth, (54, 44, 32), n.scaled(dark.outputs[0], 0.4))  # sujeira
    cloth = n.mix(cloth, (108, 116, 124), n.scaled(n.attr("grain"), 0.25))
    color = n.mix(skin, cloth, n.attr("pants"))

    rough = n.value_mix(0.52, 0.62, n.attr("mottle"))
    rough = n.value_mix(rough, 0.24, n.attr("sac"))
    rough = n.value_mix(rough, 0.85, n.attr("fungus"))
    rough = n.value_mix(rough, 0.92, n.attr("pants"))

    mask = n.add("ShaderNodeCombineColor")
    n.link(n.attr("swell"), mask.inputs[0])
    n.link(n.attr("glow"), mask.inputs[1])
    mask.inputs[2].default_value = 0.0

    # relevo fino por cima do original: poros na pele, trama no pano
    bump = n.add("ShaderNodeBump")
    bump.inputs["Distance"].default_value = 0.003
    bump.inputs["Strength"].default_value = 0.6
    n.link(n.attr("grain"), bump.inputs["Height"])
    if bsdf.inputs["Normal"].is_linked:
        n.link(bsdf.inputs["Normal"].links[0].from_socket, bump.inputs["Normal"])
    n.link(bump.outputs[0], bsdf.inputs["Normal"])
    n.link(color, bsdf.inputs["Base Color"])
    for name, value in (("Metallic", 0.0),):
        for l in list(bsdf.inputs[name].links):
            n.tree.links.remove(l)
        bsdf.inputs[name].default_value = value
    n.link(rough, bsdf.inputs["Roughness"])
    return color, rough, mask.outputs[0], bsdf


def lighten(high):
    """A cópia leve: ~15 mil triângulos, mapa de UV novo."""
    low = high.copy()
    low.data = high.data.copy()
    low.name = "estourador"
    bpy.context.scene.collection.objects.link(low)
    group = low.vertex_groups.new(name="detalhe")  # peso alto = pode reduzir mais
    for v in low.data.vertices:
        head = v.co.z > 1.55 and abs(v.co.x) < 0.2
        hand = abs(v.co.x) > 0.68
        group.add([v.index], 0.35 if head or hand else 1.0, "REPLACE")
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    tris = sum(len(p.vertices) - 2 for p in low.data.polygons)
    mod = low.modifiers.new("d", "DECIMATE")
    mod.ratio = TRIANGLES / tris
    mod.vertex_group = "detalhe"
    mod.vertex_group_factor = 1.0
    bpy.ops.object.modifier_apply(modifier="d")
    low.vertex_groups.clear()
    while low.data.uv_layers:
        low.data.uv_layers.remove(low.data.uv_layers[0])
    low.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth()
    low.data.materials.clear()
    return low


def bake(high, low, color, rough, mask, bsdf):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.render.threads_mode = "FIXED"
    scene.render.threads = 8  # o PC esquenta
    prefs = bpy.context.preferences.addons["cycles"].preferences
    for kind in ("OPTIX", "CUDA"):
        try:
            prefs.compute_device_type = kind
        except TypeError:
            continue
        prefs.get_devices()
        if any(d.type == kind for d in prefs.devices):
            for d in prefs.devices:
                d.use = d.type == kind
            scene.cycles.device = "GPU"
            break
    scene.cycles.samples = 8

    mat = bpy.data.materials.new("Estourador")
    mat.use_nodes = True
    low.data.materials.append(mat)
    target = mat.node_tree.nodes.new("ShaderNodeTexImage")
    mat.node_tree.nodes.active = target

    high_nodes = high.data.materials[0].node_tree
    out = next(x for x in high_nodes.nodes if x.type == "OUTPUT_MATERIAL" and x.is_active_output)
    emit = high_nodes.nodes.new("ShaderNodeEmission")

    bpy.ops.object.select_all(action="DESELECT")
    high.select_set(True)
    low.select_set(True)
    bpy.context.view_layer.objects.active = low

    images = {}
    os.makedirs(TEXTURES, exist_ok=True)
    for name, source, data in (("cor", color, False), ("aspereza", rough, True), ("mascara", mask, True), ("normal", None, True)):
        image = bpy.data.images.new("pele_" + name, SIZE, SIZE, alpha=False)
        if data:
            image.colorspace_settings.name = "Non-Color"
        target.image = image
        if source is None:
            high_nodes.links.new(bsdf.outputs[0], out.inputs["Surface"])
        else:
            high_nodes.links.new(source, emit.inputs["Color"])
            high_nodes.links.new(emit.outputs[0], out.inputs["Surface"])
        bpy.ops.object.bake(type="NORMAL" if source is None else "EMIT", use_selected_to_active=True,
                            cage_extrusion=0.02, max_ray_distance=0.06, margin=8, margin_type="EXTEND")
        image.filepath_raw = f"{TEXTURES}/pele_{name}.png"
        image.file_format = "PNG"
        image.save()
        images[name] = image
    return mat, images


def dress(mat, images):
    """Material final do leve: é o que vai no FBX e nas fotos."""
    mat.node_tree.nodes.clear()
    nodes, links = mat.node_tree.nodes, mat.node_tree.links
    out = nodes.new("ShaderNodeOutputMaterial")
    bsdf = nodes.new("ShaderNodeBsdfPrincipled")
    links.new(bsdf.outputs[0], out.inputs["Surface"])
    for name, socket in (("cor", "Base Color"), ("aspereza", "Roughness"), ("normal", "Normal")):
        tex = nodes.new("ShaderNodeTexImage")
        tex.image = images[name]
        if name == "normal":
            nm = nodes.new("ShaderNodeNormalMap")
            links.new(tex.outputs[0], nm.inputs["Color"])
            links.new(nm.outputs[0], bsdf.inputs[socket])
        else:
            links.new(tex.outputs[0], bsdf.inputs[socket])


def export(low):
    """Para o Mixamo: um .zip com OBJ (não guarda esqueleto) e um FBX de reserva, os dois só com a cor."""
    mat = low.data.materials[0]
    for node in [n for n in mat.node_tree.nodes if n.type == "TEX_IMAGE" and n.image.name != "pele_cor"]:
        mat.node_tree.nodes.remove(node)
    low.name = low.data.name = "Zumbi"
    bpy.ops.object.select_all(action="DESELECT")
    low.select_set(True)
    bpy.context.view_layer.objects.active = low
    folder = os.path.dirname(FBX)
    os.makedirs(folder, exist_ok=True)
    bpy.ops.export_scene.fbx(filepath=FBX, use_selection=True, object_types={"MESH"}, path_mode="COPY",
                             embed_textures=True, apply_scale_options="FBX_SCALE_ALL", add_leaf_bones=False, bake_anim=False)
    base = os.path.splitext(FBX)[0]
    bpy.ops.wm.obj_export(filepath=base + ".obj", export_selected_objects=True, global_scale=100.0, path_mode="STRIP")
    with zipfile.ZipFile(base + ".zip", "w", zipfile.ZIP_DEFLATED) as pack:
        for ext in (".obj", ".mtl"):
            pack.write(base + ext, "zumbi_estourador" + ext)
            os.remove(base + ext)
        pack.write(TEXTURES + "/pele_cor.png", "pele_cor.png")


def main():
    high = load()
    store(high, grow(high))
    color, rough, mask, bsdf = paint(high)
    low = lighten(high)
    mat, images = bake(high, low, color, rough, mask, bsdf)
    dress(mat, images)
    bpy.data.objects.remove(high)
    export(low)
    bpy.ops.wm.save_as_mainfile(filepath=WORK)
    tris = sum(len(p.vertices) - 2 for p in low.data.polygons)
    co = np.array([v.co for v in low.data.vertices])
    print("PRONTO", tris, "triangulos", [round(float(x), 3) for x in co.min(0)], [round(float(x), 3) for x in co.max(0)])


main()
