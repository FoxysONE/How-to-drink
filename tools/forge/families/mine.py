"""La Mine de Dusty Spur (owner's concept sheet assets/concepts/ville/mine.png, 2026-12-13).

A red canyon cliff with a timber-framed tunnel portal (sign board above, Label3D key MINE_SIGN), a short
timbered gallery going into the rock (sealed inward-facing shell, timber sets every 2 m, a wider chamber
at the end with the gold vein), a wooden headframe with its sheave wheel and the hoist house on stilts
(chimney, cable to the wheel), a board shack, an open sorting shelter, ore carts (empty, gold, coal),
1 m rail pieces, hanging lanterns, crates, a dynamite crate, tools, a fence section and a signpost.
Placed by scripts/world/mine.gd. Front = Blender +Y (Godot -Z); from the yard the viewer's right is -x.
Origins on the ground; mine_cliff / mine_portal / mine_gallery share theirs: the tunnel axis at the
cliff face, the gallery runs along -Y (into the rock).
Regenerate: blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models mine
"""
import bmesh, math, random
from mathutils import Vector
from core import PALETTE, Part, asset
from .canyon import BANDS, _band, _cap, _object

PALETTE.update({
    "mn_roof": "7E766E", "mn_roof_d": "6A625C", "mn_ore": "3B3431", "mn_dirt": "7A5638",
    "mn_tunnel": "5E3A2E", "mn_tunnel_d": "4A2E26", "mn_sign": "6B4226", "mn_paint": "EFD9A8",
    "mn_tnt": "B0362C",
})

SLOT = 3.0          # half width of the slot cut in the cliff for the gallery
LINTEL = 4.3        # bottom of the rock above the tunnel
DEPTH = 15.0        # cliff depth (Blender -Y)
GAL_LEN = 12.5      # gallery length (Blender -Y)
CHAMBER = 8.4       # where the corridor widens into the end chamber


def beam(p, m, a, b, w=0.2, d=None):
    """Box beam from a to b (square w x d section)."""
    a, b = Vector(a), Vector(b)
    v = b - a
    e = v.to_track_quat('Z', 'Y').to_euler()
    p.add("box", m, tuple((a + b) / 2), (w, d or w, v.length), rot=tuple(e))


# ------------------------------------------------------------------ cliff
def _mass(name, rng, x0, x1, z0, z1, round_l, round_r, strata=4):
    """A banded rock mass: jittered front edge (y >= 0), straight back at -DEPTH, rounded free ends,
    every stratum receding a little; flat sides where it meets the tunnel slot."""
    front = []
    n = max(3, int((x1 - x0) / 1.6))
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        edge = (i == 0 and not round_l) or (i == n and not round_r)
        front.append((x, 0.0 if edge else rng.uniform(0.0, 0.9)))
    pts = list(reversed(front))  # +x to -x along the front
    if round_l:
        for k in range(1, 5):  # round the -x end back towards the rear
            a = math.pi / 2 * k / 5
            pts.append((x0 - math.sin(a) * 2.2 + 2.2 * (1 - math.cos(a)) * 0.2, -math.sin(a) * DEPTH * 0.5 - (1 - math.cos(a)) * 1.5))
    pts.append((x0, -DEPTH))
    pts.append((x1, -DEPTH))
    if round_r:
        for k in range(4, 0, -1):
            a = math.pi / 2 * k / 5
            pts.append((x1 + math.sin(a) * 2.2, -math.sin(a) * DEPTH * 0.5 - (1 - math.cos(a)) * 1.5))
    bm = bmesh.new()
    mats = BANDS + ["rock_cap", "rock_talus"]
    prev, z = pts, z0
    bottom = None
    for i in range(strata):
        za = z0 + (z1 - z0) * (i + 1) / strata + (rng.uniform(-0.4, 0.4) if i < strata - 1 else 0.0)
        nxt = [(x, y - (0.35 + rng.uniform(0.0, 0.25) if y > -DEPTH + 0.5 else 0.0)) for x, y in prev]
        lo, hi = _band(bm, prev, z, nxt, za, (i + 1 + (1 if z0 > 1 else 0)) % len(BANDS))
        if bottom is None:
            bottom = lo
        prev, z = nxt, za
    _cap(bm, hi, len(BANDS))
    _cap(bm, bottom, len(BANDS) + 1, up=False)
    return _object(name, bm, mats)


@asset(family="mine", budget=3000)
def mine_cliff():
    """Canyon cliff the mine is dug into, about 31 x 15 m, 9 to 13 m high, with a slot for the gallery
    (|x| < 3, under LINTEL) closed at the back. Origin: tunnel axis at the cliff face."""
    rng = random.Random(1849)
    _mass("mine_cliff_l2", rng, 7.5, 15.0, -0.4, 9.5, False, True, 4)
    _mass("mine_cliff_l1", rng, SLOT, 8.0, -0.4, 12.5, False, False, 5)
    _mass("mine_cliff_top", rng, -SLOT - 0.3, SLOT + 0.3, LINTEL, 11.8, False, False, 4)
    _mass("mine_cliff_r1", rng, -9.0, -SLOT, -0.4, 13.5, False, False, 5)
    _mass("mine_cliff_r2", rng, -15.5, -8.5, -0.4, 10.5, False, False, 4)
    _mass("mine_cliff_r3", rng, -19.5, -15.0, -0.4, 6.0, True, False, 3)  # a lower step at the end
    p = Part("mine_cliff_plug")  # the back of the slot: never open to the sky behind the gallery
    p.add("box", "rock_wine", (0, -GAL_LEN - 1.6, LINTEL / 2), (2 * SLOT + 0.4, 2.4, LINTEL + 0.2), bevel=-1)
    for x, y, s in [(10.5, 2.0, 1.3), (12.8, 1.2, 0.9), (-11.5, 1.8, 1.5), (-13.6, 0.6, 1.0), (5.2, 1.4, 0.7)]:
        p.add("sphere", "rock_talus", (x, y, s * 0.25), (s * 1.4, s * 1.1, s * 0.9), sub=1,
              rot=(0, 0, rng.uniform(0, 3)))
    p.build()


# ------------------------------------------------------------------ portal
def _lantern(p, x, y, z):
    """Small lantern hanging at (x, y, z) (top of its handle)."""
    p.add("box", "iron", (x, y, z - 0.05), (0.02, 0.02, 0.1), bevel=-1)
    p.add("cone", "iron", (x, y, z - 0.16), (0.26, 0.26, 0.14), seg=4, rot=(0, 0, 0.785))
    p.add("box", "lamp_glow", (x, y, z - 0.38), (0.15, 0.15, 0.26), bevel=-1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("box", "iron", (x + sx * 0.08, y + sy * 0.08, z - 0.38), (0.025, 0.025, 0.3), bevel=-1)
    p.add("box", "iron", (x, y, z - 0.54), (0.2, 0.2, 0.05), bevel=-1)


def _picks(p, x, y, z, s, m="mn_paint"):
    """Crossed pickaxes emblem on a board face (+Y), centred at (x, y, z)."""
    for k in (-1, 1):
        a = k * 0.75
        p.add("box", m, (x, y, z), (0.07 * s, 0.04, 0.9 * s), rot=(0, a, 0), bevel=-1)
        hx, hz = x + math.sin(a) * 0.42 * s, z + math.cos(a) * 0.42 * s
        p.add("box", m, (hx, y, hz), (0.55 * s, 0.045, 0.09 * s), rot=(0, a, 0), bevel=-1)


@asset(family="mine", budget=3500)
def mine_portal():
    """Timber-framed tunnel entrance: big posts against the rock, header, braces, boarded sides, arched
    sign board with crossed picks (text: Label3D MINE_SIGN in Godot), two lanterns on brackets.
    Opening |x| < 1.6, 3.3 m high; origin on the tunnel axis at the cliff face."""
    rng = random.Random(7)
    p = Part("mine_portal")
    for s in (-1, 1):
        # main posts and the inner tunnel posts
        p.add("box", "wood", (s * 2.75, 0.55, 2.2), (0.5, 0.5, 4.4))
        p.add("box", "wood_dark", (s * 1.75, 0.15, 1.7), (0.3, 0.3, 3.4))
        for k in range(3):  # boards closing the slot between the posts
            p.add("box", "wood_light" if k % 2 else "wood_pale", (s * (1.95 + k * 0.2), 0.1, 1.9),
                  (0.2, 0.08, 3.8), rot=(0, rng.uniform(-0.02, 0.02), 0))
        beam(p, "wood_dark", (s * 2.75, 0.55, 3.0), (s * 1.75, 0.35, 3.75), 0.22)  # knee braces
        p.add("box", "wood_dark", (s * 2.75, 0.55, 0.12), (0.7, 0.7, 0.24))  # footing
    p.add("box", "wood", (0, 0.55, 4.15), (6.6, 0.55, 0.5))       # header
    p.add("box", "wood_dark", (0, 0.2, 3.5), (3.9, 0.35, 0.35))   # tunnel cap
    p.add("box", "wood_pale", (0, 0.08, 3.9), (3.6, 0.08, 0.5))   # boards above the cap
    for x in (-2.2, -0.75, 0.75, 2.2):  # rafters poking out over the header
        p.add("box", "wood_dark", (x, 0.6, 4.5), (0.18, 1.5, 0.18))
    # sign board on two short posts, arched top
    for s in (-1, 1):
        p.add("box", "wood_dark", (s * 1.6, 0.6, 4.95), (0.18, 0.18, 1.2))
    p.add("box", "mn_sign", (0, 0.72, 5.15), (3.8, 0.12, 1.1))
    p.add("cyl", "mn_sign", (0, 0.72, 5.65), (1.6, 0.12, 0.7), rot=(math.pi / 2, 0, 0), seg=10)
    p.add("box", "wood_dark", (0, 0.74, 4.58), (3.9, 0.14, 0.1), bevel=-1)
    _picks(p, 0, 0.8, 5.88, 0.42)
    for s in (-1, 1):
        beam(p, "iron", (s * 2.75, 0.8, 3.4), (s * 2.75, 1.25, 3.4), 0.04)
        _lantern(p, s * 2.75, 1.25, 3.4)
    p.build()


# ------------------------------------------------------------------ gallery
def _ring(w, h, y, rng, jitter):
    """Gallery cross-section at depth y: floor corners, walls, rounded crown (x, y, z points)."""
    prof = [(-0.92, 0.0), (-1.0, 0.45), (-0.97, 0.75), (-0.72, 0.93), (-0.35, 1.0), (0.0, 1.0),
            (0.35, 1.0), (0.72, 0.93), (0.97, 0.75), (1.0, 0.45), (0.92, 0.0)]
    out = []
    for i, (u, v) in enumerate(prof):
        j = 0.0 if i in (0, len(prof) - 1) else rng.uniform(-jitter, jitter)
        out.append((u * w + j * (1 if u > 0 else -1), y, v * h + (rng.uniform(-jitter, jitter) * 0.6 if v > 0.1 else 0.0)))
    return out


@asset(family="mine", budget=4500)
def mine_gallery():
    """Walkable timbered gallery: an inward-facing rock tube (|x| < 1.75, 3.2 m) from the cliff face
    12.5 m into the rock, widening into a 5.4 m chamber at the end; dirt floor, timber sets every 2 m
    with lagging stringers. Rails and carts are placed by Godot (mine_rail, mine_cart_*)."""
    rng = random.Random(1872)
    bm = bmesh.new()
    mats = ["mn_tunnel", "mn_tunnel_d", "mn_dirt", "rock_wine"]
    ys = [0.4, -1.0, -2.5, -4.0, -5.5, -7.0, -CHAMBER, -9.4, -10.6, -11.8, -GAL_LEN]
    rings = []
    for y in ys:
        wide = y <= -CHAMBER - 0.5
        w, h = (2.7, 3.6) if wide else (1.72, 3.15)
        rings.append([bm.verts.new(c) for c in _ring(w, h, y, rng, 0.12 if y < 0.0 else 0.0)])
    faces = []
    for k in range(len(rings) - 1):
        a, b = rings[k], rings[k + 1]
        for i in range(len(a) - 1):
            f = bm.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
            f.material_index = (k + (i > 4)) % 2
            faces.append(f)
        f = bm.faces.new((a[-1], a[0], b[0], b[-1]))  # floor strip
        f.material_index = 2
        faces.append(f)
    end = bm.faces.new(rings[-1])
    end.material_index = 3
    faces.append(end)
    bm.normal_update()
    for f in faces:  # every face looks inwards, towards the gallery axis
        c = f.calc_center_median()
        axis = Vector((0.0, c.y, 1.4))
        if f.material_index == 2:
            want = Vector((0, 0, 1))
        elif f is end:
            want = Vector((0, 1, 0))
        else:
            want = axis - c
        if f.normal.dot(want) < 0:
            f.normal_flip()
    me_mats = mats
    o = bpy_obj("mine_gallery_shell", bm, me_mats)
    p = Part("mine_gallery_timber")
    for y in [-0.9, -2.9, -4.9, -6.9]:  # timber sets in the corridor
        for s in (-1, 1):
            p.add("box", "wood_dark", (s * 1.42, y, 1.38), (0.22, 0.24, 2.76), rot=(0, s * 0.04, 0))
        p.add("box", "wood", (0, y, 2.84), (3.3, 0.26, 0.26))
    for y in [-9.0, -11.0]:  # wider sets in the chamber
        for s in (-1, 1):
            p.add("box", "wood_dark", (s * 2.3, y, 1.6), (0.24, 0.26, 3.2), rot=(0, s * 0.03, 0))
        p.add("box", "wood", (0, y, 3.2), (4.9, 0.28, 0.28))
    for x in (-0.95, 0.0, 0.95):  # lagging along the crown
        p.add("box", "wood_light", (x, -3.9, 3.02), (0.26, 6.6, 0.08), bevel=-1)
    for x in (-1.5, 0.0, 1.5):
        p.add("box", "wood_light", (x, -10.0, 3.38), (0.26, 2.6, 0.08), bevel=-1)
    # side props in the chamber: a shoring stack and a cave-in of timber at the very end
    for k in range(4):
        p.add("box", "wood_pale", (2.1, -9.6 - k * 0.05, 0.12 + k * 0.2), (0.22, 1.6, 0.18), rot=(0, 0, 0.05 * k))
    beam(p, "wood_dark", (-1.6, -12.35, 0.0), (0.6, -12.3, 2.9), 0.24)
    beam(p, "wood_dark", (1.4, -12.35, 0.0), (-0.4, -12.3, 3.1), 0.22)
    p.build()


def bpy_obj(name, bm, materials):
    """Like canyon._object but keeps the hand-set face normals (no recalculation)."""
    import bpy
    from core import mat
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for m in materials:
        me.materials.append(mat(m))
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


# ------------------------------------------------------------------ headframe + hoist house
def _gable(p, m, cx, cy, z, w, l, h, along_y=True, over=0.3, ends="wood_light"):
    """Gable roof over a w (across) x l (along the ridge) body, ridge along Y (or X), eaves at z;
    `ends` closes the two gable triangles."""
    prof = [(-w / 2 - over, 0.0), (w / 2 + over, 0.0), (w / 2 + over, 0.08), (0.0, h + 0.08 + over * h / (w / 2)),
            (-w / 2 - over, 0.08)]
    rot = (0, 0, 0 if along_y else math.pi / 2)
    p.add("prism", m, (cx, cy, z - over * h / (w / 2)), (1, l + 2 * over, 1), profile=prof, rot=rot)
    if ends:
        for s in (-1, 1):
            off = (0, s * (l / 2 - 0.02)) if along_y else (s * (l / 2 - 0.02), 0)
            p.add("prism", ends, (cx + off[0], cy + off[1], z), (1, 0.06, 1),
                  profile=[(-w / 2, 0.0), (w / 2, 0.0), (0.0, h)], rot=rot)


def _board_box(p, rng, cx, cy, z0, w, d, h, mats=("wood", "wood_light", "wood_pale")):
    """Board-clad box: core plus vertical boards on the four faces."""
    p.add("box", "wood_dark", (cx, cy, z0 + h / 2), (w - 0.06, d - 0.06, h), bevel=-1)
    for side in range(4):
        along = w if side < 2 else d
        n = max(2, int(along / 0.36))
        for i in range(n):
            u = -along / 2 + along * (i + 0.5) / n
            m = mats[rng.randrange(len(mats))]
            hh = h - rng.uniform(0, 0.05)
            if side < 2:
                s = 1 if side == 0 else -1
                p.add("box", m, (cx + u, cy + s * d / 2, z0 + hh / 2), (along / n - 0.03, 0.06, hh), bevel=-1)
            else:
                s = 1 if side == 2 else -1
                p.add("box", m, (cx + s * w / 2, cy + u, z0 + hh / 2), (0.06, along / n - 0.03, hh), bevel=-1)


def _window(p, x, y, z, w=0.7, h=0.7, face_x=False):
    if face_x:
        p.add("box", "charcoal", (x, y, z), (0.05, w, h), bevel=-1)
        p.add("box", "wood_pale", (x, y, z), (0.08, w + 0.14, 0.07), bevel=-1)
        p.add("box", "wood_pale", (x, y, z), (0.08, 0.06, h), bevel=-1)
        for s in (-1, 1):
            p.add("box", "wood_pale", (x, y, z + s * h / 2), (0.1, w + 0.18, 0.08), bevel=-1)
    else:
        p.add("box", "charcoal", (x, y, z), (w, 0.05, h), bevel=-1)
        p.add("box", "wood_pale", (x, y, z), (w + 0.14, 0.08, 0.07), bevel=-1)
        p.add("box", "wood_pale", (x, y, z), (0.06, 0.08, h), bevel=-1)
        for s in (-1, 1):
            p.add("box", "wood_pale", (x, y, z + s * h / 2), (w + 0.18, 0.1, 0.08), bevel=-1)


@asset(family="mine", budget=9000)
def mine_headframe():
    """Wooden headframe (about 11.5 m) over the shaft with its sheave wheel under a small roof, backstay
    legs, a ladder, and the hoist house on stilts at -x with a chimney; cables run from the hoist drum
    to the wheel. Origin: ground, tower centre. Hoist house centre at (-6.6, 0.6)."""
    rng = random.Random(1859)
    p = Part("mine_headframe")
    B, T, H = 1.9, 0.95, 9.6
    corners = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    for sx, sy in corners:
        beam(p, "wood", (sx * B, sy * B, 0.0), (sx * T, sy * T, H), 0.26)
        p.add("box", "wood_dark", (sx * B, sy * B, 0.15), (0.6, 0.6, 0.3))
    levels = [0.4, 3.4, 6.5, H]
    def at(sx, sy, z):
        k = z / H
        r = B + (T - B) * k
        return (sx * r, sy * r, z)
    for i, z in enumerate(levels):
        for a in range(4):
            c0, c1 = corners[a], corners[(a + 1) % 4]
            beam(p, "wood_dark", at(*c0, z), at(*c1, z), 0.18)
        if i < len(levels) - 1:
            z1 = levels[i + 1]
            for a in range(4):
                c0, c1 = corners[a], corners[(a + 1) % 4]
                beam(p, "wood_light", at(*c0, z), at(*c1, z1), 0.12)
                beam(p, "wood_light", at(*c1, z), at(*c0, z1), 0.12)
    # top deck, sheave posts and roof
    p.add("box", "wood_pale", (0, 0, H + 0.08), (2.5, 2.5, 0.16))
    for s in (-1, 1):
        p.add("box", "wood_dark", (s * 0.95, 0, H + 1.05), (0.18, 0.5, 1.9))
    wc = Vector((0, 0.0, H + 1.25))
    R = 0.95
    for k in range(12):  # rim
        a0, a1 = 2 * math.pi * k / 12, 2 * math.pi * (k + 1) / 12
        beam(p, "wood_dark", (math.cos(a0) * R, 0.0, wc.z + math.sin(a0) * R),
             (math.cos(a1) * R, 0.0, wc.z + math.sin(a1) * R), 0.1, 0.12)
    for k in range(6):  # spokes
        a = math.pi * k / 6
        beam(p, "wood", (math.cos(a) * R, 0.0, wc.z + math.sin(a) * R),
             (-math.cos(a) * R, 0.0, wc.z - math.sin(a) * R), 0.06)
    p.add("cyl", "iron", tuple(wc), (0.3, 0.3, 1.95), rot=(0, math.pi / 2, 0), seg=8)
    for s in (-1, 1):  # roof posts
        for t in (-1, 1):
            p.add("box", "wood_dark", (s * 1.1, t * 0.75, H + 1.25), (0.14, 0.14, 2.3))
    _gable(p, "mn_roof", 0, 0, H + 2.4, 1.6, 2.4, 0.8, along_y=False, ends=None)
    # backstay legs towards the hoist house
    for sy in (-1, 1):
        beam(p, "wood", (-T, sy * T, H - 0.3), (-4.4, sy * 1.1, 0.0), 0.24)
        beam(p, "wood_light", (-T - 0.9, sy * T, H - 2.9), (-T, sy * B * 0.65, 3.4), 0.12)
    # ladder on the front face
    for s in (-1, 1):
        beam(p, "wood_pale", (s * 0.25, B + 0.12, 0.0), (s * 0.25, T + 0.12, H), 0.07)
    for k in range(int(H / 0.45)):
        z = 0.3 + k * 0.45
        y = B + 0.12 + (T - B) * z / H
        p.add("box", "wood_pale", (0, y + 0.02, z), (0.55, 0.06, 0.05), bevel=-1)
    # shaft collar and hoist cage at the bottom
    p.add("box", "wood_dark", (0, 0, 0.3), (2.4, 2.4, 0.6))
    p.add("box", "charcoal", (0, 0, 0.61), (1.6, 1.6, 0.03), bevel=-1)
    for sx, sy in corners:
        p.add("box", "iron", (sx * 0.55, sy * 0.55, 1.7), (0.06, 0.06, 2.2), bevel=-1)
    p.add("box", "wood", (0, 0, 2.85), (1.25, 1.25, 0.12))
    beam(p, "iron", (0, 0, 2.9), (0, 0, wc.z - R), 0.03)
    # hoist house on stilts
    hx, hy, hz = -6.6, 0.6, 1.25
    w, d, h = 3.8, 3.4, 2.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("box", "wood_dark", (hx + sx * (w / 2 - 0.15), hy + sy * (d / 2 - 0.15), hz / 2), (0.24, 0.24, hz))
        beam(p, "wood_light", (hx + sx * (w / 2 - 0.15), hy - d / 2 + 0.15, 0.1), (hx + sx * (w / 2 - 0.15), hy + d / 2 - 0.15, hz - 0.1), 0.1)
    for sy in (-1, 1):
        beam(p, "wood_light", (hx - w / 2 + 0.15, hy + sy * (d / 2 - 0.15), 0.1), (hx + w / 2 - 0.15, hy + sy * (d / 2 - 0.15), hz - 0.1), 0.1)
    p.add("box", "wood_dark", (hx, hy, hz - 0.06), (w + 0.3, d + 0.3, 0.14))
    _board_box(p, rng, hx, hy, hz, w, d, h)
    _gable(p, "mn_roof", hx, hy, hz + h, d, w, 1.1, along_y=False)
    _window(p, hx + 0.9, hy + d / 2 + 0.05, hz + 1.55)
    _window(p, hx - 0.9, hy + d / 2 + 0.05, hz + 1.55)
    _window(p, hx - w / 2 - 0.05, hy, hz + 1.55, face_x=True)
    p.add("box", "wood_dark", (hx + w / 2 + 0.04, hy - 0.5, hz + 1.0), (0.06, 0.9, 1.9))  # door on the tower side
    for k in range(4):  # steps up to it
        p.add("box", "wood_pale", (hx + w / 2 + 0.45 + k * 0.32, hy - 0.5, hz - 0.3 * (k + 1) + 0.15), (0.34, 0.9, 0.06))
    p.add("cyl", "iron", (hx + 1.0, hy - 0.9, hz + h + 1.2), (0.32, 0.32, 2.6), seg=8)  # chimney
    p.add("cyl", "iron", (hx + 1.0, hy - 0.9, hz + h + 2.5), (0.44, 0.44, 0.14), seg=8)
    for dy in (-0.25, 0.25):  # cables from the drum (house wall) to the top of the wheel
        beam(p, "iron", (hx + w / 2, hy + dy * 0.4, hz + 2.1), (-0.05, dy * 0.3, wc.z + R), 0.035)
    p.build()


# ------------------------------------------------------------------ shack, shelter
@asset(family="mine", budget=4500)
def mine_shack():
    """Board shack (5 x 3.4 m) on stone footings: door and two windows on the front, gable roof with the
    ridge along x, a stovepipe, a lantern by the door, an ore chute on the -x side."""
    rng = random.Random(1866)
    p = Part("mine_shack")
    w, d, h, z0 = 5.0, 3.4, 2.6, 0.3
    for sx in (-1, 0, 1):
        for sy in (-1, 1):
            p.add("box", "rock", (sx * (w / 2 - 0.2), sy * (d / 2 - 0.2), 0.15), (0.45, 0.45, 0.32))
    p.add("box", "wood_dark", (0, 0, z0 - 0.05), (w + 0.2, d + 0.2, 0.12))
    _board_box(p, rng, 0, 0, z0, w, d, h)
    _gable(p, "mn_roof", 0, 0, z0 + h, d, w, 1.05, along_y=False, over=0.4)
    p.add("box", "wood_dark", (0.6, d / 2 + 0.04, z0 + 1.0), (0.95, 0.06, 2.0))   # door
    p.add("box", "iron", (0.25, d / 2 + 0.09, z0 + 1.0), (0.06, 0.04, 0.06), bevel=-1)
    _window(p, -1.4, d / 2 + 0.05, z0 + 1.55)
    _window(p, 1.75, d / 2 + 0.05, z0 + 1.55, 0.55, 0.6)
    _window(p, w / 2 + 0.05, 0, z0 + 1.55, face_x=True)
    p.add("box", "wood_pale", (0.6, d / 2 + 0.35, 0.15), (1.3, 0.6, 0.1))          # step
    beam(p, "iron", (-0.2, d / 2 + 0.05, z0 + 2.2), (-0.2, d / 2 + 0.4, z0 + 2.2), 0.04)
    _lantern(p, -0.2, d / 2 + 0.4, z0 + 2.2)
    p.add("cyl", "iron", (1.6, -0.7, z0 + h + 1.2), (0.2, 0.2, 1.6), seg=6)
    # ore chute on the -x side
    beam(p, "wood_light", (-w / 2 - 0.2, 0.3, z0 + 2.0), (-w / 2 - 1.7, 0.3, 0.9), 0.7, 0.12)
    for s in (-1, 1):
        beam(p, "wood_dark", (-w / 2 - 0.2, 0.3 + s * 0.38, z0 + 2.15), (-w / 2 - 1.7, 0.3 + s * 0.38, 1.05), 0.06, 0.25)
    p.add("box", "wood_dark", (-w / 2 - 1.6, 0.3, 0.45), (0.12, 0.12, 0.9))
    p.build()


@asset(family="mine", budget=2500)
def mine_shelter():
    """Open sorting shelter (4.8 x 3.2 m): six posts, a shed roof falling to the front, a sorting table
    with ore and a sieve."""
    rng = random.Random(1867)
    p = Part("mine_shelter")
    w, d = 4.8, 3.2
    for sx in (-1, 0, 1):
        for sy in (-1, 1):
            hgt = 2.9 if sy < 0 else 2.4
            p.add("box", "wood", (sx * (w / 2 - 0.15), sy * (d / 2 - 0.15), hgt / 2), (0.2, 0.2, hgt))
        beam(p, "wood_dark", (sx * (w / 2 - 0.15), -d / 2 + 0.15, 2.3), (sx * (w / 2 - 0.15), -d / 2 + 0.9, 2.85), 0.1)
    for sy, hgt in ((-1, 2.9), (1, 2.4)):
        p.add("box", "wood_dark", (0, sy * (d / 2 - 0.15), hgt - 0.1), (w + 0.2, 0.2, 0.2))
    tilt = math.atan2(0.5, d)
    for k in range(9):
        x = -w / 2 - 0.3 + (w + 0.6) * (k + 0.5) / 9
        p.add("box", "mn_roof" if k % 3 else "mn_roof_d", (x, 0, 2.72), ((w + 0.6) / 9 - 0.02, d + 0.8, 0.07),
              rot=(-tilt, 0, 0), bevel=-1)
    # sorting table
    p.add("box", "wood_light", (0, -0.3, 0.9), (3.0, 1.0, 0.1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("box", "wood_dark", (sx * 1.35, -0.3 + sy * 0.4, 0.43), (0.1, 0.1, 0.86))
    for k in range(9):
        p.add("sphere", "gold" if k % 3 == 0 else "mn_ore", (rng.uniform(-1.2, 0.4), rng.uniform(-0.6, 0.0), 1.0),
              (rng.uniform(0.15, 0.3),) * 2 + (0.14,), sub=1)
    p.add("cyl", "wood_pale", (0.95, -0.3, 1.0), (0.6, 0.6, 0.1), seg=8)
    p.add("cyl", "iron", (0.95, -0.3, 1.04), (0.5, 0.5, 0.03), seg=8)
    p.build()


# ------------------------------------------------------------------ carts, rails, props
def _cart(name, load):
    """Ore cart for 0.6 m rails: tapered steel-banded wooden tub on four iron wheels; wheel bottoms at
    z 0.12 (the rail top), so it sits on mine_rail at y 0. load: None, 'gold' or 'coal'."""
    rng = random.Random(hash(name) & 0xffff)
    p = Part(name)
    zb = 0.12
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("cyl", "iron", (sx * 0.3, sy * 0.36, zb + 0.15), (0.3, 0.3, 0.07), rot=(0, math.pi / 2, 0), seg=8)
        p.add("box", "iron", (sx * 0.3, 0, zb + 0.15), (0.05, 0.85, 0.06), bevel=-1)
    p.add("box", "wood_dark", (0, 0, zb + 0.32), (0.7, 1.05, 0.12))
    z0, hh, k = zb + 0.35, 0.62, 0.25
    flare = lambda co: Vector((co.x * (1 + k * (co.z - z0) / hh), co.y * (1 + k * (co.z - z0) / hh), co.z))
    p.add("box", "wood", (0, 0, z0 + hh / 2), (0.84, 1.12, hh), deform=flare)
    for z in (z0 + 0.08, z0 + hh - 0.06):
        f = 1 + k * (z - z0) / hh
        p.add("box", "iron", (0, 0, z), (0.84 * f + 0.03, 1.12 * f + 0.03, 0.05), bevel=-1)
    f = 1 + k
    p.add("box", "mn_ore" if load is None else "wood_dark", (0, 0, z0 + hh + 0.005), (0.84 * f - 0.1, 1.12 * f - 0.1, 0.02), bevel=-1)
    for s in (-1, 1):  # couplers
        p.add("box", "iron", (0, s * 0.72, zb + 0.4), (0.1, 0.2, 0.06), bevel=-1)
    if load:
        m = "gold" if load == "gold" else "mn_ore"
        for k in range(14):
            x, y = rng.uniform(-0.4, 0.4), rng.uniform(-0.55, 0.55)
            hz = 0.22 * (1.0 - (abs(x) / 0.5 + abs(y) / 0.7) / 2)
            s = rng.uniform(0.2, 0.32)
            p.add("sphere", m if k % 4 else ("mn_ore" if load == "gold" else "rock"), (x, y, zb + 0.97 + hz),
                  (s, s * 1.1, s * 0.8), sub=1, rot=(0, 0, rng.uniform(0, 3)))
    p.build()


@asset(family="mine", budget=1500)
def mine_cart():
    _cart("mine_cart", None)


@asset(family="mine", budget=1900)
def mine_cart_gold():
    _cart("mine_cart_gold", "gold")


@asset(family="mine", budget=1900)
def mine_cart_coal():
    _cart("mine_cart_coal", "coal")


@asset(family="mine", budget=200)
def mine_rail():
    """1 m of 0.6 m gauge track along Y (Godot Z): two iron rails (top at 0.12 m) on two sleepers."""
    p = Part("mine_rail")
    for y in (-0.25, 0.25):
        p.add("box", "wood_dark", (0, y, 0.03), (1.0, 0.16, 0.06), bevel=-1)
    for x in (-0.3, 0.3):
        p.add("box", "iron", (x, 0, 0.09), (0.06, 1.02, 0.06), bevel=-1)
    p.build()


@asset(family="mine", budget=300)
def mine_lantern():
    """Hanging lantern; origin at the hook (top), hangs 0.6 m below it."""
    p = Part("mine_lantern")
    _lantern(p, 0, 0, 0)
    p.build()


@asset(family="mine", budget=600)
def mine_crate():
    p = Part("mine_crate")
    s = 0.7
    p.add("box", "wood_light", (0, 0, s / 2), (s, s, s))
    for r in (0.785, -0.785):
        p.add("box", "wood_dark", (0, 0, s / 2), (s * 1.25, s + 0.03, 0.07), rot=(0, r, 0), bevel=-1)
    for z in (0.04, s - 0.04):
        p.add("box", "wood_dark", (0, 0, z), (s + 0.03, s + 0.03, 0.07), bevel=-1)
    p.build()


@asset(family="mine", budget=900)
def mine_tnt():
    """Open dynamite crate: red sticks with fuses standing in a small crate."""
    p = Part("mine_tnt")
    p.add("box", "wood_light", (0, 0, 0.18), (0.6, 0.42, 0.36))
    p.add("box", "wood_dark", (0, 0.215, 0.18), (0.5, 0.03, 0.12), bevel=-1)
    for i in range(4):
        for j in range(2):
            x, y = -0.18 + i * 0.12, -0.07 + j * 0.14
            p.add("cyl", "mn_tnt", (x, y, 0.42), (0.09, 0.09, 0.34), seg=6)
            p.add("box", "charcoal", (x, y, 0.62), (0.015, 0.015, 0.08), rot=(0.3, 0, 0), bevel=-1)
    p.build()


@asset(family="mine", budget=600)
def mine_tools():
    """Pickaxe and shovel leaning against a wall (lean towards -Y, the wall side)."""
    p = Part("mine_tools")
    beam(p, "wood_pale", (-0.25, 0.25, 0.0), (-0.25, -0.05, 1.05), 0.045)
    p.add("box", "iron", (-0.25, -0.05, 1.05), (0.7, 0.06, 0.07), rot=(0, 0.25, 0), bevel=-1)
    beam(p, "wood_pale", (0.25, 0.28, 0.35), (0.25, -0.05, 1.2), 0.04)
    p.add("box", "iron", (0.25, 0.33, 0.18), (0.24, 0.03, 0.32), rot=(-0.28, 0, 0), bevel=-1)
    p.add("box", "wood_dark", (0.25, -0.07, 1.25), (0.16, 0.05, 0.05), bevel=-1)
    p.build()


@asset(family="mine", budget=900)
def mine_ore_vein():
    """Gold vein: a rock outcrop (1.6 x 1.0 x 1.3 m) shot with gold nuggets, against a wall (back = -Y)."""
    rng = random.Random(24)
    p = Part("mine_ore_vein")
    p.add("sphere", "rock_brick", (0, -0.1, 0.55), (1.6, 1.0, 1.3), sub=1)
    p.add("sphere", "rock_wine", (0.5, 0.05, 0.25), (0.8, 0.7, 0.6), sub=1, rot=(0, 0, 0.6))
    p.add("sphere", "rock_terracotta", (-0.55, 0.1, 0.2), (0.7, 0.6, 0.45), sub=1, rot=(0, 0, 1.1))
    for k in range(9):
        a = rng.uniform(-1.2, 1.2)
        z = rng.uniform(0.25, 1.05)
        p.add("sphere", "gold", (math.sin(a) * 0.7, 0.32 + math.cos(a) * 0.12, z), (rng.uniform(0.12, 0.22),) * 3, sub=1)
    p.build()


@asset(family="mine", budget=500)
def mine_fence():
    """Rail fence section, 3 m along x: two posts, two rails."""
    p = Part("mine_fence")
    for x in (-1.45, 1.45):
        p.add("box", "wood_dark", (x, 0, 0.55), (0.14, 0.14, 1.1))
    for z, t in ((0.45, 0.04), (0.88, -0.03)):
        p.add("box", "wood_light", (0, 0, z), (3.1, 0.08, 0.12), rot=(0, t, 0))
    p.build()


@asset(family="mine", budget=800)
def mine_signpost():
    """Signpost: a post with a board carrying crossed picks (text: Label3D in Godot), board front +Y."""
    p = Part("mine_signpost")
    p.add("box", "wood_dark", (0, 0, 1.1), (0.16, 0.16, 2.2))
    p.add("box", "mn_sign", (0, 0.1, 1.75), (1.3, 0.08, 0.7))
    p.add("box", "wood_dark", (0, 0.1, 1.75), (1.38, 0.06, 0.78), bevel=-1)
    _picks(p, 0, 0.16, 1.93, 0.22)
    p.build()


@asset(family="mine", budget=600)
def mine_rope():
    """Coil of rope lying on the ground."""
    p = Part("mine_rope")
    p.add("lathe", "hay", (0, 0, 0), (1, 1, 1), seg=10, profile=[(0.12, 0.0), (0.3, 0.0), (0.34, 0.06), (0.3, 0.12), (0.12, 0.12), (0.1, 0.06)], cap=False)
    p.build()
