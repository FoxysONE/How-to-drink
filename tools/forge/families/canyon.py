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
    "rock_terracotta": "C0623F", "rock_ochre": "C97A4C", "rock_brick": "A95035", "rock_wine": "954636",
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


# Rock order from the ground up (index into BANDS): mostly one red, thin ochre / wine seams. Equal, loud stripes
# read as painted cake (owner playtest 2026-12-16: "walls that spoil the landscape").
STRATA = [0, 0, 3, 0, 1, 0, 5, 0, 3, 0, 1, 0]
SEAM = 3.1  # metres per stratum: neighbours share the same levels, as if cut from one plateau


def _stratum(z, seam=SEAM):
    return STRATA[int(max(z, 0.0) / seam) % len(STRATA)]


def _buttressed(rng, n, rx, ry, rough):
    """Closed outline with buttresses: runs of 2-3 vertices step in and out, so flat shading cuts the cliff into
    vertical pillars and shadowed clefts."""
    pts, r, left = [], 1.0, 0
    for i in range(n):
        if left <= 0:
            r = 1.0 + rng.choice((-1.0, -0.35, 0.3, 0.8)) * rough
            left = rng.randint(1, 3)
        left -= 1
        a = 2 * math.pi * (i + rng.uniform(-0.2, 0.2)) / n
        k = r + rng.uniform(-0.02, 0.02)
        pts.append((math.cos(a) * rx * k, math.sin(a) * ry * k))
    return pts


def _butte(bm, rng, x, y, n, rx, ry, height, tiers, rough=0.12, talus=1.5, foot=0.24, seam=SEAM):
    """One eroded butte into `bm`: a scree slope, then `tiers` of [share of the height, step in], each a sheer
    buttressed cliff cut at the shared strata and a sloping ledge, and a broken caprock."""
    def at(pts):
        return [(x + px, y + py) for px, py in pts]
    base = _buttressed(rng, n, rx, ry, rough)
    z = height * foot
    skirt = [(px * k, py * k) for (px, py), k in zip(base, [talus * rng.uniform(0.88, 1.12) for _ in base])]
    mid = [((ax + bx) * 0.48, (ay + by) * 0.48) for (ax, ay), (bx, by) in zip(skirt, base)]  # concave scree
    _band(bm, at(skirt), -1.0, at(mid), z * 0.42, len(BANDS) + 1)
    _band(bm, at(mid), z * 0.42, at(base), z, len(BANDS) + 1)
    cur = base
    total = sum(t[0] for t in tiers)
    rest = height - z
    for share, step in tiers:
        top = z + rest * share / total
        wall = top - rest * share / total * (0.14 if step < 0.99 else 0.0)
        while z < wall - 0.05:
            z1 = min((int(z / seam + 1e-6) + 1) * seam, wall)
            if wall - z1 < seam * 0.35:
                z1 = wall
            k = 1.0 - 0.012 * (z1 - z) / seam + rng.uniform(-0.006, 0.006)
            nxt = [(px * k, py * k) for px, py in cur]
            _band(bm, at(cur), z, at(nxt), z1, _stratum((z + z1) / 2, seam))
            cur, z = nxt, z1
        if step < 0.99:  # the ledge slopes back to the next tier
            nxt = [(px * step * q, py * step * q) for (px, py), q in zip(cur, [rng.uniform(0.95, 1.04) for _ in cur])]
            _band(bm, at(cur), z, at(nxt), top, len(BANDS) + 1)
            cur, z = nxt, top
    lip = _scaled(cur, 1.03)
    _band(bm, at(cur), z, at(lip), z + height * 0.012, len(BANDS))
    h1 = z + height * 0.045
    brk = [(px * 0.97, py * 0.97) for px, py in lip]
    _band(bm, at(lip), z + height * 0.012, at(brk), h1, len(BANDS))
    centre = bm.verts.new((x, y, h1 + height * 0.02))  # a faceted, slightly domed top instead of a table
    ring = [bm.verts.new((px, py, h1)) for px, py in at(brk)]
    for i in range(len(ring)):
        f = bm.faces.new((ring[i], ring[(i + 1) % len(ring)], centre))
        f.material_index = len(BANDS)


def _formation(name, seed, n, rx, ry, height, strata, rough=0.18, talus=1.35, taper=0.08, cap_over=1.04):
    """A small banded block (the arch's fallen boulders)."""
    rng = random.Random(seed)
    bm = bmesh.new()
    base = _outline(rng, n, rx, ry, rough)
    prev, z = _scaled(base, talus, rng, 0.06), -0.5
    for i in range(strata):
        nxt = _scaled(base, 1.0 - taper * (i + 1) / strata, rng, 0.035)
        z1 = height * (i + 1) / strata
        lo, hi = _band(bm, prev, z, nxt, z1, i % len(BANDS))
        prev, z = nxt, z1
    _cap(bm, [bm.verts.new((x, y, z)) for x, y in prev], len(BANDS))
    return _object(name, bm, BANDS + ["rock_cap", "rock_talus"])


def _group(name, seed, buttes, seam=SEAM):
    """Several buttes [x, y, n, rx, ry, height, tiers, talus] as one mesh."""
    rng = random.Random(seed)
    bm = bmesh.new()
    for x, y, n, rx, ry, h, tiers, talus in buttes:
        _butte(bm, rng, x, y, n, rx, ry, h, tiers, talus=talus, seam=seam)
    return _object(name, bm, BANDS + ["rock_cap", "rock_talus"])


ONE = [(1.0, 1.0)]                    # a single sheer cliff
TWO = [(0.55, 0.78), (0.45, 1.0)]     # a wide lower bench, a smaller block on it
THREE = [(0.4, 0.8), (0.35, 0.72), (0.25, 1.0)]


@asset(family="scenery", budget=2200)
def canyon_mesa():
    """Big two-step mesa, about 70 x 42 m and 26 m high (also the cliff the mine is dug in)."""
    _group("canyon_mesa", 11, [(0, 0, 34, 33, 20, 26, TWO, 1.3)])


@asset(family="scenery", budget=3600)
def canyon_mesa_long():
    """An eroded rim broken into four blocks of different heights with saddles between, about 100 m wide."""
    _group("canyon_mesa_long", 23, [(-36, 2, 20, 13, 10, 17, ONE, 1.5), (-9, -1, 26, 15, 12, 27, TWO, 1.4),
        (17, 3, 14, 6.5, 6, 21, ONE, 1.7), (38, -1, 22, 14, 10, 13, TWO, 1.5)])


@asset(family="scenery", budget=1800)
def canyon_butte():
    """Monument butte: a wide cone of scree and a sheer buttressed tower, 34 m high, with a thin thumb beside it."""
    _group("canyon_butte", 37, [(0, 0, 22, 9.5, 7.5, 34, [(0.8, 0.82), (0.2, 1.0)], 2.2), (13.5, 1.5, 9, 2.3, 2.0, 24, ONE, 2.6)])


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
        _band(bm, prev, z, nxt, z + 2.4, STRATA[i + 2])
        prev, z = nxt, z + 2.4
    cap = _scaled(base, 0.95)
    _band(bm, prev, z, cap, z + 0.9, len(BANDS))
    lo, top = _band(bm, cap, z + 0.9, _scaled(cap, 0.8), z + 1.6, len(BANDS))
    _cap(bm, top, len(BANDS))
    _object("canyon_spire", bm, mats)


@asset(family="scenery", budget=2600)
def canyon_arch():
    """Natural sandstone arch (owner playtest 1, C2: "redo the arch behind the church"), about 40 m wide,
    27 m high, a fin 7-10 m thick with an opening about 17 x 15 m.

    Built like the mesas: horizontal strata. Each level is one irregular ring per leg below the crown of
    the opening and a single ring through the span above it, so the red / ochre / wine bands run level
    across both legs and the bridge, as in real slickrock arches. Harder bands stand proud as ledges,
    the opening is a pointed-round eroded window, the left leg is the heavier one, the span thins and
    rounds over the top, and both feet sit on talus skirts with a few fallen blocks."""
    rng = random.Random(71)
    mats = BANDS + ["rock_cap", "rock_talus"]
    bm = bmesh.new()
    n = 12
    H, CROWN = 27.0, 15.5         # top of the span, top of the opening
    OPEN = 8.6                    # half width of the opening at the ground
    levels = [0.0, 1.8, 3.6, 5.2, 6.9, 8.4, 9.9, 11.3, 12.6, 13.8, CROWN]
    span_levels = [13.8, CROWN, 17.6, 19.6, 21.6, 23.4, 25.2, H]
    jit = [rng.uniform(-0.12, 0.12) for _ in range(n)]  # per-vertex erosion, the same up the column (no twist)

    def ledge(z):  # harder strata stand out a little (every third band), the softer ones are undercut
        k = int(z / 1.75)
        return 1.07 if k % 3 == 0 else 0.97

    def opening(z):  # half width of the window at height z: steep sides, round pointed head
        if z >= CROWN:
            return 0.0
        q = z / CROWN
        return OPEN * (1.0 - q ** 2.6) ** 0.55

    def leg_ring(sg, z):
        o = opening(z)
        outer = (OPEN + (11.5 if sg < 0 else 9.0)) * (1.0 - 0.18 * z / CROWN)  # the left leg is the heavier one
        if z > CROWN - 4.5:  # the legs swell into the span
            outer += (z - (CROWN - 4.5)) * 0.7
        cx, rx = sg * (o + outer) / 2, (outer - o) / 2
        ry = (4.6 if sg < 0 else 4.0) * (1.0 - 0.25 * z / CROWN) * ledge(z)
        cy = 0.6 * math.sin(z * 0.35 + sg)
        pts = []
        for i in range(n):
            a = 2 * math.pi * i / n
            r = 1.0 + jit[i] + rng.uniform(-0.03, 0.03)
            pts.append((cx + math.cos(a) * rx * r * ledge(z), cy + math.sin(a) * ry * r))
        return pts

    def span_ring(z):
        q = (z - 13.8) / (H - 13.8)
        rx = (OPEN + 10.0) * (1.0 - 0.62 * q ** 1.3)
        ry = 4.4 * (1.0 - 0.45 * q ** 2) * ledge(z)
        pts = []
        for i in range(n + 4):
            a = 2 * math.pi * i / (n + 4)
            r = 1.0 + 0.6 * jit[i % n] + rng.uniform(-0.03, 0.03)
            pts.append((math.cos(a) * rx * r * ledge(z) - 0.8, 0.3 + math.sin(a) * ry * r))
        return pts

    def band_of(z):
        return _stratum(z, 2.2)

    for sg in (-1, 1):
        prev = leg_ring(sg, 2.2)
        cxf = sum(x for x, _ in prev) / n
        talus = [(cxf + (x - cxf) * 1.45, y * 1.7) for x, y in prev]  # sloping scree skirt grounds the foot
        _band(bm, talus, -0.6, prev, 2.2, len(BANDS) + 1)
        for z0, z1 in zip([2.2] + levels[2:-1], levels[2:]):
            nxt = leg_ring(sg, z1)
            _band(bm, prev, z0, nxt, z1, band_of(z1))
            prev = nxt
    prev = span_ring(span_levels[0])
    for z0, z1 in zip(span_levels, span_levels[1:]):
        nxt = span_ring(z1)
        _band(bm, prev, z0, nxt, z1, len(BANDS) if z1 >= H - 0.1 else band_of(z1))
        prev = nxt
    top = [(x * 0.9 - 0.08, y * 0.85) for x, y in prev]
    lo, hi = _band(bm, prev, H, top, H + 0.6, len(BANDS))
    _cap(bm, hi, len(BANDS))
    lo = [bm.verts.new((x, y, span_levels[0])) for x, y in span_ring(span_levels[0])]
    _cap(bm, lo, len(BANDS) + 1, up=False)  # the ceiling of the window
    _object("canyon_arch", bm, mats)
    # fallen blocks around the feet
    for k, (x, y, s) in enumerate([(-21.5, 5.5, 2.2), (-17.0, -6.5, 1.6), (18.5, 5.8, 1.8), (14.0, 7.5, 1.1), (-3.0, 4.0, 1.3)]):
        _formation("canyon_arch_block_%d" % k, 90 + k, 7, s, s * 0.8, s * 1.1, 1, rough=0.3, talus=1.15, taper=0.5, cap_over=0.85)
        b = bpy.data.objects["canyon_arch_block_%d" % k]
        b.location = (x, y, -0.2)
        b.rotation_euler.z = rng.uniform(0, math.pi)


def _range(name, seed, spans):
    """A far skyline about 190 m wide: separate buttes, mesas and thumbs of very different heights on a low,
    broken plateau, with sky showing between them."""
    rng = random.Random(seed)
    bm = bmesh.new()
    for x, w, h, tiers in spans:
        n = 18 if w > 12 else 11
        _butte(bm, rng, x, rng.uniform(-8, 8), n, w, w * rng.uniform(0.55, 0.8), h, tiers, rough=0.16,
               talus=1.55 if w > 12 else 2.4, foot=0.3, seam=6.0)
    for i in range(5):  # low benches tie the feet together
        x = -80 + 40 * i + rng.uniform(-9, 9)
        _butte(bm, rng, x, 10 + rng.uniform(-4, 6), 12, rng.uniform(20, 30), 13, rng.uniform(6, 11), ONE, rough=0.2, talus=1.5, foot=0.45, seam=6.0)
    _object(name, bm, BANDS + ["rock_cap", "rock_talus"])


@asset(family="scenery", budget=5200)
def canyon_range_a():
    """Far skyline A: a great stepped mesa, two mittens and a thumb."""
    _range("canyon_range_a", 97, [(-72, 17, 34, TWO), (-42, 9, 42, TWO), (-27, 4.5, 33, ONE), (8, 30, 50, THREE), (54, 12, 36, TWO), (78, 15, 25, ONE)])


@asset(family="scenery", budget=5200)
def canyon_range_b():
    """Far skyline B: lower and more broken, one lone tower."""
    _range("canyon_range_b", 131, [(-80, 10, 30, ONE), (-52, 20, 40, TWO), (-10, 10, 52, [(0.7, 0.72), (0.3, 1.0)]), (38, 22, 30, TWO), (76, 13, 40, TWO)])
