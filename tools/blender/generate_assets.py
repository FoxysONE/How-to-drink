"""Procedural low-poly asset generator for HOW TO SALOON.

Run (from project root):
    blender -b --python tools/blender/generate_assets.py -- assets/models [asset_name ...]

Every model is rebuilt from code: edit a builder below, rerun, Godot reimports.
Blender is Z-up; the glTF exporter converts to Godot Y-up.
Convention: a model's "front" faces Blender +Y, which becomes Godot -Z (node forward).
"""
import bpy, bmesh, math, os, sys, random
from mathutils import Matrix, Vector, Euler

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(argv[0] if argv else "assets/models")
ONLY = set(argv[1:])
os.makedirs(OUT, exist_ok=True)

# Palette: see ART_DIRECTION.md. Material names are stable: Godot recolors by name.
PALETTE = {
    "wood": "6B4226", "wood_dark": "4A2C1A", "wood_light": "9C6B3F", "wood_pale": "B88A5A",
    "sand": "E8D5B0", "ochre": "C8892E", "brick": "A4452C", "sage": "8FA37E",
    "charcoal": "2B2724", "gold": "E0B54A", "cream": "EFE3C8", "metal": "55504A",
    "glass": "5E8C5A", "glass_amber": "B8732E", "lamp_glow": "FFD27A", "window_light": "F6E2B8",
    "cactus": "6E8F4E", "rock": "B9936A", "mountain": "C58A5C", "paper": "F3E9D2",
    "water": "6F8F99", "felt": "3F6B4A", "white": "F4F1EA", "coat": "8A5A35", "mane": "3A2A20", "hay": "D9B45A",
    # recolorable character slots
    "skin": "E9B994", "shirt": "EFE3C8", "pants": "4F6178", "boots": "4A2C1A",
    "hat": "C8892E", "hair": "4A3426", "vest": "A4452C", "eyes": "2B2724",
}
EMISSIVE = {"lamp_glow": 4.0, "window_light": 1.2}


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def mat(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    col = (*lin(PALETTE[name]), 1.0)
    m.diffuse_color = col
    nt = m.node_tree
    if nt:
        b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if b is None:
            b = nt.nodes.new("ShaderNodeBsdfPrincipled")
            out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None) or nt.nodes.new("ShaderNodeOutputMaterial")
            nt.links.new(b.outputs[0], out.inputs[0])
        b.inputs["Base Color"].default_value = col
        b.inputs["Roughness"].default_value = 0.35 if name.startswith("glass") else 0.9
        if name in EMISSIVE:
            b.inputs["Emission Color"].default_value = col
            b.inputs["Emission Strength"].default_value = EMISSIVE[name]
    return m


class Part:
    """Accumulates primitives into one mesh with one material slot per palette color."""

    def __init__(self, name):
        self.name, self.bm, self.mats = name, bmesh.new(), []

    def add(self, kind, material, loc=(0, 0, 0), size=(1, 1, 1), rot=(0, 0, 0), seg=8, taper=1.0, sub=1, deform=None):
        t = bmesh.new()
        if kind == "box":
            bmesh.ops.create_cube(t, size=1.0)
        elif kind in ("cyl", "cone"):
            bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=seg,
                                  radius1=0.5, radius2=0.0 if kind == "cone" else 0.5 * taper, depth=1.0)
        elif kind == "sphere":
            bmesh.ops.create_icosphere(t, subdivisions=sub, radius=0.5)
        m = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        bmesh.ops.transform(t, matrix=m, verts=t.verts)
        if deform:
            for v in t.verts:
                v.co = deform(v.co.copy())
        if material not in self.mats:
            self.mats.append(material)
        mi = self.mats.index(material)
        for f in t.faces:
            f.material_index = mi
        tmp = bpy.data.meshes.new("tmp")
        t.to_mesh(tmp)
        t.free()
        self.bm.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
        return self

    def build(self, parent=None, origin=(0, 0, 0)):
        bmesh.ops.translate(self.bm, vec=-Vector(origin), verts=self.bm.verts)
        me = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(mat(m))
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        o.location = origin
        if parent:
            o.parent = parent
            base, q = Vector((0, 0, 0)), parent
            while q:  # parents are never rotated, so summing locations gives world position
                base += q.location
                q = q.parent
            o.location = Vector(origin) - base
        return o


def empty(name, loc=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    if parent:
        o.parent = parent
    return o


def export(name):
    for o in bpy.context.scene.objects:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format='GLB',
                              use_selection=True, export_apply=True, export_yup=True)
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    print("EXPORTED", name)


ASSETS = {}


def asset(fn):
    ASSETS[fn.__name__] = fn
    return fn


# ---------------------------------------------------------------- furniture
@asset
def table():
    p = Part("table")
    p.add("box", "wood_light", (0, 0, 0.76), (1.1, 1.1, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.69), (0.95, 0.95, 0.08))
    for x in (-0.46, 0.46):
        for y in (-0.46, 0.46):
            p.add("box", "wood_dark", (x, y, 0.36), (0.08, 0.08, 0.72))
    p.build()


@asset
def chair():
    p = Part("chair")
    p.add("box", "wood_light", (0, 0, 0.46), (0.46, 0.46, 0.05))
    for x in (-0.19, 0.19):
        for y in (-0.19, 0.19):
            p.add("box", "wood_dark", (x, y, 0.22), (0.05, 0.05, 0.44))
        p.add("box", "wood_dark", (x, -0.21, 0.74), (0.05, 0.05, 0.56))
    for z in (0.7, 0.92):
        p.add("box", "wood", (0, -0.21, z), (0.44, 0.04, 0.09))
    p.build()


@asset
def stool():
    p = Part("stool")
    p.add("cyl", "wood_light", (0, 0, 0.72), (0.38, 0.38, 0.06), seg=10)
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        p.add("cyl", "wood_dark", (math.cos(a) * 0.13, math.sin(a) * 0.13, 0.35), (0.04, 0.04, 0.72),
              rot=(math.sin(a) * 0.12, -math.cos(a) * 0.12, 0), seg=6)
    p.add("cyl", "metal", (0, 0, 0.25), (0.34, 0.34, 0.025), seg=10)
    p.build()


@asset
def barrel():
    p = Part("barrel")
    p.add("cyl", "wood", (0, 0, 0.225), (0.6, 0.6, 0.45), seg=12, taper=0.35 / 0.3)
    p.add("cyl", "wood", (0, 0, 0.675), (0.7, 0.7, 0.45), seg=12, taper=0.3 / 0.35)
    for z, d in ((0.1, 0.64), (0.45, 0.72), (0.8, 0.64)):
        p.add("cyl", "metal", (0, 0, z), (d, d, 0.05), seg=12)
    p.add("cyl", "wood_dark", (0, 0, 0.9), (0.56, 0.56, 0.02), seg=12)
    p.build()


@asset
def crate():
    p = Part("crate")
    p.add("box", "wood_light", (0, 0, 0.3), (0.58, 0.58, 0.58))
    for z in (0.03, 0.57):
        for y in (-0.28, 0.28):
            p.add("box", "wood_dark", (0, y, z), (0.62, 0.05, 0.07))
        for x in (-0.28, 0.28):
            p.add("box", "wood_dark", (x, 0, z), (0.05, 0.62, 0.07))
    for x in (-0.28, 0.28):
        for y in (-0.28, 0.28):
            p.add("box", "wood_dark", (x, y, 0.3), (0.07, 0.07, 0.6))
    p.add("box", "wood_dark", (0, 0.3, 0.3), (0.75, 0.03, 0.07), rot=(0, 0.78, 0))
    p.build()


@asset
def counter():
    """3 m bar segment, customer side faces +Y (Godot -Z)."""
    p = Part("counter")
    p.add("box", "wood_dark", (0, 0, 0.5), (3.0, 0.7, 1.0))
    p.add("box", "wood_light", (0, 0.04, 1.035), (3.1, 0.86, 0.07))
    for x in (-1.0, 0.0, 1.0):
        p.add("box", "wood", (x, 0.355, 0.55), (0.8, 0.02, 0.62))
        p.add("box", "wood_light", (x, 0.365, 0.55), (0.6, 0.02, 0.44))
    p.add("cyl", "gold", (0, 0.5, 0.15), (0.05, 0.05, 3.0), rot=(0, math.pi / 2, 0), seg=6)
    for x in (-1.4, 0.0, 1.4):
        p.add("box", "gold", (x, 0.43, 0.15), (0.03, 0.16, 0.03))
    p.build()


@asset
def back_shelf():
    p = Part("back_shelf")
    p.add("box", "wood_dark", (0, -0.15, 1.2), (3.0, 0.05, 2.4))
    for x in (-1.5, 1.5):
        p.add("box", "wood", (x, 0, 1.2), (0.08, 0.35, 2.4))
    rnd = random.Random(7)
    for z in (0.9, 1.5, 2.1):
        p.add("box", "wood_light", (0, 0, z), (3.0, 0.35, 0.05))
        x = -1.35
        while x < 1.35:
            h = rnd.uniform(0.2, 0.3)
            g = rnd.choice(["glass", "glass_amber", "glass", "cream"])
            p.add("cyl", g, (x, 0, z + 0.025 + h * 0.35), (0.08, 0.08, h * 0.7), seg=6)
            p.add("cyl", g, (x, 0, z + 0.025 + h * 0.8), (0.035, 0.035, h * 0.3), seg=6)
            x += rnd.uniform(0.12, 0.22)
    p.add("box", "wood_dark", (0, 0, 0.45), (3.0, 0.4, 0.9))
    p.add("box", "wood_light", (0, 0, 2.45), (3.2, 0.42, 0.1))
    p.build()


@asset
def bottle():
    p = Part("bottle")
    p.add("cyl", "glass", (0, 0, 0.1), (0.09, 0.09, 0.2), seg=8)
    p.add("cyl", "glass", (0, 0, 0.23), (0.09, 0.09, 0.06), seg=8, taper=0.4)
    p.add("cyl", "glass", (0, 0, 0.3), (0.036, 0.036, 0.09), seg=6)
    p.add("cyl", "wood_light", (0, 0, 0.355), (0.03, 0.03, 0.03), seg=6)
    p.add("box", "paper", (0, 0.045, 0.1), (0.07, 0.008, 0.08))
    p.build()


@asset
def mug():
    p = Part("mug")
    p.add("cyl", "cream", (0, 0, 0.07), (0.1, 0.1, 0.14), seg=8)
    p.add("cyl", "wood_dark", (0, 0, 0.138), (0.085, 0.085, 0.01), seg=8)
    p.add("box", "cream", (0.065, 0, 0.07), (0.03, 0.02, 0.09))
    p.build()


@asset
def keg_tap():
    """Small keg on a stand with a spigot: one per fictional drink on the counter."""
    p = Part("keg_tap")
    p.add("box", "wood_dark", (0, 0, 0.04), (0.36, 0.3, 0.08))
    p.add("cyl", "wood", (0, 0, 0.24), (0.3, 0.3, 0.32), rot=(0, math.pi / 2, 0), seg=10)
    for x in (-0.11, 0.11):
        p.add("cyl", "metal", (x, 0, 0.24), (0.31, 0.31, 0.025), rot=(0, math.pi / 2, 0), seg=10)
    p.add("cyl", "gold", (0, 0.17, 0.2), (0.04, 0.04, 0.1), rot=(math.pi / 2, 0, 0), seg=6)
    p.add("box", "gold", (0, 0.22, 0.26), (0.025, 0.025, 0.1))
    p.build()


@asset
def washtub():
    p = Part("washtub")
    p.add("cyl", "wood", (0, 0, 0.35), (0.8, 0.8, 0.7), seg=12, taper=1.1)
    p.add("cyl", "water", (0, 0, 0.66), (0.78, 0.78, 0.04), seg=12)
    for z in (0.15, 0.55):
        p.add("cyl", "metal", (0, 0, z), (0.84, 0.84, 0.04), seg=12)
    p.add("box", "cream", (0.25, 0.1, 0.7), (0.25, 0.18, 0.02), rot=(0.2, 0.1, 0.5))
    p.build()


@asset
def lantern():
    p = Part("lantern")
    p.add("box", "metal", (0, 0, 0.02), (0.18, 0.18, 0.04))
    p.add("box", "lamp_glow", (0, 0, 0.15), (0.13, 0.13, 0.22))
    for x in (-0.08, 0.08):
        for y in (-0.08, 0.08):
            p.add("box", "metal", (x, y, 0.15), (0.02, 0.02, 0.24))
    p.add("cone", "metal", (0, 0, 0.32), (0.22, 0.22, 0.12), seg=4, rot=(0, 0, math.pi / 4))
    p.add("cyl", "metal", (0, 0, 0.42), (0.06, 0.06, 0.02), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset
def wall_lantern():
    p = Part("wall_lantern")
    p.add("box", "wood_dark", (0, -0.02, 0.0), (0.12, 0.04, 0.3))
    p.add("box", "metal", (0, 0.12, 0.12), (0.03, 0.26, 0.03))
    p.add("box", "metal", (0, 0.22, -0.12), (0.16, 0.16, 0.03))
    p.add("box", "lamp_glow", (0, 0.22, 0.0), (0.12, 0.12, 0.2))
    p.add("cone", "metal", (0, 0.22, 0.15), (0.2, 0.2, 0.1), seg=4, rot=(0, 0, math.pi / 4))
    p.build()


@asset
def door_wing():
    """Saloon bat-wing door. Origin = hinge; the wing extends along +X (0.95 m)."""
    p = Part("door_wing")
    p.add("box", "wood_dark", (0.03, 0, 0.6), (0.06, 0.05, 1.2))
    p.add("box", "wood_dark", (0.92, 0, 0.55), (0.06, 0.05, 1.1))
    p.add("box", "wood", (0.475, 0, 0.05), (0.95, 0.05, 0.1))
    p.add("box", "wood", (0.475, 0, 0.55), (0.95, 0.05, 0.08))
    for i in range(6):
        x = 0.12 + i * 0.14
        h = 1.0 + 0.18 * math.cos((x - 0.1) / 0.9 * math.pi / 2)  # scalloped top
        p.add("box", "wood_light", (x, 0, h / 2 + 0.05), (0.1, 0.03, h))
    p.add("cyl", "gold", (0.86, 0.04, 0.6), (0.05, 0.05, 0.03), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset
def desk():
    p = Part("desk")
    p.add("box", "wood_light", (0, 0, 0.77), (1.5, 0.75, 0.06))
    p.add("box", "wood_dark", (-0.5, 0, 0.37), (0.45, 0.7, 0.74))
    p.add("box", "wood_dark", (0.66, 0, 0.37), (0.08, 0.7, 0.74))
    for i, z in enumerate((0.2, 0.45, 0.65)):
        p.add("box", "wood", (-0.5, 0.355, z), (0.38, 0.02, 0.18))
        p.add("box", "gold", (-0.5, 0.37, z), (0.08, 0.02, 0.02))
    # ledger book + quill + small lamp
    p.add("box", "brick", (0.1, 0.05, 0.82), (0.5, 0.36, 0.04))
    p.add("box", "paper", (0.1, 0.05, 0.845), (0.46, 0.34, 0.01))
    p.add("box", "white", (0.42, 0.1, 0.84), (0.02, 0.22, 0.01), rot=(0, 0, 0.5))
    p.add("cyl", "charcoal", (0.5, -0.15, 0.83), (0.06, 0.06, 0.06), seg=6)
    p.build()


@asset
def piano():
    p = Part("piano")
    p.add("box", "wood_dark", (0, -0.1, 0.75), (1.5, 0.45, 1.3))
    p.add("box", "wood", (0, 0.2, 0.68), (1.5, 0.3, 0.08))
    p.add("box", "white", (0, 0.23, 0.73), (1.36, 0.22, 0.03))
    for i in range(18):
        if i % 7 not in (2, 6):
            p.add("box", "charcoal", (-0.62 + i * 0.075, 0.18, 0.755), (0.03, 0.12, 0.02))
    p.add("box", "wood", (0, 0.13, 1.1), (1.3, 0.04, 0.4))
    p.add("box", "paper", (0, 0.16, 1.12), (0.3, 0.02, 0.22), rot=(-0.2, 0, 0))
    for x in (-0.68, 0.68):
        p.add("box", "wood_dark", (x, 0.28, 0.34), (0.08, 0.08, 0.68))
    p.add("box", "wood_light", (0, -0.1, 1.42), (1.56, 0.5, 0.05))
    p.build()


@asset
def rug():
    p = Part("rug")
    p.add("box", "brick", (0, 0, 0.005), (3.0, 2.0, 0.01))
    p.add("box", "ochre", (0, 0, 0.007), (2.6, 1.6, 0.01))
    p.add("box", "brick", (0, 0, 0.009), (2.2, 1.2, 0.01))
    for i in range(5):
        p.add("box", "cream", (-0.8 + i * 0.4, 0, 0.011), (0.12, 0.12, 0.01), rot=(0, 0, math.pi / 4))
    p.build()


@asset
def stage():
    """Small musician stage 4 x 2.5 m, 0.3 m high, front faces +Y."""
    p = Part("stage")
    rnd = random.Random(3)
    for i in range(16):
        x = -1.875 + i * 0.25
        p.add("box", rnd.choice(["wood_light", "wood_pale", "wood"]), (x, 0, 0.27), (0.24, 2.5, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.12), (4.0, 2.5, 0.24))
    p.add("box", "brick", (0, 1.26, 0.14), (4.0, 0.02, 0.2))
    for x in (-1.5, -0.5, 0.5, 1.5):
        p.add("box", "gold", (x, 1.28, 0.14), (0.06, 0.02, 0.06), rot=(0, math.pi / 4, 0))
    p.build()


@asset
def wanted_poster():
    p = Part("wanted_poster")
    p.add("box", "paper", (0, 0, 0), (0.5, 0.01, 0.7))
    p.add("box", "wood_light", (0, 0.006, -0.02), (0.32, 0.005, 0.28))
    for z in (-0.25, -0.29):
        p.add("box", "charcoal", (0, 0.006, z), (0.34, 0.004, 0.015))
    p.add("cyl", "metal", (0, 0.01, 0.31), (0.025, 0.025, 0.01), rot=(math.pi / 2, 0, 0), seg=6)
    p.build()


@asset
def wagon_wheel():
    p = Part("wagon_wheel")
    n = 14
    for i in range(n):
        a = i / n * math.tau
        p.add("box", "wood", (math.cos(a) * 0.45, 0, math.sin(a) * 0.45), (0.22, 0.06, 0.08), rot=(0, -a + math.pi / 2, 0))
    for i in range(8):
        a = i / 8 * math.pi
        p.add("box", "wood_light", (0, 0, 0), (0.86, 0.04, 0.04), rot=(0, a, 0))
    p.add("cyl", "metal", (0, 0, 0), (0.14, 0.14, 0.09), rot=(math.pi / 2, 0, 0), seg=8)
    p.build()


# ------------------------------------------------------------ architecture
def _planks(p, x0, x1, z0, z1, depth=0.2, seed=1):
    rnd = random.Random(seed)
    x = x0
    w = 0.3
    while x < x1 - 1e-4:
        ww = min(w, x1 - x)
        col = rnd.choice(["wood", "wood", "wood_dark", "wood_light"])
        p.add("box", col, (x + ww / 2, 0, (z0 + z1) / 2), (ww - 0.012, depth + rnd.uniform(0, 0.03), z1 - z0))
        x += ww


def _wall_base(p):
    p.add("box", "wood_dark", (0, 0, 0.1), (4.0, 0.26, 0.2))
    p.add("box", "wood_dark", (0, 0, 3.95), (4.0, 0.26, 0.1))


@asset
def wall_plain():
    p = Part("wall_plain")
    _planks(p, -2, 2, 0, 4, seed=11)
    _wall_base(p)
    p.build()


@asset
def wall_window():
    p = Part("wall_window")
    wx, z0, z1 = 0.65, 1.1, 2.4
    _planks(p, -2, -wx, 0, 4, seed=12)
    _planks(p, wx, 2, 0, 4, seed=13)
    _planks(p, -wx, wx, 0, z0, seed=14)
    _planks(p, -wx, wx, z1, 4, seed=15)
    p.add("box", "window_light", (0, 0, (z0 + z1) / 2), (2 * wx, 0.06, z1 - z0))
    for x in (-wx, wx):
        p.add("box", "wood_light", (x, 0, (z0 + z1) / 2), (0.1, 0.3, z1 - z0 + 0.1))
    p.add("box", "wood_light", (0, 0, z0 - 0.05), (2 * wx + 0.3, 0.36, 0.1))
    p.add("box", "wood_light", (0, 0, z1 + 0.05), (2 * wx + 0.2, 0.3, 0.1))
    p.add("box", "wood_dark", (0, 0, (z0 + z1) / 2), (0.05, 0.1, z1 - z0))
    p.add("box", "wood_dark", (0, 0, (z0 + z1) / 2), (2 * wx, 0.1, 0.05))
    _wall_base(p)
    p.build()


@asset
def wall_door():
    p = Part("wall_door")
    _planks(p, -2, -1, 0, 4, seed=16)
    _planks(p, 1, 2, 0, 4, seed=17)
    _planks(p, -1, 1, 2.8, 4, seed=18)
    for x in (-1.0, 1.0):
        p.add("box", "wood_light", (x, 0, 1.4), (0.12, 0.32, 2.8))
    p.add("box", "wood_light", (0, 0, 2.85), (2.3, 0.32, 0.12))
    p.add("box", "wood_dark", (-1.5, 0, 0.1), (1.0, 0.26, 0.2))
    p.add("box", "wood_dark", (1.5, 0, 0.1), (1.0, 0.26, 0.2))
    p.add("box", "wood_dark", (0, 0, 3.95), (4.0, 0.26, 0.1))
    p.build()


@asset
def floor_tile():
    """4 x 4 m plank floor tile, top surface at z = 0."""
    p = Part("floor_tile")
    rnd = random.Random(21)
    for i in range(16):
        x = -1.875 + i * 0.25
        off = rnd.uniform(0, 2)
        for y0, y1 in ((-2, -2 + off), (-2 + off, 2)):
            if y1 - y0 > 0.05:
                p.add("box", rnd.choice(["wood", "wood_light", "wood_pale", "wood"]),
                      (x, (y0 + y1) / 2, -0.05 + rnd.uniform(0, 0.006)), (0.24, y1 - y0 - 0.01, 0.1))
    p.build()


@asset
def saloon_facade():
    """False front + porch roof for a 12 m wide saloon whose front wall is at y=0."""
    p = Part("saloon_facade")
    # stepped false front
    p.add("box", "wood", (0, 0.05, 5.2), (12.4, 0.25, 2.4))
    p.add("box", "wood", (0, 0.05, 6.8), (7.0, 0.25, 1.0))
    p.add("box", "wood_light", (0, 0.05, 7.4), (4.0, 0.25, 0.6))
    p.add("box", "wood_dark", (0, 0.2, 7.75), (4.3, 0.35, 0.12))
    p.add("box", "wood_dark", (0, 0.2, 7.35), (7.3, 0.35, 0.1))
    p.add("box", "wood_dark", (0, 0.2, 6.35), (12.6, 0.35, 0.12))
    p.add("box", "brick", (0, 0.19, 5.35), (8.0, 0.05, 1.4))
    p.add("box", "gold", (0, 0.2, 5.35), (8.2, 0.04, 1.55))
    # porch roof on posts
    p.add("box", "wood_dark", (0, 1.3, 3.05), (12.6, 2.7, 0.08), rot=(-0.12, 0, 0))
    p.add("box", "wood", (0, 2.55, 2.85), (12.6, 0.12, 0.25))
    for x in (-5.9, -2.0, 2.0, 5.9):
        p.add("box", "wood_light", (x, 2.5, 1.45), (0.18, 0.18, 2.9))
    # porch deck
    p.add("box", "wood_light", (0, 1.4, 0.04), (12.4, 2.8, 0.08))
    for i in range(12):
        p.add("box", "wood_dark", (-5.6 + i * 1.02, 1.4, 0.085), (0.02, 2.8, 0.01))
    p.build()


def _storefront(name, w, h, body, trim, seed):
    p = Part(name)
    rnd = random.Random(seed)
    p.add("box", body, (0, -3.0, h / 2), (w, 6.0, h))
    p.add("box", "wood_dark", (0, -3.0, h + 0.05), (w + 0.3, 6.3, 0.1))
    p.add("box", body, (0, 0.05, h + 0.8), (w + 0.4, 0.2, 1.6))
    p.add("box", trim, (0, 0.18, h + 1.62), (w + 0.6, 0.3, 0.12))
    p.add("box", trim, (0, 0.18, h + 0.05), (w + 0.5, 0.3, 0.1))
    p.add("box", "cream", (0, 0.17, h + 0.8), (w * 0.7, 0.04, 0.8))
    p.add("box", "wood_dark", (0, 0.03, 1.1), (1.1, 0.06, 2.2))
    for x in (-w / 3.2, w / 3.2):
        p.add("box", "window_light", (x, 0.03, 1.7), (1.0, 0.06, 1.1))
        p.add("box", trim, (x, 0.06, 1.7), (1.15, 0.06, 0.08))
        p.add("box", trim, (x, 0.06, 1.7), (0.06, 0.06, 1.2))
    # porch
    p.add("box", "wood_light", (0, 1.0, 0.06), (w, 2.0, 0.12))
    p.add("box", "wood_dark", (0, 1.0, 2.9), (w + 0.2, 2.2, 0.08), rot=(-0.1, 0, 0))
    for x in (-w / 2 + 0.2, 0.0, w / 2 - 0.2):
        if x != 0.0 or w > 7:
            p.add("box", "wood", (x, 1.85, 1.45), (0.15, 0.15, 2.9))
    if rnd.random() < 0.7:
        p.add("box", "wood", (w / 2 - 1.0, 1.2, 0.45), (1.4, 0.5, 0.08))
        for x in (w / 2 - 1.6, w / 2 - 0.4):
            p.add("box", "wood_dark", (x, 1.2, 0.22), (0.08, 0.4, 0.4))
    p.build()


@asset
def storefront_a():
    _storefront("storefront_a", 7.0, 3.6, "sage", "cream", 1)


@asset
def storefront_b():
    _storefront("storefront_b", 8.0, 4.0, "ochre", "wood_dark", 2)


@asset
def storefront_c():
    _storefront("storefront_c", 6.0, 3.4, "brick", "sand", 3)


@asset
def fence():
    p = Part("fence")
    for x in (-1.0, 1.0):
        p.add("box", "wood_dark", (x, 0, 0.55), (0.12, 0.12, 1.1))
    for z in (0.45, 0.85):
        p.add("box", "wood", (0, 0, z), (2.1, 0.06, 0.12), rot=(0, 0.03 if z > 0.5 else -0.02, 0))
    p.build()


@asset
def trough():
    p = Part("trough")
    p.add("box", "wood", (0, 0, 0.3), (1.6, 0.6, 0.5))
    p.add("box", "water", (0, 0, 0.52), (1.5, 0.5, 0.04))
    for x in (-0.7, 0.7):
        p.add("box", "wood_dark", (x, 0, 0.1), (0.12, 0.7, 0.2))
    p.build()


@asset
def cactus():
    p = Part("cactus")
    p.add("cyl", "cactus", (0, 0, 1.0), (0.4, 0.4, 2.0), seg=8, taper=0.85)
    p.add("sphere", "cactus", (0, 0, 2.0), (0.34, 0.34, 0.3))
    p.add("cyl", "cactus", (0.32, 0, 0.9), (0.28, 0.24, 0.24), rot=(0, math.pi / 2, 0), seg=7)
    p.add("cyl", "cactus", (0.42, 0, 1.25), (0.24, 0.24, 0.7), seg=7, taper=0.85)
    p.add("sphere", "cactus", (0.42, 0, 1.6), (0.2, 0.2, 0.18))
    p.add("cyl", "cactus", (-0.3, 0, 1.25), (0.22, 0.2, 0.2), rot=(0, math.pi / 2, 0), seg=7)
    p.add("cyl", "cactus", (-0.38, 0, 1.5), (0.2, 0.2, 0.5), seg=7, taper=0.85)
    p.add("sphere", "cactus", (-0.38, 0, 1.75), (0.17, 0.17, 0.15))
    p.add("sphere", "ochre", (0, 0.05, 2.17), (0.1, 0.1, 0.08))
    p.build()


@asset
def rock():
    p = Part("rock")
    rnd = random.Random(5)
    jit = lambda v: v * rnd.uniform(0.85, 1.15)
    p.add("sphere", "rock", (0, 0, 0.25), (1.2, 0.9, 0.7), sub=1, deform=jit)
    p.add("sphere", "rock", (0.5, 0.2, 0.15), (0.6, 0.5, 0.4), sub=1, deform=jit)
    p.build()


@asset
def mountain():
    p = Part("mountain")
    rnd = random.Random(9)

    def jit(v):
        if v.z < 0.49:
            v.x *= rnd.uniform(0.8, 1.2)
            v.y *= rnd.uniform(0.8, 1.2)
        return v

    # desert mesa: stacked tapered layers with a flat top
    p.add("cyl", "mountain", (0, 0, 4), (40, 30, 8), seg=11, taper=0.78, deform=jit)
    p.add("cyl", "rock", (0, 0, 10), (31, 23, 4), seg=11, taper=0.85, deform=jit)
    p.add("cyl", "mountain", (0, 0, 13.5), (26, 19, 3), seg=11, taper=0.9, deform=jit)
    p.add("cyl", "sand", (0, 0, 15.1), (23.4, 17.1, 0.2), seg=11)
    p.add("cyl", "rock", (14, -8, 3), (16, 12, 6), seg=7, taper=0.6, deform=jit)
    p.build()


# --------------------------------------------------------------- characters
def _hat_cowboy(p, z):
    def curl(v):
        r = abs(v.x)
        if r > 0.14:
            v.z += (r - 0.14) * 0.9
        return v

    p.add("cyl", "hat", (0, 0, z), (0.52, 0.44, 0.03), seg=14, deform=curl)
    p.add("cyl", "hat", (0, 0, z + 0.1), (0.28, 0.25, 0.18), seg=8, taper=0.85)
    p.add("cyl", "hair", (0, 0, z + 0.04), (0.29, 0.26, 0.045), seg=8)
    p.add("box", "hat", (0, 0, z + 0.19), (0.04, 0.2, 0.03))


def _hat_bowler(p, z):
    p.add("cyl", "hat", (0, 0, z), (0.4, 0.38, 0.03), seg=12)
    p.add("sphere", "hat", (0, 0, z + 0.08), (0.3, 0.29, 0.26), sub=2)
    p.add("cyl", "vest", (0, 0, z + 0.03), (0.3, 0.29, 0.04), seg=10)


@asset
def hat_cowboy():
    p = Part("hat_cowboy")
    _hat_cowboy(p, 0.0)
    p.build()


@asset
def character():
    """Modular stylised character. Pivots: hips, shoulders, neck so Godot can animate
    by rotating nodes (no skeleton). Recolor by material name: skin, shirt, pants,
    boots, hat, hair, vest. Faces Blender +Y (Godot -Z)."""
    root = empty("Character")
    torso = Part("Torso")
    torso.add("cyl", "shirt", (0, 0, 1.1), (0.44, 0.32, 0.56), seg=8, taper=1.12)
    torso.add("sphere", "shirt", (0, 0.03, 0.98), (0.46, 0.38, 0.34), sub=1)
    torso.add("box", "vest", (0.11, 0.14, 1.12), (0.15, 0.05, 0.42), rot=(0.12, 0, 0))
    torso.add("box", "vest", (-0.11, 0.14, 1.12), (0.15, 0.05, 0.42), rot=(0.12, 0, 0))
    torso.add("cyl", "boots", (0, 0, 0.84), (0.47, 0.36, 0.07), seg=8)
    torso.add("box", "gold", (0, 0.18, 0.84), (0.09, 0.03, 0.07))
    torso.add("cyl", "skin", (0, 0, 1.41), (0.12, 0.12, 0.08), seg=6)
    torso.build(root)

    head = Part("Head")
    hz = 1.62
    head.add("sphere", "skin", (0, 0, hz), (0.36, 0.34, 0.4), sub=2)
    head.add("sphere", "skin", (0, 0.17, hz - 0.03), (0.08, 0.09, 0.08), sub=1)
    for x in (-0.075, 0.075):
        head.add("sphere", "eyes", (x, 0.158, hz + 0.05), (0.036, 0.02, 0.05), sub=1)
        head.add("box", "hair", (x, 0.16, hz + 0.115), (0.08, 0.02, 0.018), rot=(0, x * 2, 0))
        head.add("sphere", "skin", (x * 2.4, 0, hz), (0.05, 0.08, 0.09), sub=1)
    for sx in (-1, 1):  # droopy moustache, one tilted half per side
        head.add("box", "hair", (sx * 0.045, 0.172, hz - 0.08), (0.1, 0.035, 0.035), rot=(0, sx * 0.35, 0))
    head.add("sphere", "hair", (0, -0.07, hz + 0.1), (0.37, 0.3, 0.22), sub=1)
    h = head.build(root, origin=(0, 0, 1.44))

    hat = Part("Hat")
    _hat_cowboy(hat, 1.79)
    hat.build(h, origin=(0, 0, 1.79))
    bowler = Part("HatBowler")
    _hat_bowler(bowler, 1.79)
    bowler.build(h, origin=(0, 0, 1.79))

    for side, x in (("R", 0.27), ("L", -0.27)):
        arm = Part("Arm" + side)
        arm.add("cyl", "shirt", (x * 1.05, 0, 1.06), (0.13, 0.13, 0.56), seg=6, taper=0.85, rot=(0, -x * 0.25, 0))
        arm.add("sphere", "skin", (x * 1.1, 0, 0.74), (0.12, 0.12, 0.13), sub=1)
        arm.build(root, origin=(x, 0, 1.32))
        leg = Part("Leg" + side)
        lx = x * 0.42
        leg.add("cyl", "pants", (lx, 0, 0.46), (0.17, 0.17, 0.76), seg=6, taper=1.1)
        leg.add("box", "boots", (lx, 0.04, 0.07), (0.16, 0.27, 0.14))
        leg.add("box", "boots", (lx, -0.07, 0.03), (0.15, 0.06, 0.06))
        leg.build(root, origin=(lx, 0, 0.84))


# ------------------------------------------------------------ building kit (interiors)
# Standard: origin on the floor, front = +Y (Godot -Z). Wall-mounted items: back face at y = 0.
@asset
def door_leaf():
    """Panel door 1 x 2.4 m. Origin = hinge; the leaf extends along +X. Godot scales X to the opening."""
    p = Part("door_leaf")
    p.add("box", "wood", (0.5, 0, 1.2), (1.0, 0.05, 2.4))
    for z in (0.65, 1.65):
        for x in (0.27, 0.73):
            p.add("box", "wood_dark", (x, 0.03, z), (0.36, 0.02, 0.8))
    p.add("box", "wood_light", (0.5, 0.035, 1.18), (0.9, 0.02, 0.08))
    for y in (-0.05, 0.05):
        p.add("sphere", "gold", (0.88, y, 1.05), (0.06, 0.05, 0.06), sub=1)
    p.build()


@asset
def porch_steps():
    """Three steps 1.6 m wide climbing 0.4 m towards -Y (the porch); Godot scales height to the porch."""
    p = Part("porch_steps")
    for i in range(3):
        h = 0.4 * (3 - i) / 3
        p.add("box", "wood_light" if i % 2 else "wood", (0, 0.15 + i * 0.3, h / 2), (1.6, 0.3, h))
    for x in (-0.82, 0.82):
        p.add("box", "wood_dark", (x, 0.45, 0.2), (0.06, 0.9, 0.4))
    p.build()


@asset
def stairs():
    """Straight stair, 1 m wide, rising 3.3 m over 4.2 m towards +Y, with a handrail on the +X side."""
    p = Part("stairs")
    n = 15
    for i in range(n):
        p.add("box", "wood_light" if i % 2 else "wood", (0, (i + 0.5) * 4.2 / n, (i + 1) * 3.3 / n - 0.03), (1.0, 4.2 / n + 0.02, 0.06))
        p.add("box", "wood_dark", (0, i * 4.2 / n + 0.02, (i + 0.5) * 3.3 / n), (0.96, 0.03, 3.3 / n))
    ang = math.atan2(3.3, 4.2)
    for x in (-0.52, 0.52):
        p.add("box", "wood_dark", (x, 2.1, 1.6), (0.06, 5.3, 0.25), rot=(ang, 0, 0))
    for i in range(0, n, 3):
        p.add("box", "wood", (0.52, (i + 0.5) * 4.2 / n, (i + 1) * 3.3 / n + 0.45), (0.04, 0.04, 0.9))
    p.add("box", "wood_light", (0.52, 2.1, 2.55), (0.07, 5.3, 0.06), rot=(ang, 0, 0))
    p.build()


@asset
def railing():
    """1 m balustrade module along X, 1 m high."""
    p = Part("railing")
    p.add("box", "wood_light", (0, 0, 0.98), (1.0, 0.08, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.05), (1.0, 0.07, 0.06))
    p.add("box", "wood", (-0.47, 0, 0.5), (0.07, 0.07, 1.0))
    for i in range(4):
        p.add("cyl", "wood", (-0.3 + i * 0.2, 0, 0.5), (0.04, 0.04, 0.9), seg=6)
    p.build()


@asset
def partition():
    """1 m interior plank wall module along X, 3.2 m high, 0.1 m thick."""
    p = Part("partition")
    _planks(p, -0.5, 0.5, 0.0, 3.2, depth=0.1, seed=5)
    p.add("box", "wood_dark", (0, 0, 0.08), (1.0, 0.13, 0.16))
    p.add("box", "wood_dark", (0, 0, 1.0), (1.0, 0.12, 0.05))
    p.build()


@asset
def shop_counter():
    """2.4 m shop counter, customer side +Y, cash register on top."""
    p = Part("shop_counter")
    p.add("box", "wood", (0, 0, 0.48), (2.4, 0.65, 0.96))
    p.add("box", "wood_light", (0, 0.03, 0.99), (2.5, 0.75, 0.06))
    for x in (-0.8, 0, 0.8):
        p.add("box", "wood_dark", (x, 0.33, 0.5), (0.7, 0.02, 0.7))
    p.add("box", "metal", (0.7, -0.1, 1.13), (0.4, 0.32, 0.22))
    p.add("box", "gold", (0.7, -0.03, 1.27), (0.36, 0.2, 0.08), rot=(0.4, 0, 0))
    p.add("box", "paper", (-0.6, 0.05, 1.03), (0.35, 0.25, 0.02))
    p.add("cyl", "glass", (-0.15, 0.05, 1.14), (0.22, 0.22, 0.25), seg=8)
    p.add("cyl", "brick", (-0.15, 0.05, 1.08), (0.18, 0.18, 0.1), seg=8)
    p.build()


@asset
def shelf_goods():
    """2 m tall shop shelving (0.5 deep) stocked with jars, tins, sacks and boxes. Back at y = -0.25."""
    p = Part("shelf_goods")
    rnd = random.Random(11)
    p.add("box", "wood_dark", (0, -0.23, 1.1), (2.0, 0.04, 2.2))
    for x in (-1.0, 1.0):
        p.add("box", "wood", (x, 0, 1.1), (0.06, 0.5, 2.2))
    for z in (0.1, 0.6, 1.1, 1.6, 2.1):
        p.add("box", "wood_light", (0, 0, z), (2.0, 0.5, 0.04))
        if z > 2:
            continue
        x = -0.9
        while x < 0.85:
            kind = rnd.random()
            if kind < 0.35:
                h = rnd.uniform(0.18, 0.28)
                c = rnd.choice(["glass", "glass_amber", "cream"])
                p.add("cyl", c, (x, 0.05, z + 0.02 + h / 2), (0.14, 0.14, h), seg=8)
                p.add("cyl", "wood_dark", (x, 0.05, z + 0.03 + h), (0.15, 0.15, 0.03), seg=8)
                x += 0.18
            elif kind < 0.6:
                c = rnd.choice(["brick", "sage", "ochre", "metal"])
                for k in range(3):
                    p.add("cyl", c, (x + k * 0.1, 0.06, z + 0.09), (0.09, 0.09, 0.14), seg=8)
                x += 0.32
            elif kind < 0.8:
                p.add("box", rnd.choice(["wood_light", "paper", "wood_pale"]), (x + 0.12, 0.02, z + 0.14), (0.26, 0.34, 0.24))
                x += 0.3
            else:
                p.add("sphere", "sand", (x + 0.12, 0.05, z + 0.15), (0.26, 0.26, 0.32), sub=1)
                x += 0.3
    p.build()


@asset
def sack():
    p = Part("sack")
    p.add("sphere", "sand", (0, 0, 0.28), (0.5, 0.4, 0.6), sub=1)
    p.add("cyl", "sand", (0, 0, 0.6), (0.2, 0.18, 0.14), seg=6, taper=0.6)
    p.add("cyl", "wood_dark", (0, 0, 0.56), (0.24, 0.22, 0.04), seg=6)
    p.build()


@asset
def teller_counter():
    """3 m counter with a brass grille and two service windows (bank, station ticket office)."""
    p = Part("teller_counter")
    p.add("box", "wood_dark", (0, 0, 0.5), (3.0, 0.6, 1.0))
    p.add("box", "wood_light", (0, 0.03, 1.03), (3.1, 0.7, 0.06))
    for x in (-1.0, 0, 1.0):
        p.add("box", "wood", (x, 0.31, 0.5), (0.8, 0.02, 0.7))
    p.add("box", "wood", (0, -0.2, 1.65), (3.0, 0.06, 0.08))
    p.add("box", "wood", (0, -0.2, 2.25), (3.0, 0.1, 0.12))
    for x in (-1.5, 1.5, 0):
        p.add("box", "wood", (x, -0.2, 1.65), (0.1, 0.1, 1.3))
    for i in range(29):
        x = -1.4 + i * 0.1
        if abs(abs(x) - 0.75) < 0.3:  # two service windows
            continue
        p.add("cyl", "gold", (x, -0.2, 1.65), (0.02, 0.02, 1.2), seg=4)
    p.build()


@asset
def vault():
    """Bank vault door set in a steel frame, 2 m high, against the wall (back at y = 0)."""
    p = Part("vault")
    p.add("box", "metal", (0, 0.2, 1.1), (2.0, 0.4, 2.2))
    p.add("cyl", "charcoal", (0, 0.42, 1.05), (1.5, 1.5, 0.08), rot=(math.pi / 2, 0, 0), seg=16)
    p.add("cyl", "metal", (0, 0.48, 1.05), (1.3, 1.3, 0.08), rot=(math.pi / 2, 0, 0), seg=16)
    p.add("cyl", "gold", (0, 0.55, 1.05), (0.3, 0.3, 0.08), rot=(math.pi / 2, 0, 0), seg=10)
    for a in range(3):
        p.add("box", "gold", (0, 0.6, 1.05), (0.7, 0.04, 0.05), rot=(0, a * math.pi / 3, 0))
    for x in (-0.55, 0.55):
        p.add("box", "gold", (x, 0.5, 1.05), (0.14, 0.06, 0.4))
    p.build()


@asset
def safe():
    p = Part("safe")
    p.add("box", "charcoal", (0, 0, 0.45), (0.7, 0.6, 0.9))
    p.add("box", "metal", (0, 0.31, 0.47), (0.56, 0.02, 0.7))
    p.add("cyl", "gold", (0.08, 0.34, 0.55), (0.14, 0.14, 0.04), rot=(math.pi / 2, 0, 0), seg=10)
    p.add("box", "gold", (-0.15, 0.33, 0.4), (0.04, 0.04, 0.18))
    p.add("box", "gold", (0, 0.31, 0.86), (0.4, 0.02, 0.04))
    p.build()


@asset
def filing_cabinet():
    p = Part("filing_cabinet")
    p.add("box", "wood_dark", (0, 0, 0.65), (0.55, 0.6, 1.3))
    for i in range(4):
        z = 0.2 + i * 0.3
        p.add("box", "wood", (0, 0.305, z), (0.47, 0.02, 0.26))
        p.add("box", "gold", (0, 0.32, z + 0.05), (0.12, 0.02, 0.03))
        p.add("box", "paper", (0, 0.32, z - 0.05), (0.08, 0.01, 0.05))
    p.build()


@asset
def bookcase():
    p = Part("bookcase")
    rnd = random.Random(21)
    p.add("box", "wood_dark", (0, -0.18, 1.0), (1.2, 0.04, 2.0))
    for x in (-0.6, 0.6):
        p.add("box", "wood", (x, 0, 1.0), (0.05, 0.4, 2.0))
    for z in (0.05, 0.5, 0.95, 1.4, 1.98):
        p.add("box", "wood", (0, 0, z), (1.2, 0.4, 0.04))
        if z > 1.9:
            continue
        x = -0.55
        while x < 0.52:
            w, h = rnd.uniform(0.04, 0.08), rnd.uniform(0.25, 0.38)
            p.add("box", rnd.choice(["brick", "sage", "ochre", "wood_dark", "cream", "felt"]), (x + w / 2, 0.02, z + 0.02 + h / 2), (w, 0.28, h))
            x += w + 0.005
    p.build()


@asset
def bed():
    """Single bed 1 x 2 m, headboard at -Y."""
    p = Part("bed")
    p.add("box", "wood", (0, 0, 0.3), (1.0, 2.0, 0.2))
    for y, h in ((-1.0, 1.1), (1.0, 0.7)):
        p.add("box", "wood_dark", (0, y, h / 2), (1.05, 0.08, h))
    p.add("box", "white", (0, 0, 0.48), (0.92, 1.9, 0.16))
    p.add("box", "brick", (0, 0.3, 0.57), (0.96, 1.3, 0.06))
    p.add("box", "cream", (0, 0.3, 0.6), (0.98, 0.12, 0.02))
    p.add("sphere", "white", (0, -0.72, 0.62), (0.6, 0.32, 0.14), sub=1)
    p.build()


@asset
def wardrobe():
    p = Part("wardrobe")
    p.add("box", "wood_dark", (0, 0, 1.0), (1.0, 0.55, 2.0))
    for x in (-0.24, 0.24):
        p.add("box", "wood", (x, 0.28, 1.05), (0.44, 0.02, 1.7))
        p.add("box", "gold", (x * 0.2, 0.3, 1.1), (0.03, 0.03, 0.12))
    p.add("box", "wood_light", (0, 0, 2.03), (1.08, 0.6, 0.07))
    p.build()


@asset
def nightstand():
    p = Part("nightstand")
    p.add("box", "wood", (0, 0, 0.3), (0.45, 0.4, 0.6))
    p.add("box", "wood_dark", (0, 0.205, 0.42), (0.36, 0.02, 0.14))
    p.add("cyl", "metal", (0, 0, 0.62), (0.14, 0.14, 0.02), seg=8)
    p.add("cyl", "cream", (0, 0, 0.7), (0.05, 0.05, 0.14), seg=6)
    p.add("cone", "lamp_glow", (0, 0, 0.8), (0.03, 0.03, 0.06), seg=6)
    p.build()


@asset
def key_board():
    """Hotel key rack, wall mounted (back at y = 0)."""
    p = Part("key_board")
    p.add("box", "wood_dark", (0, 0.02, 1.6), (0.9, 0.04, 0.6))
    for i in range(8):
        x, z = -0.3 + (i % 4) * 0.2, 1.72 - (i // 4) * 0.26
        p.add("box", "gold", (x, 0.06, z), (0.02, 0.06, 0.02))
        if i != 5:
            p.add("box", "gold", (x, 0.07, z - 0.08), (0.03, 0.01, 0.12))
            p.add("box", "brick", (x, 0.07, z - 0.16), (0.05, 0.01, 0.05))
    p.build()


@asset
def jail_cell():
    """Cell front 3 m wide x 2.6 m high (bars) with a door; the cell is behind it (-Y)."""
    p = Part("jail_cell")
    for z in (0.05, 1.2, 2.55):
        p.add("box", "metal", (0, 0, z), (3.0, 0.08, 0.08))
    for i in range(21):
        x = -1.45 + i * 0.145
        p.add("cyl", "metal", (x, 0, 1.3), (0.035, 0.035, 2.5), seg=4)
    p.add("box", "metal", (0.75, 0, 1.3), (0.1, 0.1, 2.6))
    p.add("box", "gold", (0.6, 0.06, 1.15), (0.12, 0.05, 0.16))
    p.build()


@asset
def mail_cabinet():
    """Post office sorting cabinet with pigeonholes, 1.6 x 2 m (back at y = -0.2)."""
    p = Part("mail_cabinet")
    rnd = random.Random(31)
    p.add("box", "wood_dark", (0, -0.18, 1.0), (1.6, 0.04, 2.0))
    p.add("box", "wood", (0, 0, 0.45), (1.6, 0.4, 0.9))
    for i in range(7):
        p.add("box", "wood", (-0.8 + i * 1.6 / 6, 0, 1.45), (0.03, 0.36, 1.1))
    for j in range(5):
        p.add("box", "wood", (0, 0, 0.9 + j * 0.275), (1.6, 0.36, 0.03))
    for i in range(6):
        for j in range(4):
            if rnd.random() < 0.7:
                p.add("box", rnd.choice(["paper", "paper", "cream", "wood_pale"]),
                      (-0.8 + (i + 0.5) * 1.6 / 6, 0.05, 1.0 + j * 0.275), (0.18, 0.25, rnd.uniform(0.06, 0.16)), rot=(0, rnd.uniform(-0.2, 0.2), 0))
    p.add("box", "wood_light", (0, 0.02, 0.92), (1.66, 0.46, 0.04))
    p.build()


@asset
def parcel():
    p = Part("parcel")
    p.add("box", "wood_pale", (0, 0, 0.13), (0.45, 0.32, 0.26))
    p.add("box", "cream", (0, 0, 0.13), (0.46, 0.04, 0.27))
    p.add("box", "cream", (0, 0, 0.13), (0.04, 0.33, 0.27))
    p.add("box", "brick", (0.12, 0.08, 0.262), (0.1, 0.06, 0.01))
    p.build()


@asset
def pew():
    """Church pew 2.4 m, seat facing +Y."""
    p = Part("pew")
    p.add("box", "wood", (0, 0, 0.45), (2.4, 0.45, 0.06))
    p.add("box", "wood", (0, -0.22, 0.75), (2.4, 0.05, 0.6), rot=(-0.12, 0, 0))
    for x in (-1.2, 1.2):
        p.add("box", "wood_dark", (x, -0.02, 0.5), (0.07, 0.55, 1.0))
    p.add("box", "wood_dark", (0, -0.25, 0.2), (2.4, 0.05, 0.08))
    p.build()


@asset
def altar():
    p = Part("altar")
    p.add("box", "wood_dark", (0, 0, 0.5), (1.6, 0.7, 1.0))
    p.add("box", "white", (0, 0, 1.01), (1.7, 0.75, 0.03))
    p.add("box", "brick", (0, 0.37, 0.7), (0.5, 0.02, 0.62))
    p.add("box", "gold", (0, 0.39, 0.75), (0.06, 0.01, 0.34))
    p.add("box", "gold", (0, 0.39, 0.85), (0.22, 0.01, 0.06))
    for x in (-0.6, 0.6):
        p.add("cyl", "gold", (x, 0, 1.06), (0.12, 0.12, 0.04), seg=8)
        p.add("cyl", "cream", (x, 0, 1.2), (0.06, 0.06, 0.26), seg=6)
        p.add("cone", "lamp_glow", (x, 0, 1.37), (0.04, 0.04, 0.08), seg=6)
    p.build()


@asset
def lectern():
    p = Part("lectern")
    p.add("box", "wood_dark", (0, 0, 0.55), (0.12, 0.12, 1.1))
    p.add("box", "wood_dark", (0, 0, 0.04), (0.5, 0.4, 0.08))
    p.add("box", "wood", (0, 0.02, 1.15), (0.55, 0.42, 0.06), rot=(0.35, 0, 0))
    p.add("box", "paper", (0, 0.04, 1.19), (0.4, 0.3, 0.03), rot=(0.35, 0, 0))
    p.build()


@asset
def bench():
    """Waiting-room bench 1.8 m with a backrest, seat facing +Y."""
    p = Part("bench")
    for y in (-0.12, 0.0, 0.12):
        p.add("box", "wood_light", (0, y, 0.45), (1.8, 0.11, 0.04))
    for z in (0.65, 0.85):
        p.add("box", "wood_light", (0, -0.22, z), (1.8, 0.03, 0.12))
    for x in (-0.8, 0.8):
        p.add("box", "metal", (x, -0.02, 0.23), (0.05, 0.4, 0.45))
        p.add("box", "metal", (x, -0.22, 0.6), (0.05, 0.04, 0.9))
    p.build()


@asset
def trunk():
    p = Part("trunk")
    p.add("box", "brick", (0, 0, 0.25), (0.9, 0.5, 0.5))
    p.add("cyl", "brick", (0, 0, 0.5), (0.5, 0.88, 0.2), rot=(0, math.pi / 2, 0), seg=8)
    for x in (-0.3, 0.3):
        p.add("box", "wood_dark", (x, 0, 0.3), (0.08, 0.52, 0.62))
    p.add("box", "gold", (0, 0.26, 0.45), (0.1, 0.02, 0.1))
    p.build()


@asset
def suitcase():
    p = Part("suitcase")
    p.add("box", "wood", (0, 0, 0.22), (0.6, 0.2, 0.44))
    p.add("box", "wood_dark", (0, 0, 0.22), (0.62, 0.21, 0.04))
    p.add("box", "charcoal", (0, 0, 0.47), (0.16, 0.04, 0.05))
    p.build()


@asset
def coffin():
    """Pine coffin 2 m long along Y, lid slightly ajar."""
    p = Part("coffin")
    def taper(v):
        k = 1.0 + 0.25 * (v.y + 1.0) / 2.0 if v.y < 0.4 else 1.25 - 0.45 * (v.y - 0.4) / 0.6
        return Vector((v.x * k, v.y, v.z))
    p.add("box", "wood_light", (0, 0, 0.25), (0.5, 2.0, 0.45), deform=taper)
    p.add("box", "wood_pale", (0.06, 0.05, 0.5), (0.52, 2.0, 0.06), rot=(0, 0, 0.06), deform=taper)
    p.add("box", "wood_dark", (0, 0.45, 0.54), (0.05, 0.3, 0.01))
    p.add("box", "wood_dark", (0, 0.5, 0.54), (0.18, 0.05, 0.01))
    p.build()


@asset
def workbench():
    p = Part("workbench")
    p.add("box", "wood_light", (0, 0, 0.88), (2.0, 0.75, 0.08))
    for x in (-0.9, 0.9):
        for y in (-0.3, 0.3):
            p.add("box", "wood_dark", (x, y, 0.42), (0.09, 0.09, 0.84))
    p.add("box", "wood", (0, 0, 0.2), (1.9, 0.6, 0.04))
    p.add("box", "metal", (-0.5, 0.05, 0.94), (0.55, 0.12, 0.01), rot=(0, 0, 0.2))
    p.add("box", "wood_dark", (-0.25, 0.08, 0.95), (0.14, 0.04, 0.04), rot=(0, 0, 0.2))
    p.add("box", "wood_dark", (0.4, -0.1, 0.96), (0.04, 0.3, 0.04))
    p.add("box", "metal", (0.4, 0.06, 0.97), (0.14, 0.05, 0.05))
    p.add("box", "wood_pale", (0.6, 0.15, 0.94), (0.7, 0.2, 0.04), rot=(0, 0, -0.1))
    p.build()


@asset
def plank_stack():
    p = Part("plank_stack")
    rnd = random.Random(4)
    for i in range(6):
        p.add("box", rnd.choice(["wood_pale", "wood_light"]), (rnd.uniform(-0.05, 0.05), 0, 0.04 + i * 0.07), (0.3, 2.2, 0.06), rot=(0, 0, rnd.uniform(-0.04, 0.04)))
    p.build()


@asset
def hay_bale():
    p = Part("hay_bale")
    p.add("box", "hay", (0, 0, 0.23), (1.0, 0.5, 0.46))
    for x in (-0.25, 0.25):
        p.add("box", "wood_dark", (x, 0, 0.23), (0.02, 0.52, 0.48))
    p.add("box", "hay", (0.1, 0.05, 0.47), (0.6, 0.3, 0.04), rot=(0, 0, 0.3))
    p.build()


@asset
def stall():
    """Horse stall divider 2.6 m deep along Y with a front post and half gate."""
    p = Part("stall")
    for z in (0.3, 0.6, 0.9, 1.2):
        p.add("box", "wood", (0, 0, z), (0.08, 2.6, 0.28))
    p.add("box", "wood_dark", (0, 1.3, 0.8), (0.16, 0.16, 1.6))
    p.add("box", "wood_dark", (0, -1.3, 0.8), (0.16, 0.16, 1.6))
    p.add("box", "wood_light", (0, 0, 1.38), (0.12, 2.7, 0.08))
    p.build()


@asset
def saddle_stand():
    p = Part("saddle_stand")
    for x in (-0.35, 0.35):
        p.add("box", "wood_dark", (x, 0, 0.45), (0.08, 0.4, 0.9))
    p.add("box", "wood", (0, 0, 0.85), (0.8, 0.1, 0.1))
    p.add("cyl", "wood_dark", (0, 0, 0.95), (0.7, 0.5, 0.2), rot=(0, math.pi / 2, 0), seg=8, taper=0.8)
    p.add("box", "brick", (0, 0, 0.82), (0.5, 0.56, 0.04))
    p.add("cyl", "ochre", (0.32, 0.05, 1.06), (0.08, 0.08, 0.14), seg=6)
    p.build()


@asset
def horse():
    """Stylised low-poly horse, 2.2 m long, facing +Y. Recolor: coat, mane."""
    p = Part("horse")
    p.add("cyl", "coat", (0, 0, 1.15), (0.55, 0.6, 1.3), rot=(math.pi / 2, 0, 0), seg=8)
    p.add("sphere", "coat", (0, 0.6, 1.18), (0.58, 0.5, 0.62), sub=1)
    p.add("sphere", "coat", (0, -0.62, 1.15), (0.56, 0.5, 0.58), sub=1)
    p.add("cyl", "coat", (0, 0.98, 1.6), (0.34, 0.42, 0.85), rot=(-0.95, 0, 0), seg=6, taper=0.75)
    p.add("box", "coat", (0, 1.42, 1.86), (0.26, 0.62, 0.3), rot=(0.75, 0, 0))
    p.add("box", "mane", (0, 1.66, 1.64), (0.22, 0.16, 0.2), rot=(0.75, 0, 0))
    for x in (-0.08, 0.08):
        p.add("cone", "coat", (x, 1.24, 2.12), (0.08, 0.06, 0.16), seg=4)
        p.add("sphere", "eyes", (x * 1.7, 1.42, 1.97), (0.045, 0.045, 0.045), sub=1)
    p.add("box", "mane", (0, 0.9, 1.85), (0.08, 0.36, 0.7), rot=(-0.95, 0, 0))
    p.add("cyl", "mane", (0, -1.0, 1.0), (0.14, 0.14, 0.75), rot=(0.4, 0, 0), seg=5, taper=0.6)
    for x in (-0.18, 0.18):
        for y in (-0.6, 0.6):
            p.add("cyl", "coat", (x, y, 0.5), (0.2, 0.22, 0.95), seg=6, taper=0.7)
            p.add("cyl", "mane", (x, y, 0.06), (0.16, 0.16, 0.12), seg=6)
    p.build()


@asset
def barber_chair():
    p = Part("barber_chair")
    p.add("cyl", "metal", (0, 0, 0.2), (0.4, 0.4, 0.4), seg=8, taper=0.5)
    p.add("box", "brick", (0, 0, 0.5), (0.6, 0.6, 0.14))
    p.add("box", "brick", (0, -0.3, 0.95), (0.6, 0.12, 0.8), rot=(-0.2, 0, 0))
    for x in (-0.33, 0.33):
        p.add("box", "wood_dark", (x, 0.02, 0.72), (0.08, 0.55, 0.06))
    p.add("box", "metal", (0, 0.45, 0.3), (0.4, 0.1, 0.04), rot=(0.6, 0, 0))
    p.build()


@asset
def mirror():
    """Wall mirror 0.7 x 1.0 m (back at y = 0)."""
    p = Part("mirror")
    p.add("box", "gold", (0, 0.02, 1.6), (0.7, 0.04, 1.0))
    p.add("box", "water", (0, 0.045, 1.6), (0.58, 0.01, 0.88))
    p.add("box", "white", (0.12, 0.052, 1.75), (0.08, 0.005, 0.4), rot=(0, 0.5, 0))
    p.build()


@asset
def washbasin():
    p = Part("washbasin")
    p.add("box", "wood", (0, 0, 0.4), (0.7, 0.45, 0.8))
    p.add("cyl", "white", (0, 0, 0.86), (0.5, 0.36, 0.12), seg=10, taper=1.2)
    p.add("cyl", "water", (0, 0, 0.9), (0.44, 0.3, 0.02), seg=10)
    p.add("cyl", "white", (0.22, -0.12, 1.0), (0.12, 0.12, 0.26), seg=8)
    p.build()


@asset
def stove():
    """Pot-belly stove with a stovepipe up to 3.2 m."""
    p = Part("stove")
    p.add("cyl", "charcoal", (0, 0, 0.15), (0.5, 0.5, 0.1), seg=8)
    for a in range(3):
        aa = a * math.tau / 3
        p.add("box", "charcoal", (math.cos(aa) * 0.18, math.sin(aa) * 0.18, 0.06), (0.06, 0.06, 0.12))
    p.add("sphere", "charcoal", (0, 0, 0.55), (0.62, 0.62, 0.7), sub=1)
    p.add("box", "lamp_glow", (0, 0.29, 0.45), (0.2, 0.02, 0.14))
    p.add("cyl", "charcoal", (0, 0, 0.98), (0.4, 0.4, 0.12), seg=8)
    p.add("cyl", "metal", (0, 0, 2.1), (0.14, 0.14, 2.2), seg=8)
    p.build()


@asset
def candle_stand():
    p = Part("candle_stand")
    p.add("cyl", "gold", (0, 0, 0.03), (0.35, 0.35, 0.06), seg=8)
    p.add("cyl", "gold", (0, 0, 0.75), (0.05, 0.05, 1.45), seg=6)
    p.add("cyl", "gold", (0, 0, 1.5), (0.16, 0.16, 0.04), seg=8)
    p.add("cyl", "cream", (0, 0, 1.63), (0.07, 0.07, 0.22), seg=6)
    p.add("cone", "lamp_glow", (0, 0, 1.78), (0.05, 0.05, 0.08), seg=6)
    p.build()


@asset
def hat_rack():
    p = Part("hat_rack")
    p.add("cyl", "wood_dark", (0, 0, 0.9), (0.06, 0.06, 1.8), seg=6)
    p.add("cyl", "wood_dark", (0, 0, 0.03), (0.5, 0.5, 0.06), seg=8)
    for i in range(4):
        a = i * math.pi / 2
        p.add("cyl", "wood", (math.cos(a) * 0.12, math.sin(a) * 0.12, 1.7), (0.03, 0.03, 0.26), rot=(math.sin(a) * 0.8, -math.cos(a) * 0.8, 0), seg=5)
    p.build()


@asset
def anvil():
    p = Part("anvil")
    p.add("cyl", "wood_dark", (0, 0, 0.3), (0.5, 0.5, 0.6), seg=8)
    p.add("box", "metal", (0, 0, 0.68), (0.25, 0.3, 0.16))
    p.add("box", "metal", (0, 0, 0.82), (0.3, 0.55, 0.12))
    p.add("cone", "metal", (0, 0.42, 0.82), (0.2, 0.25, 0.3), rot=(-math.pi / 2, 0, 0), seg=4)
    p.build()


def main():
    for o in list(bpy.data.objects):  # factory scene ships a cube/camera/light
        bpy.data.objects.remove(o, do_unlink=True)
    for name, fn in ASSETS.items():
        if ONLY and name not in ONLY:
            continue
        fn()
        export(name)


main()
