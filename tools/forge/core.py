"""Asset Forge core: palette materials, the Part mesh builder, export, manifest and budgets.

Every generator module (tools/blender/generate_assets.py and tools/forge/families/*.py) builds
models with Part and registers them with @asset. tools/blender/generate_assets.py is the entry:
    blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models [name ...]

Conventions (ART_DIRECTION.md, CLAUDE.md):
- Blender is Z-up; the glTF exporter converts to Godot Y-up. Front = Blender +Y = Godot -Z.
- Metres; origin on the ground at the footprint centre unless a docstring says otherwise
  (doors and wings: hinge; wall items: back face).
- Material names are palette keys: Godot recolors by name (Visuals.tint / Visuals.texture).
- Low poly with big facets: 6-12 segments for round things, chamfered (bevel=) edges instead of
  raw cubes, no textures baked here (Godot adds painted detail maps by material name).
"""
import bpy, bmesh, json, math, os, sys
from mathutils import Matrix, Vector, Euler

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = os.path.abspath(argv[0] if argv else "assets/models")
ONLY = set(argv[1:])
os.makedirs(OUT, exist_ok=True)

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
    # forge v2 slots (Godot tints them per item)
    "glass_clear": "CFE0D8", "liquid": "C8892E", "foam": "F6EEDC", "label": "EFE3C8", "label_ink": "A4452C",
    "cap": "4A2C1A", "brass": "C9A24A", "iron": "3E3A36", "leather": "7A4A2A", "cloth_red": "A4452C",
    "cloth_green": "5F7A4E", "mirror": "7E8E8A", "ceramic": "D8CDB4", "jacket": "5A4636", "beard": "4A3426",
    "accent": "C8892E", "lips": "B56B5A", "fur": "8A6A4A", "fur_dark": "3A2E26", "beak": "D9A23A", "comb": "B8452C",
    "leaf": "6E8F4E", "dry": "B89A5E",
    "skin_vein": "B06A50", "skin_shade": "CF9272",
}
AUTO_BEVEL = True  # see Part.add: pass bevel=-1 to keep a sharp box
EMISSIVE = {"lamp_glow": 4.0, "window_light": 1.2}
TRANSLUCENT = {"glass_clear": 0.35}


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def mat(name):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    if bpy.app.version < (5, 0, 0):
        m.use_nodes = True
    col = (*lin(PALETTE[name]), TRANSLUCENT.get(name, 1.0))
    m.diffuse_color = col
    nt = m.node_tree
    if nt:
        b = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
        if b is None:
            b = nt.nodes.new("ShaderNodeBsdfPrincipled")
            out = next((n for n in nt.nodes if n.type == 'OUTPUT_MATERIAL'), None) or nt.nodes.new("ShaderNodeOutputMaterial")
            nt.links.new(b.outputs[0], out.inputs[0])
        b.inputs["Base Color"].default_value = col
        b.inputs["Roughness"].default_value = 0.35 if name.startswith(("glass", "liquid")) else 0.08 if name == "mirror" else 0.9
        if name == "mirror":
            b.inputs["Metallic"].default_value = 0.9
        if name in ("brass", "gold", "metal", "iron"):
            b.inputs["Metallic"].default_value = 0.6
            b.inputs["Roughness"].default_value = 0.45
        if name in EMISSIVE:
            b.inputs["Emission Color"].default_value = col
            b.inputs["Emission Strength"].default_value = EMISSIVE[name]
        if name in TRANSLUCENT:
            b.inputs["Alpha"].default_value = TRANSLUCENT[name]
            try:
                m.surface_render_method = 'BLENDED'
            except Exception:
                pass
    return m


class Part:
    """Accumulates primitives into one mesh with one material slot per palette colour.

    kinds: box, cyl, cone, sphere, lathe (profile=[(r, z), ...] revolved around Z, loc/size
    still apply), prism (profile=[(x, z), ...] extruded along Y by size[1]).
    bevel: chamfer width for box/prism edges (one segment: big readable facets).
    """

    def __init__(self, name):
        self.name, self.bm, self.mats = name, bmesh.new(), []

    def add(self, kind, material, loc=(0, 0, 0), size=(1, 1, 1), rot=(0, 0, 0), seg=8, taper=1.0, sub=1,
            deform=None, bevel=0.0, profile=None, cap=True):
        t = bmesh.new()
        if kind == "box":
            bmesh.ops.create_cube(t, size=1.0)
        elif kind in ("cyl", "cone"):
            bmesh.ops.create_cone(t, cap_ends=True, cap_tris=False, segments=seg,
                                  radius1=0.5, radius2=0.0 if kind == "cone" else 0.5 * taper, depth=1.0)
        elif kind == "sphere":
            bmesh.ops.create_icosphere(t, subdivisions=sub, radius=0.5)
        elif kind == "lathe":
            _lathe(t, profile, seg, cap)
        elif kind == "prism":
            _prism(t, profile)
        m = Matrix.Translation(loc) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        bmesh.ops.transform(t, matrix=m, verts=t.verts)
        if bevel == 0.0 and kind == "box" and AUTO_BEVEL:
            # chamfer every box a little (12% of its thinnest side, max 2 cm): no raw cubes
            thin = min(size)
            bevel = min(0.02, thin * 0.12) if thin >= 0.04 else 0.0  # small items (books, jars) stay sharp
        if kind == "box":
            # Keep the bevel below half the thickness so opposite chamfers cannot collapse.
            bevel = min(bevel, min(size) * 0.45)
        if bevel > 0.0:
            bmesh.ops.bevel(t, geom=list(t.edges), offset=bevel, segments=1, affect='EDGES', profile=0.5,
                            clamp_overlap=True)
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

    def loft(self, material, sections, seg=8, side=(1, 0, 0), materials=None):
        """Organic tube: joins elliptical rings. sections = [(centre, half_width, half_depth), ...];
        each ring is perpendicular to the path, `side` is its width axis. A radius of 0 closes to a point.
        materials (optional): one per span to paint bands (muzzle, socks, blaze). Faceted, no smoothing."""
        side = Vector(side)
        cs = [Vector(c) for c, _, _ in sections]
        rings = []
        for i, (_, w, d) in enumerate(sections):
            axis = (cs[min(i + 1, len(cs) - 1)] - cs[max(i - 1, 0)]).normalized()
            sd = (side - axis * side.dot(axis)).normalized()
            up = sd.cross(axis).normalized()
            if w <= 1e-6 and d <= 1e-6:
                rings.append([self.bm.verts.new(cs[i])])
            else:
                rings.append([self.bm.verts.new(cs[i] + sd * (w * math.cos(2 * math.pi * k / seg)) + up * (d * math.sin(2 * math.pi * k / seg)))
                              for k in range(seg)])
        mats = materials or [material] * (len(sections) - 1)
        new = []
        for span, (a, b) in enumerate(zip(rings, rings[1:])):
            m = mats[min(span, len(mats) - 1)]
            if m not in self.mats:
                self.mats.append(m)
            for k in range(seg):
                j = (k + 1) % seg
                if len(a) == 1:
                    vs = (a[0], b[k], b[j])
                elif len(b) == 1:
                    vs = (a[k], b[0], a[j])
                else:
                    vs = (a[k], b[k], b[j], a[j])
                f = self.bm.faces.new(vs)
                f.material_index = self.mats.index(m)
                new.append(f)
        for ring, m in ((rings[0], mats[0]), (rings[-1], mats[-1])):
            if len(ring) > 1:
                f = self.bm.faces.new(ring)
                f.material_index = self.mats.index(m)
                new.append(f)
        bmesh.ops.recalc_face_normals(self.bm, faces=new)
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


def _lathe(t, profile, seg, cap):
    """Revolves [(r, z), ...] around Z. Points with r = 0 become a single apex vertex (closed ends);
    open ends are capped with an n-gon when cap is True."""
    rings = []
    for r, z in profile:
        if r <= 1e-6:
            rings.append([t.verts.new((0, 0, z))])
        else:
            rings.append([t.verts.new((r * math.cos(2 * math.pi * i / seg), r * math.sin(2 * math.pi * i / seg), z))
                          for i in range(seg)])
    for a, b in zip(rings, rings[1:]):
        if len(a) == 1 and len(b) == 1:
            continue
        for i in range(seg):
            j = (i + 1) % seg
            if len(a) == 1:
                t.faces.new((a[0], b[j], b[i]))
            elif len(b) == 1:
                t.faces.new((a[i], a[j], b[0]))
            else:
                t.faces.new((a[i], a[j], b[j], b[i]))
    if cap:
        if len(rings[0]) > 1:
            t.faces.new(list(reversed(rings[0])))
        if len(rings[-1]) > 1:
            t.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)


def _prism(t, profile):
    """Extrudes a closed [(x, z), ...] outline (counter-clockwise seen from -Y) 1 m along Y, centred."""
    front = [t.verts.new((x, -0.5, z)) for x, z in profile]
    back = [t.verts.new((x, 0.5, z)) for x, z in profile]
    n = len(profile)
    t.faces.new(front)
    t.faces.new(list(reversed(back)))
    for i in range(n):
        j = (i + 1) % n
        t.faces.new((front[j], front[i], back[i], back[j]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)


def empty(name, loc=(0, 0, 0), parent=None):
    o = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    if parent:
        o.parent = parent
    return o


# ------------------------------------------------------------------ registry, manifest, export
ASSETS = {}  # name -> (builder, family, triangle budget)
MANIFEST = os.path.join(OUT, "MANIFEST.json")
BUDGETS = {"legacy": 2500, "furniture": 1500, "glassware": 400, "bottles": 500, "barrels": 1200,
           "crates": 800, "decor": 1500, "equipment": 1500, "saloon": 3000, "animals": 2500,
           "vegetation": 800, "characters": 9000, "building_kit": 3000, "vehicles": 4500, "props": 1500}


def asset(fn=None, family="legacy", budget=None):
    """@asset or @asset(family="bottles", budget=300): registers a builder named like the model."""
    def reg(f):
        ASSETS[f.__name__] = (f, family, budget or BUDGETS.get(family, 2000))
        return f
    return reg(fn) if fn else reg


def _stats():
    tris, lo, hi, mats = 0, Vector((1e9,) * 3), Vector((-1e9,) * 3), set()
    for o in bpy.context.scene.objects:
        if o.type != 'MESH':
            continue
        mw = o.matrix_world
        for p in o.data.polygons:
            tris += len(p.vertices) - 2
        for v in o.data.vertices:
            w = mw @ v.co
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
        mats.update(m.name for m in o.data.materials if m)
    if tris == 0:
        lo = hi = Vector((0, 0, 0))
    # Godot axes: x, y = blender z, z = -blender y
    size = hi - lo
    return tris, [round(size.x, 3), round(size.z, 3), round(size.y, 3)], sorted(mats)


def export(name, family="legacy", budget=2500, animations=False):
    tris, size, mats = _stats()
    for o in bpy.context.scene.objects:
        o.select_set(True)
    kw = dict(filepath=os.path.join(OUT, name + ".glb"), export_format='GLB', use_selection=True,
              export_apply=not animations, export_yup=True)
    if animations:
        kw.update(export_animations=True, export_animation_mode='ACTIONS', export_skins=True,
                  export_vertex_color='ACTIVE')  # characters carry a mottled colour attribute
    bpy.ops.export_scene.gltf(**kw)
    for o in list(bpy.context.scene.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)
    for a in list(bpy.data.actions):
        bpy.data.actions.remove(a)
    for arm in list(bpy.data.armatures):
        bpy.data.armatures.remove(arm)
    ok = tris <= budget
    _MANIFEST[name] = {"family": family, "tris": tris, "budget": budget, "size_m": size, "materials": mats,
                       "within_budget": ok}
    print("EXPORTED", name, "%d tris%s" % (tris, "" if ok else " OVER BUDGET %d" % budget))


_MANIFEST = {}


def run():
    """Builds every registered asset (or the names given on the command line) and updates the manifest."""
    for o in list(bpy.data.objects):  # factory scene ships a cube/camera/light
        bpy.data.objects.remove(o, do_unlink=True)
    if os.path.exists(MANIFEST):
        with open(MANIFEST, encoding="utf-8") as f:
            _MANIFEST.update(json.load(f))
    for name, (fn, family, budget) in ASSETS.items():
        if ONLY and name not in ONLY and family not in ONLY:
            continue
        anim = fn() is True  # builders that return True carry armature animations
        export(name, family, budget, anim)
    with open(MANIFEST, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(_MANIFEST.items())), f, indent=1)
