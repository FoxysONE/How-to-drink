"""Canyon country around Dusty Spur: stratified red rock formations, built from raw bmesh rings.

Every formation is a stack of strata: an irregular closed outline (seeded jitter) extruded from
one height to the next, each band with its own palette key so the cliffs read as layered
terracotta / ochre / brick / wine rock with flat-shaded facets. A wide sloping talus ring grounds
the bigger pieces. Godot keeps the exported colours (Visuals.tint can haze the far ring).

Scenery only: no collision in game, origin at the footprint centre on the ground, front = +Y.
Regenerate: blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models canyon
"""
import bmesh, bpy, math, random
from core import PALETTE, asset, mat

PALETTE.update({
    "rock_terracotta": "C0623F", "rock_ochre": "D08A4E", "rock_brick": "A0472F", "rock_wine": "7E3A33",
    "rock_cap": "D9A273", "rock_talus": "B97650",
})
BANDS = ["rock_terracotta", "rock_ochre", "rock_terracotta", "rock_brick", "rock_ochre", "rock_wine"]


def _outline(rng, n, rx, ry, rough):
    """Closed irregular outline: n angles with jittered radius, a few bites for gullies."""
    pts = []
    for i in range(n):
        a = 2 * math.pi * (i + rng.uniform(-0.25, 0.25)) / n
        r = 1.0 + rng.uniform(-rough, rough)
        if rng.random() < 0.18:
            r -= rough * 1.4  # a gully
        pts.append((math.cos(a) * rx * r, math.sin(a) * ry * r))
    return pts


def _band(bm, pts_lo, z0, pts_hi, z1, material_index):
    lo = [bm.verts.new((x, y, z0)) for x, y in pts_lo]
    hi = [bm.verts.new((x, y, z1)) for x, y in pts_hi]
    n = len(lo)
    for i in range(n):
        j = (i + 1) % n
        f = bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
        f.material_index = material_index
    return lo, hi


def _cap(bm, ring, material_index, up=True):
    f = bm.faces.new(ring if up else list(reversed(ring)))
    f.material_index = material_index


def _scaled(pts, s, rng=None, wobble=0.0):
    out = []
    for x, y in pts:
        k = s * (1.0 + (rng.uniform(-wobble, wobble) if rng else 0.0))
        out.append((x * k, y * k))
    return out


def _object(name, bm, materials):
    me = bpy.data.meshes.new(name)
    bm.normal_update()
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    for m in materials:
        me.materials.append(mat(m))
    for p in me.polygons:
        p.use_smooth = False
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def _formation(name, seed, n, rx, ry, height, strata, rough=0.18, talus=1.35, taper=0.08, cap_over=1.04):
    """Stratified mesa/butte: talus skirt, vertical banded cliff (slight taper), overhanging caprock."""
    rng = random.Random(seed)
    mats = BANDS + ["rock_cap", "rock_talus"]
    bm = bmesh.new()
    base = _outline(rng, n, rx, ry, rough)
    foot = _scaled(base, talus, rng, 0.06)
    z_talus = height * 0.16
    _band(bm, foot, -0.5, base, z_talus, len(BANDS) + 1)
    prev, z = base, z_talus
    cliff = height * 0.9 - z_talus
    for i in range(strata):
        z1 = z_talus + cliff * (i + 1) / strata + rng.uniform(-0.3, 0.3) * cliff / strata * (i < strata - 1)
        nxt = _scaled(base, 1.0 - taper * (i + 1) / strata, rng, 0.035)
        lo, hi = _band(bm, prev, z, nxt, z1, i % len(BANDS))
        prev, z = nxt, z1
    lip = _scaled(prev, cap_over)
    _band(bm, prev, z, lip, z + 0.25, len(BANDS))  # caprock lip, overhanging
    lo, top = _band(bm, lip, z + 0.25, _scaled(lip, 0.985), height, len(BANDS))
    _cap(bm, top, len(BANDS))
    return _object(name, bm, mats)


@asset(family="scenery", budget=1400)
def canyon_mesa():
    """Big flat-topped mesa, about 70 x 42 m and 26 m high, six strata."""
    _formation("canyon_mesa", 11, 22, 35, 21, 26, 6)


@asset(family="scenery", budget=1400)
def canyon_mesa_long():
    """Long eroded mesa, about 96 x 30 m, 20 m high: reads as a canyon rim from the town."""
    _formation("canyon_mesa_long", 23, 26, 48, 15, 20, 5, rough=0.22)


@asset(family="scenery", budget=900)
def canyon_butte():
    """Butte: narrow, tall, 22 x 18 m, 34 m high, seven strata."""
    _formation("canyon_butte", 37, 14, 11, 9, 34, 7, rough=0.14, talus=1.6, taper=0.14)


@asset(family="scenery", budget=600)
def canyon_spire():
    """Hoodoo spire 18 m: tapering banded column with a wider caprock."""
    rng = random.Random(53)
    mats = BANDS + ["rock_cap", "rock_talus"]
    bm = bmesh.new()
    base = _outline(rng, 9, 3.2, 2.8, 0.15)
    _band(bm, _scaled(base, 1.9), -0.3, base, 2.0, len(BANDS) + 1)
    prev, z = base, 2.0
    for i in range(6):
        s = 1.0 - 0.55 * (i + 1) / 6 + 0.12 * math.sin(i * 1.7)  # pinched like a hoodoo
        nxt = _scaled(base, s, rng, 0.05)
        _band(bm, prev, z, nxt, z + 2.4, i % len(BANDS))
        prev, z = nxt, z + 2.4
    cap = _scaled(base, 0.95)
    _band(bm, prev, z, cap, z + 0.9, len(BANDS))
    lo, top = _band(bm, cap, z + 0.9, _scaled(cap, 0.8), z + 1.6, len(BANDS))
    _cap(bm, top, len(BANDS))
    _object("canyon_spire", bm, mats)


@asset(family="scenery", budget=1200)
def canyon_arch():
    """Natural arch: two banded legs joined by a thick span, 34 m wide, 22 m high (opening 20 x 13 m)."""
    rng = random.Random(71)
    mats = BANDS + ["rock_cap", "rock_talus"]
    bm = bmesh.new()
    span, rise, thick, depth = 13.5, 14.0, 5.5, 6.0
    steps = 14
    rings = []
    for k in range(steps + 1):
        t = math.pi * k / steps
        cx, cz = -math.cos(t) * span, math.sin(t) * rise  # centreline: half ellipse
        nx, nz = -math.cos(t) * thick / 2, math.sin(t) * thick / 2  # outward normal, approx
        w = depth / 2 * (1.0 + 0.4 * abs(math.cos(t))) * rng.uniform(0.92, 1.08)
        inner = (cx - nx * 0.9, cz - nz * 0.9)
        outer = (cx + nx * 1.1, cz + nz * 1.1)
        rings.append([bm.verts.new((inner[0], -w, inner[1])), bm.verts.new((outer[0], -w, outer[1])),
                      bm.verts.new((outer[0], w, outer[1])), bm.verts.new((inner[0], w, inner[1]))])
    for k in range(steps):
        a, b = rings[k], rings[k + 1]
        band = int(abs(math.sin(math.pi * (k + 0.5) / steps)) * 5)
        for i in range(4):
            j = (i + 1) % 4
            f = bm.faces.new((a[i], a[j], b[j], b[i]))
            f.material_index = len(BANDS) if i == 1 and 4 <= k < steps - 4 else band % len(BANDS)
    for r in (rings[0], rings[-1]):
        f = bm.faces.new(r)
        f.material_index = len(BANDS) + 1
    o = _object("canyon_arch", bm, mats)
    for v in o.data.vertices:  # sink the feet below the ground line
        if v.co.z < 0.5:
            v.co.z -= 0.6
    o.location.z = 0.0
    # rubble buttresses at both feet
    for s in (-1, 1):
        _formation("canyon_arch_foot_%s" % ("l" if s < 0 else "r"), 80 + s, 9, 6.5, 5.5, 7.5, 2, rough=0.2, talus=1.5)
        foot = bpy.data.objects["canyon_arch_foot_%s" % ("l" if s < 0 else "r")]
        foot.location.x = s * span


@asset(family="scenery", budget=800)
def canyon_cliff_far():
    """Far canyon wall, 160 m long, 40 m high, concave towards -Y (the town): the horizon silhouette."""
    rng = random.Random(97)
    mats = BANDS + ["rock_cap", "rock_talus"]
    bm = bmesh.new()
    n = 22
    front = [(-80 + 160 * i / (n - 1), -10 * (1 - math.sin(math.pi * i / (n - 1))) + rng.uniform(-2.5, 2.5)) for i in range(n)]
    back = [(x, y + 14 + rng.uniform(-3, 3)) for x, y in reversed(front)]
    base = front + back
    height = 40
    z = -0.5
    prev = base
    for i in range(4):
        z1 = height * (i + 1) / 4 * rng.uniform(0.96, 1.0) if i < 3 else height
        nxt = [(x, y + 0.8) for x, y in prev]
        _band(bm, prev, z, nxt, z1, (i * 2) % len(BANDS))
        prev, z = nxt, z1
    _cap(bm, [bm.verts.new((x, y, height)) for x, y in prev], len(BANDS))
    _object("canyon_cliff_far", bm, mats)
