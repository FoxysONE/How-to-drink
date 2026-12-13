"""Bank (owner's concept sheet "DUSTY SPUR - BANQUE", 2026-12-13), on the north-row bank lot.

Sandstone block hall on a darker stone plinth, quoined corner piers with finials, a low hip roof
behind a cornice, a stone chimney at the back. The entrance is a small classical portico: two
columns on a raised landing carry a frieze with the sign board (Label3D key SIGN_BANK) and a
pediment crowned with stacks of gold coins; wide stone steps between stepped cheek walls lead up to
the double doors (the SwingDoor is added by Godot). Arched barred windows on the front and the
sides, small square barred ones at the back, lanterns on the columns and on the -x wall, crates, a
money sack and barrels as dressing. Finished with the town style pass.
Writes assets/models/town_bank2.json. Also builds the hall props (bank_*), see the bottom half.
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre
(the lot's anchor), like town_sheriff2. Footprint: x +-3.62, y -3.87 .. 3.95 (front step).
"""
import json, math, os, random, sys
from mathutils import Vector
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "bk_sand": "C99A64", "bk_sand_l": "D6A874", "bk_sand_d": "B8895A", "bk_mortar": "8E6A48",
    "bk_trim": "DDB884", "bk_trim_d": "B08050",
    "bk_stone": "8C8276", "bk_stone_l": "9A8F82", "bk_stone_d": "756B60",
    "bk_roof": "7A4C36", "bk_roof_l": "8A5A42", "bk_sign": "E4C894", "bk_door": "5E3320",
    "bk_sack": "D9C39A", "bk_pot": "A65A36", "bk_velvet": "9E2F25", "bk_green": "5A7A44",
})
SANDS = ["bk_sand", "bk_sand", "bk_sand_l", "bk_sand_d"]
STONES = ["bk_stone", "bk_stone", "bk_stone_l", "bk_stone_d"]

HW, T = 3.45, 0.25             # half width at the wall faces, wall thickness
YF, YB = 1.9, -3.75            # front / back wall outer faces
FL = 0.6                       # hall floor (top of the plinth landing)
PL = 0.78                      # plinth top on the walls
WT = 3.95                      # top of the block walls
CORNICE = 4.22                 # cornice top, roof eaves
RIDGE = 5.0
PIER = 0.42                    # corner pier width (flush inside, proud outside)
DOOR = (-0.7, 0.7, 2.85)       # x0, x1, top (absolute)
COLS = 1.25                    # column centres at x = +-COLS
YC = YF + 0.62                 # column centre line
YL = YF + 1.05                 # landing front edge (top step nosing)
STEP_D, STEP_H, STEPS = 0.3, 0.15, 3
ENT = (3.35, WT)               # frieze bottom / top
SIGN = (0.0, 3.65, 3.0, 0.6)   # x, z centre, width, height (on the frieze)
# (side, along, z centre, width, height, arched); along = x on front/back, y on the sides
WINDOWS = [("front", 2.35, 2.25, 0.9, 1.6, True), ("front", -2.35, 2.25, 0.9, 1.6, True),
           ("left", 0.6, 2.25, 0.9, 1.6, True), ("left", -0.9, 2.25, 0.9, 1.6, True),
           ("right", 0.6, 2.25, 0.9, 1.6, True), ("right", -0.9, 2.25, 0.9, 1.6, True),
           ("back", -2.0, 2.35, 0.6, 0.6, False), ("back", 0.0, 2.35, 0.6, 0.6, False),
           ("back", 2.0, 2.35, 0.6, 0.6, False)]
CHIMNEY = (2.1, -2.7)


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _poly(p, m, verts, faces, inside):
    """Raw faces into the Part (hip roof): each face is turned to look away from `inside`."""
    if m not in p.mats:
        p.mats.append(m)
    vs = [p.bm.verts.new(v) for v in verts]
    c = Vector(inside)
    for f in faces:
        pts = [Vector(verts[i]) for i in f]
        n = (pts[1] - pts[0]).cross(pts[2] - pts[0])
        ctr = sum(pts, Vector()) / len(pts)
        if n.dot(ctr - c) < 0:
            f = list(reversed(f))
        face = p.bm.faces.new([vs[i] for i in f])
        face.material_index = p.mats.index(m)


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h, _ in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.2, DOOR[2]))
    return hs


def _wall(p, rnd, along_x, fixed, out, s0, s1, z0, z1, holes, mats, rows=(0.4, 0.46), lens=(0.95, 1.55),
          depth=0.17, proud=0.0, mortar="bk_mortar"):
    """Block wall on the outer face `fixed` (out = +1/-1 is the outward direction): rows of blocks
    with 3.5 cm joints over a mortar core, openings (s0, s1, z0, z1) left out."""
    def box(a, b, za, zb, d, off, m):
        c = fixed + out * (proud - off - d / 2)
        if along_x:
            p.add("box", m, ((a + b) / 2, c, (za + zb) / 2), (b - a, d, zb - za), bevel=-1)
        else:
            p.add("box", m, (c, (a + b) / 2, (za + zb) / 2), (d, b - a, zb - za), bevel=-1)
    # mortar core, cut around the openings
    s = s0
    for h0, h1, hz0, hz1 in sorted(holes):
        if h0 > s:
            box(s, h0, z0, z1, T - 0.1 + proud, 0.12, mortar)
        box(max(h0, s), h1, z0, max(z0, hz0), T - 0.1 + proud, 0.12, mortar)
        box(max(h0, s), h1, min(z1, hz1), z1, T - 0.1 + proud, 0.12, mortar)
        s = h1
    if s < s1:
        box(s, s1, z0, z1, T - 0.1 + proud, 0.12, mortar)
    z, row = z0, 0
    while z < z1 - 0.05:
        h = min(rnd.uniform(*rows), z1 - z)
        if z1 - (z + h) < 0.15:
            h = z1 - z
        segs, a = [], s0
        for h0, h1, hz0, hz1 in sorted(holes):
            if hz0 < z + h - 0.01 and z + 0.01 < hz1:
                if h0 > a:
                    segs.append((a, h0))
                a = max(a, h1)
        segs.append((a, s1))
        for a, b in segs:
            x = a
            first = True
            while x < b - 0.02:
                ln = rnd.uniform(*lens) * (0.55 if first and row % 2 else 1.0)
                first = False
                if b - (x + ln) < 0.3:
                    ln = b - x
                j = 0.0175
                box(x + (j if x > a + 0.01 else 0), x + ln - (j if x + ln < b - 0.01 else 0), z + j, z + h - j,
                    depth + rnd.uniform(-0.01, 0.015), rnd.uniform(-0.012, 0.0), rnd.choice(mats))
                x += ln
        z += h
        row += 1


def _arch_profile(r, zs, a0=0.0, a1=math.pi, n=6):
    return [(r * math.cos(a0 + (a1 - a0) * i / n), zs + r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]


def _window(p, side, a, zc, w, h, arched):
    """Trim, sill and bars of one opening; arched ones get a voussoir ring and filled spandrels."""
    if side in ("front", "back"):
        o = 1 if side == "front" else -1
        y = YF if side == "front" else YB
        put = lambda u, z, sx, sz, d, m, off=0.0: p.add("box", m, (a + u, y + o * (off - d / 2 + 0.04), z), (sx, d, sz), bevel=-1)
        rot, loc = (0, 0, 0), lambda u, off: (a + u, y + o * off, 0)
    else:
        o = 1 if side == "left" else -1
        x = HW * o
        put = lambda u, z, sx, sz, d, m, off=0.0: p.add("box", m, (x + o * (off - d / 2 + 0.04), a + u, z), (d, sx, sz), bevel=-1)
        rot, loc = (0, 0, math.pi / 2), lambda u, off: (x + o * off, a + u, 0)
    z0, z1 = zc - h / 2, zc + h / 2
    r = w / 2
    zs = z1 - r if arched else z1
    # sill and jambs
    put(0, z0 - 0.06, w + 0.36, 0.12, 0.2, "bk_trim_d", 0.08)
    put(0, z0 - 0.16, w + 0.16, 0.1, 0.12, "bk_trim", 0.02)
    for u in (-r - 0.07, r + 0.07):
        put(u, (z0 + zs) / 2, 0.14, zs - z0, 0.12, "bk_trim", 0.02)
    if arched:
        # spandrel filler (wall colour) behind the ring, then the ring and its keystone
        prof = [(r + 0.02, z1 + 0.08), (-r - 0.02, z1 + 0.08)] + _arch_profile(r, zs, math.pi, 0.0)
        prof[2] = (-r - 0.02, zs)
        prof[-1] = (r + 0.02, zs)
        c = loc(0, -0.04)
        p.add("prism", "bk_sand_d", (c[0], c[1], 0), (1, 0.12, 1), rot=rot, profile=prof)
        ring = _arch_profile(r + 0.15, zs, 0.0, math.pi) + _arch_profile(r, zs, math.pi, 0.0)
        c = loc(0, 0.03)
        p.add("prism", "bk_trim", (c[0], c[1], 0), (1, 0.12, 1), rot=rot, profile=ring)
        put(0, z1 + 0.06, 0.18, 0.26, 0.16, "bk_trim_d", 0.07)
    else:
        put(0, z1 + 0.07, w + 0.3, 0.14, 0.12, "bk_trim", 0.02)
    # bars (following the arch), one cross bar
    n = 4 if arched else 3
    for i in range(n):
        u = -r + w * (i + 0.5) / n
        top = zs + math.sqrt(max(0.0, r * r - u * u)) if arched else z1
        c = loc(u, -0.02)
        p.add("cyl", "iron", (c[0], c[1], (z0 + top) / 2), (0.035, 0.035, top - z0), seg=4)
    put(0, z0 + (zs - z0) * 0.55, w, 0.035, 0.035, "iron", -0.05)


def _lantern(p, x, y, z, dx=0.0, dy=0.0):
    """Wall lantern; the bracket runs (dx, dy) back to the wall or column it hangs from."""
    if dx or dy:
        p.add("box", "iron", (x + dx / 2, y + dy / 2, z + 0.42), (abs(dx) + 0.04, abs(dy) + 0.04, 0.04), bevel=-1)
        p.add("box", "iron", (x + dx, y + dy, z + 0.34), (0.05 if dx else 0.14, 0.14 if dx else 0.05, 0.24), bevel=-1)
        p.add("box", "iron", (x + dx * 0.6, y + dy * 0.6, z + 0.3), (abs(dx) * 0.6 + 0.03, abs(dy) * 0.6 + 0.03, 0.03),
              rot=(0, -0.6 * (1 if dx > 0 else -1) if dx else 0, 0), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.36), (0.02, 0.02, 0.1), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.24, 0.24, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.17, 0.17, 0.3), bevel=-1)
    for sx in (-1, 1):
        p.add("box", "iron", (x + sx * 0.09, y + sx * 0.09, z), (0.025, 0.025, 0.32), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.28, 0.28, 0.18), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, y, z - 0.18), (0.13, 0.13, 0.06), bevel=-1)


def _barrel(p, x, y, z=0.0):
    p.add("cyl", "wood_light", (x, y, z + 0.45), (0.58, 0.58, 0.9), seg=8, taper=0.92)
    for dz in (0.14, 0.76):
        p.add("cyl", "iron", (x, y, z + dz), (0.6, 0.6, 0.05), seg=8)


def _crate(p, x, y, z, s, rot=0.0):
    p.add("box", "wood_light", (x, y, z + s / 2), (s, s, s), rot=(0, 0, rot))
    for k in (-1, 1):  # diagonal brace and edge slats, as on the sheet
        p.add("box", "wood_dark", (x, y, z + s / 2), (s + 0.02, s * 0.14, s + 0.02), rot=(0, 0, rot), bevel=-1)
    p.add("box", "wood_dark", (x, y, z + s / 2), (s * 1.25, s + 0.025, 0.07), rot=(0, 0.785, rot), bevel=-1)


def _sack(p, x, y, z=0.0, s=1.0, rot=0.0, dollar=True):
    """Money sack tied at the neck, a dark $ on its front (+Y turned by rot)."""
    prof = [(0, 0), (0.22, 0.01), (0.29, 0.12), (0.3, 0.26), (0.24, 0.42), (0.1, 0.52), (0.07, 0.56),
            (0.13, 0.63), (0.1, 0.68), (0, 0.69)]
    prof = [(a * s, b * s) for a, b in prof]
    p.add("lathe", "bk_sack", (x, y, z), (1, 1, 1), seg=8, profile=prof)
    p.add("cyl", "leather", (x, y, z + 0.555 * s), (0.17 * s, 0.17 * s, 0.04 * s), seg=8)
    if not dollar:
        return
    ca, sa = math.cos(rot), math.sin(rot)
    def put(u, zz, w, hgt, ang=0.0):
        d = 0.285 * s
        px, py = x + u * s * ca - d * sa, y + u * s * sa + d * ca
        p.add("box", "wood_dark", (px, py, z + zz * s), (w * s, 0.03 * s, hgt * s), rot=(0, ang, rot), bevel=-1)
    put(0.0, 0.3, 0.12, 0.03)      # S: three bars and two sides
    put(0.0, 0.2, 0.12, 0.03)
    put(0.0, 0.1, 0.12, 0.03)
    put(-0.05, 0.25, 0.03, 0.1)
    put(0.05, 0.15, 0.03, 0.1)
    put(0.0, 0.2, 0.025, 0.3)      # stroke


def _finial(p, x, y, z, rnd):
    t = rnd.uniform(-0.05, 0.05)
    p.add("box", "bk_trim", (x, y, z + 0.08), (0.34, 0.34, 0.16), rot=(0, 0, t))
    p.add("lathe", "bk_trim", (x, y, z + 0.16), (1, 1, 1), seg=6, rot=(t, -t, 0),
          profile=[(0.0, 0.0), (0.13, 0.0), (0.17, 0.1), (0.16, 0.22), (0.09, 0.36), (0.04, 0.46), (0.0, 0.52)])


@asset(family="town", budget=9000)
def town_bank2():
    rnd = random.Random(1879)
    p = Part("town_bank2")
    # floor slab, plinth with the walls on it
    p.add("box", "wood_dark", (0, (YF + YB + 0.05) / 2, FL / 2), (2 * HW - 0.1, YF - YB - 0.05, FL), bevel=-1)
    holes = {s: _holes(s) for s in ("front", "back", "left", "right")}
    for along_x, fixed, out, s0, s1, side in ((True, YF, 1, -HW + PIER - 0.1, HW - PIER + 0.1, "front"),
                                               (True, YB, -1, -HW + PIER - 0.1, HW - PIER + 0.1, "back"),
                                               (False, HW, 1, YB + PIER - 0.1, YF - PIER + 0.1, "left"),
                                               (False, -HW, -1, YB + PIER - 0.1, YF - PIER + 0.1, "right")):
        # the landing covers the front plinth between the cheek walls
        plinth_holes = [(-COLS - 0.6, COLS + 0.6, -1, PL + 1)] if side == "front" else []
        _wall(p, rnd, along_x, fixed, out, s0, s1, 0.0, PL, plinth_holes, STONES, rows=(0.36, 0.42), lens=(0.8, 1.4),
              depth=0.2, proud=0.07, mortar="bk_stone_d")
        _wall(p, rnd, along_x, fixed, out, s0, s1, PL, WT, holes[side], SANDS)
    # plinth band, broken at the doorway (it made an 18 cm lip on the threshold)
    for a, b in ((-HW + PIER, DOOR[0] - 0.2), (DOOR[1] + 0.2, HW - PIER)):
        p.add("box", "bk_trim_d", ((a + b) / 2, YF - 0.01, PL + 0.03), (b - a, 0.16, 0.06), bevel=-1)
    # corner piers: quoin stacks, cap, finial
    for sx in (-1, 1):
        for sy, yy in ((1, YF), (-1, YB)):
            cx, cy = sx * (HW - PIER / 2 + 0.085), yy - sy * (PIER / 2 - 0.085)
            z, k = 0.0, 0
            while z < WT + 0.3 - 0.02:
                h = min(0.42 if z < PL else rnd.uniform(0.48, 0.56), WT + 0.3 - z)
                m = rnd.choice(STONES) if z < PL else rnd.choice(["bk_trim", "bk_sand_l", "bk_trim"])
                grow = 0.06 if k % 2 else 0.0
                p.add("box", m, (cx + sx * grow / 2, cy + sy * grow / 2, z + h / 2),
                      (PIER + grow - 0.02, PIER + grow - 0.02, h - 0.03), rot=(0, 0, rnd.uniform(-0.02, 0.02)), bevel=-1)
                z += h
                k += 1
            p.add("box", "bk_trim_d", (cx, cy, WT + 0.36), (PIER + 0.14, PIER + 0.14, 0.12))
            p.add("box", "bk_trim", (cx, cy, WT + 0.48), (PIER + 0.06, PIER + 0.06, 0.12))
            _finial(p, cx, cy, WT + 0.54, rnd)
    # cornice: frieze band, projecting moulding, dentils on the front
    for along_x, fixed, out, ln in ((True, YF, 1, 2 * HW), (True, YB, -1, 2 * HW), (False, HW, 1, YF - YB), (False, -HW, -1, YF - YB)):
        for pr, z0, z1, m in ((0.05, WT - 0.02, WT + 0.1, "bk_trim_d"), (0.17, WT + 0.1, CORNICE, "bk_trim")):
            c = fixed + out * (pr - T) / 2
            sz = (ln + 2 * pr, T + pr, z1 - z0)
            if along_x:
                p.add("box", m, (0, c, (z0 + z1) / 2), sz)
            else:
                p.add("box", m, (c, (YF + YB) / 2, (z0 + z1) / 2), (sz[1], sz[0], sz[2]))
    for i in range(14):
        x = -HW + 0.25 + (2 * HW - 0.5) * (i + 0.5) / 14
        if abs(x) > 2.0:
            p.add("box", "bk_trim_d", (x, YF + 0.12, WT + 0.06), (0.12, 0.08, 0.08), bevel=-1)
    # hip roof (ridge along x), seams and ridge caps
    rx0, ry0, ry1 = HW + 0.05, YB - 0.05, YF + 0.05
    ym = (ry0 + ry1) / 2
    hr = rx0 - (ry1 - ry0) / 2
    zr = CORNICE - 0.02
    verts = [(-rx0, ry1, zr), (rx0, ry1, zr), (rx0, ry0, zr), (-rx0, ry0, zr), (-hr, ym, RIDGE), (hr, ym, RIDGE)]
    _poly(p, "bk_roof", verts, [(0, 1, 5, 4), (2, 3, 4, 5)], (0, ym, zr))
    _poly(p, "bk_roof_l", verts, [(1, 2, 5), (3, 0, 4)], (0, ym, zr))
    half = (ry1 - ry0) / 2
    ang = math.atan2(RIDGE - zr, half)
    for sy in (1, -1):
        x = -rx0 + 0.3
        while x < rx0 - 0.25:
            run = min(half, rx0 - abs(x)) - 0.05  # plan length up to the hip line
            if run > 0.2:
                yy = ym + sy * (half - run / 2)
                zz = zr + (RIDGE - zr) * (1 - (half - run / 2) / half) + 0.025
                p.add("box", "bk_roof_l" if rnd.random() < 0.6 else "wood_dark", (x, yy, zz), (0.05, run / math.cos(ang), 0.04),
                      rot=(-sy * ang, 0, 0), bevel=-1)
            x += rnd.uniform(0.66, 0.76)
    p.add("box", "bk_roof_l", (0, ym, RIDGE + 0.04), (2 * hr + 0.12, 0.2, 0.1), bevel=-1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            a, b = Vector((sx * rx0, ym + sy * half, zr)), Vector((sx * hr, ym, RIDGE))
            d = b - a
            p.add("box", "bk_roof_l", tuple((a + b) / 2 + Vector((0, 0, 0.04))), (d.length, 0.16, 0.08),
                  rot=tuple(d.to_track_quat("X", "Z").to_euler()), bevel=-1)
    # chimney (leans a touch), stone cap
    cx, cy = CHIMNEY
    z = CORNICE
    for i, (h, s) in enumerate(((0.5, 0.62), (0.45, 0.6), (0.45, 0.58))):
        p.add("box", rnd.choice(["bk_sand", "bk_sand_d"]), (cx + i * 0.015, cy, z + h / 2), (s, s - 0.08, h), rot=(0, 0.02, 0.03 * i), bevel=-1)
        z += h
    p.add("box", "bk_trim_d", (cx + 0.05, cy, z + 0.06), (0.78, 0.7, 0.12))
    p.add("box", "bk_trim", (cx + 0.05, cy, z + 0.2), (0.6, 0.52, 0.16))
    p.add("box", "charcoal", (cx + 0.05, cy, z + 0.285), (0.34, 0.26, 0.02), bevel=-1)
    # door frame: stepped architrave, transom block with keystone
    x0, x1, top = DOOR
    for xx in (x0 - 0.1, x1 + 0.1):
        p.add("box", "bk_trim", (xx, YF + 0.04, (FL + top) / 2), (0.2, 0.14, top - FL), bevel=-1)
    p.add("box", "bk_trim", (0, YF + 0.05, top + 0.12), (x1 - x0 + 0.5, 0.16, 0.24))
    p.add("box", "bk_trim_d", (0, YF + 0.1, top + 0.16), (0.22, 0.12, 0.32), bevel=-1)
    # landing, steps and stepped cheek walls
    lw = COLS + 0.55
    p.add("box", "bk_stone_l", (0, (YF + YL) / 2, FL / 2), (2 * lw, YL - YF, FL))
    for i in range(STEPS):
        y0 = YL + i * STEP_D
        top_z = FL - (i + 1) * STEP_H
        p.add("box", rnd.choice(STONES), (0, y0 + STEP_D / 2 + 0.01, top_z / 2), (2 * lw, STEP_D + 0.02, top_z))
    for sx in (-1, 1):
        x = sx * (lw + 0.22)
        p.add("box", "bk_stone", (x, (YF + YL) / 2 + 0.05, (FL + 0.3) / 2), (0.48, YL - YF + 0.1, FL + 0.3))
        p.add("box", "bk_stone_d", (x, (YF + YL) / 2 + 0.05, FL + 0.34), (0.56, YL - YF + 0.18, 0.08))
        for i in range(STEPS):
            hh = FL + 0.15 - (i + 1) * 0.2
            p.add("box", rnd.choice(STONES), (x, YL + (i + 0.5) * STEP_D, hh / 2), (0.46, STEP_D + 0.01, hh), rot=(0, 0, rnd.uniform(-0.02, 0.02)))
    # columns: square base, tapered shaft, capital
    for sx in (-1, 1):
        x = sx * COLS
        p.add("box", "bk_trim_d", (x, YC, FL + 0.1), (0.52, 0.52, 0.2))
        p.add("cyl", "bk_trim", (x, YC, FL + 0.26), (0.46, 0.46, 0.12), seg=8)
        p.add("cyl", "bk_trim", (x, YC, (FL + 0.32 + ENT[0] - 0.3) / 2), (0.4, 0.4, ENT[0] - 0.3 - FL - 0.32), seg=8, taper=0.86)
        p.add("cyl", "bk_trim_d", (x, YC, ENT[0] - 0.24), (0.42, 0.42, 0.1), seg=8)
        p.add("box", "bk_trim", (x, YC, ENT[0] - 0.1), (0.56, 0.56, 0.2))
        # pilaster on the wall behind the column
        p.add("box", "bk_trim", (x, YF + 0.06, (PL + ENT[0]) / 2), (0.42, 0.14, ENT[0] - PL), bevel=-1)
    # frieze, cornice, pediment with its tympanum and raking cornices
    fy0, fy1 = YF - 0.05, YF + 1.0
    p.add("box", "bk_trim", (0, (fy0 + fy1) / 2, (ENT[0] + ENT[1]) / 2), (2 * COLS + 0.9, fy1 - fy0, ENT[1] - ENT[0]))
    p.add("box", "bk_trim_d", (0, fy1 + 0.01, ENT[0] + 0.06), (2 * COLS + 0.9, 0.04, 0.12), bevel=-1)
    pz = ENT[1] + 0.24
    p.add("box", "bk_trim_d", (0, (fy0 + fy1) / 2 + 0.06, ENT[1] + 0.12), (2 * COLS + 1.2, fy1 - fy0 + 0.16, 0.24))
    ph, pw = 1.0, COLS + 0.62
    p.add("prism", "bk_trim", (0, (YF - 0.25 + fy1) / 2, pz), (1, fy1 - YF + 0.25, 1), profile=[(-pw, 0), (pw, 0), (0, ph)])
    p.add("prism", "bk_sand_d", (0, fy1 + 0.01, pz), (1, 0.04, 1), profile=[(-pw + 0.42, 0.12), (pw - 0.42, 0.12), (0, ph - 0.22)])
    slope = math.atan2(ph, pw)
    L = math.hypot(pw, ph) + 0.2
    for sx in (-1, 1):
        p.add("box", "bk_trim_d", (sx * pw / 2, (YF - 0.25 + fy1) / 2 + 0.05, pz + ph / 2 + 0.06),
              (L, fy1 - YF + 0.4, 0.14), rot=(0, sx * slope, 0))
    p.add("box", "bk_trim", (0, fy1 - 0.1, pz + ph + 0.08), (0.36, 0.3, 0.16))  # apex block
    # gold coin stacks in the tympanum
    for dx, n, dy in ((-0.26, 3, 0.0), (0.0, 5, 0.04), (0.26, 2, 0.0)):
        for k in range(n):
            p.add("cyl", "gold", (dx + rnd.uniform(-0.015, 0.015), fy1 + 0.12 + dy, pz + 0.17 + k * 0.075), (0.24, 0.24, 0.07), seg=8)
    # sign board on the frieze
    cx, cz, sw, sh = SIGN
    p.add("box", "bk_sign", (cx, fy1 + 0.03, cz), (sw, 0.06, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "bk_trim_d", (cx, fy1 + 0.05, cz + dz), (sw + 0.12, 0.06, 0.07), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "bk_trim_d", (cx + dx, fy1 + 0.05, cz), (0.07, 0.06, sh + 0.12), bevel=-1)
    for w in WINDOWS:
        _window(p, *w)
    # lanterns on the columns (towards the door) and on the -x wall
    for sx in (-1, 1):
        _lantern(p, sx * (COLS - 0.5), YC, 2.35, dx=sx * 0.3)
    _lantern(p, -HW - 0.22, YF - 0.58, 2.45, dx=0.2)
    # dressing: crates and the money sack by the +x cheek, barrels on the -x side
    _crate(p, 2.95, 2.45, 0.0, 0.62, 0.08)
    _crate(p, 2.9, 2.45, 0.62, 0.48, -0.25)
    _crate(p, 3.05, 3.15, 0.0, 0.5, 0.3)
    _sack(p, 2.55, 3.6, 0.0, 1.0, 0.35)
    _barrel(p, -2.95, 2.4)
    _barrel(p, -3.05, 3.1, 0.0)
    ob = p.build()
    convert_refs.STYLE["town_bank2"] = {}
    convert_refs.stylize(ob, "town_bank2")
    _layout()


def _layout():
    lo = (-HW + T, YB + T, FL + 0.01)
    hi = (HW - T, YF - T, 3.75)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h, _ in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -round(YL + STEPS * STEP_D, 3), "porch_y": FL, "ramp_in": True, "top_step_z": -YL, "windows": wins,
        "sign": {"text": "SIGN_BANK", "center": g((SIGN[0], YF + 1.06, SIGN[1])), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_bank2.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ hall props
_kit = lambda f: asset(f, family="building_kit")


@_kit
def bank_teller_counter():
    """Teller counter 3.6 m wide, 1.1 tall, 0.7 deep: panelled front (+Y, the customers' side), three
    arched brass cages with a pay slot each, wooden posts between them, papers and name plates.
    Origin: floor, footprint centre."""
    p = Part("bank_teller_counter")
    Wd, D, H = 3.6, 0.7, 1.1
    p.add("box", "wood_dark", (0, -0.02, H / 2 - 0.03), (Wd - 0.08, D - 0.1, H - 0.06))
    p.add("box", "wood_light", (0, 0.02, H - 0.03), (Wd + 0.1, D + 0.08, 0.06))
    p.add("box", "wood_dark", (0, D / 2 - 0.02, 0.07), (Wd, 0.08, 0.14), bevel=-1)
    for i in range(6):  # raised panels
        x = -Wd / 2 + Wd * (i + 0.5) / 6
        p.add("box", "wood", (x, D / 2 - 0.03, 0.58), (Wd / 6 - 0.14, 0.03, 0.7))
        p.add("box", "wood_light", (x, D / 2 - 0.01, 0.58), (Wd / 6 - 0.3, 0.02, 0.5), bevel=-1)
    for x in [-Wd / 2 + 0.04 + (Wd - 0.08) * k / 6 for k in range(7)]:
        p.add("box", "wood_dark", (x, D / 2 - 0.01, 0.58), (0.06, 0.05, 0.82), bevel=-1)
    # cages
    cw, ch = 0.86, 0.8
    for k, cx in enumerate((-1.2, 0.0, 1.2)):
        z0 = H
        p.add("box", "brass", (cx, 0.12, z0 + 0.03), (cw, 0.08, 0.06), bevel=-1)
        for sx in (-1, 1):
            p.add("box", "brass", (cx + sx * cw / 2, 0.12, z0 + ch / 2), (0.05, 0.06, ch), bevel=-1)
        r = cw / 2
        zs = z0 + ch
        ring = _arch_profile(r + 0.03, zs, 0.0, math.pi) + _arch_profile(r - 0.03, zs, math.pi, 0.0)
        p.add("prism", "brass", (cx, 0.12, 0), (1, 0.06, 1), profile=ring)
        p.add("box", "brass", (cx, 0.12, z0 + 0.2), (cw, 0.05, 0.035), bevel=-1)
        for i in range(9):
            u = -r + cw * (i + 0.5) / 9
            top = zs + math.sqrt(max(0.0, r * r - u * u)) - 0.02
            p.add("cyl", "brass", (cx + u, 0.12, (z0 + 0.2 + top) / 2), (0.02, 0.02, top - z0 - 0.2), seg=4)
        p.add("box", "wood_dark", (cx, 0.23, z0 + 0.02), (0.42, 0.18, 0.02), bevel=-1)  # pay slot tray
        p.add("box", "cream", (cx, D / 2 + 0.02, z0 + 0.04), (0.3, 0.02, 0.07), rot=(-0.4, 0, 0), bevel=-1)  # name plate
        p.add("box", "paper", (cx - 0.25, -0.12, z0 + 0.005), (0.22, 0.3, 0.01), rot=(0, 0, 0.2 * (k - 1)), bevel=-1)
    for x in (-Wd / 2 + 0.05, -0.6, 0.6, Wd / 2 - 0.05):  # posts between the cages, top rail
        p.add("box", "wood_dark", (x, 0.12, H + 0.6), (0.1, 0.12, 1.2), bevel=-1)
    p.add("box", "wood_dark", (0, 0.12, H + 1.24), (Wd + 0.1, 0.16, 0.1))
    p.add("cyl", "charcoal", (0.45, -0.15, H + 0.04), (0.07, 0.07, 0.08), seg=6)  # inkwell
    for k in range(3):  # coin piles on the back shelf
        p.add("cyl", "gold", (-0.6 + k * 1.2 + 0.25, -0.2, H + 0.02 + 0.02 * k), (0.07, 0.07, 0.04 + 0.04 * k), seg=8)
    p.build()


@_kit
def bank_vault():
    """Steel safe-vault set against a wall, 1.8 m wide, 2.3 tall, 0.55 deep: riveted frame, a
    square door with a spoked brass wheel, dial and hinges. Back at y = 0, front +Y."""
    p = Part("bank_vault")
    Wd, H, D = 1.8, 2.3, 0.55
    p.add("box", "metal", (0, D / 2, H / 2), (Wd, D, H))
    p.add("box", "iron", (0, D / 2, H - 0.06), (Wd + 0.06, D + 0.04, 0.12))
    p.add("box", "iron", (0, D / 2, 0.06), (Wd + 0.06, D + 0.04, 0.12))
    p.add("box", "iron", (0, D + 0.02, 1.12), (1.36, 0.06, 1.7))      # door
    p.add("box", "metal", (0, D + 0.05, 1.12), (1.16, 0.04, 1.5))
    for x in (-0.62, 0.62):
        for z in (0.36, 1.88):
            p.add("cyl", "brass", (x, D + 0.08, z), (0.05, 0.05, 0.03), seg=6, rot=(math.pi / 2, 0, 0))
    for z in (0.55, 1.7):  # hinges on the -x side
        p.add("cyl", "iron", (-0.7, D + 0.06, z), (0.1, 0.1, 0.3), seg=8)
    cz = 1.12
    p.add("cyl", "iron", (0, D + 0.08, cz), (0.62, 0.62, 0.05), seg=12, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "brass", (0, D + 0.13, cz), (0.56, 0.56, 0.04), seg=12, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "iron", (0, D + 0.13, cz), (0.44, 0.44, 0.05), seg=12, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "brass", (0, D + 0.17, cz), (0.14, 0.14, 0.08), seg=8, rot=(math.pi / 2, 0, 0))
    for k in range(6):
        a = k * math.pi / 3
        p.add("box", "brass", (0.14 * math.cos(a), D + 0.17, cz + 0.14 * math.sin(a)), (0.28, 0.04, 0.04), rot=(0, -a, 0), bevel=-1)
        p.add("sphere", "brass", (0.3 * math.cos(a), D + 0.17, cz + 0.3 * math.sin(a)), (0.07, 0.07, 0.07), sub=1)
    p.add("cyl", "charcoal", (0.4, D + 0.1, 1.62), (0.16, 0.16, 0.04), seg=8, rot=(math.pi / 2, 0, 0))  # dial
    p.add("box", "brass", (0.4, D + 0.12, 1.68), (0.02, 0.02, 0.06), bevel=-1)
    p.add("box", "brass", (0, D + 0.04, 2.05), (0.6, 0.02, 0.12), bevel=-1)  # maker's plate
    p.build()


@_kit
def bank_rope_barrier():
    """Two brass posts 1.4 m apart with a red velvet rope swag between them. Origin: floor, centre."""
    p = Part("bank_rope_barrier")
    for x in (-0.7, 0.7):
        p.add("cyl", "brass", (x, 0, 0.02), (0.3, 0.3, 0.04), seg=8)
        p.add("cyl", "brass", (x, 0, 0.09), (0.14, 0.14, 0.1), seg=8, taper=0.6)
        p.add("cyl", "brass", (x, 0, 0.5), (0.06, 0.06, 0.8), seg=6)
        p.add("sphere", "brass", (x, 0, 0.94), (0.11, 0.11, 0.11), sub=1)
    n = 6
    pts = [(-0.66 + 1.32 * i / n, 0.84 - 0.18 * math.sin(math.pi * i / n)) for i in range(n + 1)]
    for (xa, za), (xb, zb) in zip(pts, pts[1:]):
        p.add("cyl", "bk_velvet", ((xa + xb) / 2, 0, (za + zb) / 2), (0.045, 0.045, math.hypot(xb - xa, zb - za) + 0.02),
              seg=6, rot=(0, math.pi / 2 - math.atan2(zb - za, xb - xa), 0))
    p.build()


@_kit
def bank_plant():
    """Potted palm about 1.1 m tall in a terracotta pot. Origin: floor, pot centre."""
    p = Part("bank_plant")
    rnd = random.Random(5)
    p.add("lathe", "bk_pot", (0, 0, 0), (1, 1, 1), seg=8, profile=[(0, 0), (0.15, 0), (0.2, 0.3), (0.23, 0.33), (0.23, 0.38), (0.0, 0.38)])
    p.add("cyl", "wood_dark", (0, 0, 0.37), (0.38, 0.38, 0.02), seg=8)
    p.add("cyl", "wood", (0, 0, 0.55), (0.05, 0.05, 0.36), seg=5)
    for k in range(9):
        a = k * math.tau / 9 + rnd.uniform(-0.2, 0.2)
        tilt = rnd.uniform(0.6, 1.2)
        ln = rnd.uniform(0.45, 0.62)
        c = Vector((math.cos(a), math.sin(a), 0))
        base = Vector((0, 0, 0.7 - 0.08 * (k % 3)))
        mid = base + c * math.sin(tilt) * ln / 2 + Vector((0, 0, math.cos(tilt) * ln / 2))
        p.add("box", rnd.choice(["leaf", "bk_green", "leaf"]), tuple(mid), (0.16, ln, 0.02), rot=(math.pi / 2 - tilt, 0, a - math.pi / 2), bevel=-1)
    p.build()


@_kit
def bank_rug():
    """Red hall runner 2.6 x 1.2 m with a gold border. Origin: floor, centre."""
    p = Part("bank_rug")
    p.add("box", "gold", (0, 0, 0.005), (2.6, 1.2, 0.01), bevel=-1)
    p.add("box", "bk_velvet", (0, 0, 0.008), (2.44, 1.04, 0.01), bevel=-1)
    p.add("box", "brick", (0, 0, 0.011), (2.2, 0.8, 0.01), bevel=-1)
    p.add("box", "bk_velvet", (0, 0, 0.014), (2.1, 0.7, 0.01), bevel=-1)
    for x in (-1.3, 1.3):  # fringes
        for i in range(8):
            p.add("box", "cream", (x * 1.03, -0.5 + i / 7, 0.006), (0.08, 0.03, 0.008), bevel=-1)
    p.build()


@_kit
def bank_desk():
    """Banker's pedestal desk 1.6 x 0.8 m, 0.8 tall; the banker sits on the -Y side, visitors face +Y.
    Green blotter, ledger and papers, a brass lamp with a glowing shade, inkwell and a coin pile.
    Origin: floor, footprint centre."""
    p = Part("bank_desk")
    Wd, D, H = 1.6, 0.8, 0.8
    p.add("box", "wood", (0, 0, H - 0.03), (Wd + 0.06, D + 0.06, 0.06))
    for sx in (-1, 1):
        p.add("box", "wood_dark", (sx * (Wd / 2 - 0.25), 0, (H - 0.06) / 2), (0.48, D - 0.04, H - 0.06))
        for k in range(3):
            p.add("box", "wood", (sx * (Wd / 2 - 0.25), -D / 2 + 0.01, 0.15 + k * 0.22), (0.4, 0.03, 0.18), bevel=-1)
            p.add("box", "brass", (sx * (Wd / 2 - 0.25), -D / 2 - 0.01, 0.17 + k * 0.22), (0.08, 0.02, 0.02), bevel=-1)
    p.add("box", "wood_dark", (0, D / 2 - 0.04, (H - 0.06) / 2 + 0.1), (Wd - 0.96, 0.04, H - 0.26))  # modesty panel
    p.add("box", "wood", (0, D / 2 - 0.02, 0.45), (Wd - 1.1, 0.03, 0.3), bevel=-1)
    p.add("box", "cloth_green", (0, -0.05, H + 0.005), (0.8, 0.5, 0.01), bevel=-1)
    p.add("box", "cloth_red", (-0.1, -0.05, H + 0.03), (0.32, 0.24, 0.04))  # ledger
    p.add("box", "paper", (-0.08, -0.05, H + 0.055), (0.28, 0.2, 0.01), bevel=-1)
    p.add("box", "paper", (0.3, 0.05, H + 0.015), (0.2, 0.28, 0.01), rot=(0, 0, 0.3), bevel=-1)
    p.add("box", "paper", (0.32, 0.08, H + 0.025), (0.2, 0.28, 0.01), rot=(0, 0, -0.1), bevel=-1)
    # books
    for k, c in enumerate(("brick", "cloth_green", "leather")):
        p.add("box", c, (-0.62, 0.15, H + 0.03 + k * 0.05), (0.24, 0.18, 0.05), rot=(0, 0, 0.1 * k))
    p.add("cyl", "charcoal", (0.15, -0.25, H + 0.03), (0.06, 0.06, 0.06), seg=6)
    p.add("box", "white", (0.17, -0.25, H + 0.1), (0.01, 0.02, 0.12), rot=(0.3, 0, 0), bevel=-1)
    for k in range(4):
        p.add("cyl", "gold", (0.45, -0.2, H + 0.01 + k * 0.022), (0.08, 0.08, 0.02), seg=8)
    # lamp
    p.add("cyl", "brass", (0.62, 0.15, H + 0.02), (0.18, 0.18, 0.04), seg=8)
    p.add("cyl", "brass", (0.62, 0.15, H + 0.2), (0.035, 0.035, 0.36), seg=6)
    p.add("cyl", "lamp_glow", (0.62, 0.15, H + 0.43), (0.3, 0.3, 0.16), seg=8, taper=0.55)
    p.build()


@_kit
def bank_armchair():
    """Red leather swivel armchair, seat facing +Y. Origin: floor, centre."""
    p = Part("bank_armchair")
    p.add("cyl", "wood_dark", (0, 0, 0.05), (0.5, 0.5, 0.06), seg=6)
    p.add("cyl", "wood_dark", (0, 0, 0.25), (0.08, 0.08, 0.36), seg=6)
    p.add("box", "bk_velvet", (0, 0.02, 0.47), (0.6, 0.56, 0.14))
    p.add("box", "bk_velvet", (0, -0.24, 0.85), (0.6, 0.14, 0.7), rot=(-0.12, 0, 0))
    p.add("box", "bk_velvet", (0, -0.27, 1.17), (0.5, 0.12, 0.16), rot=(-0.12, 0, 0))
    for sx in (-1, 1):
        p.add("box", "bk_velvet", (sx * 0.31, 0.0, 0.64), (0.12, 0.52, 0.24))
        p.add("box", "wood", (sx * 0.31, 0.02, 0.77), (0.13, 0.54, 0.04), bevel=-1)
    for x in (-0.18, 0.0, 0.18):  # buttons
        p.add("sphere", "brass", (x, -0.16, 0.92), (0.03, 0.03, 0.03), sub=1)
    p.build()


@_kit
def bank_globe():
    """Globe on a turned wooden floor stand, about 1.05 m tall. Origin: floor, centre."""
    p = Part("bank_globe")
    p.add("lathe", "wood_dark", (0, 0, 0), (1, 1, 1), seg=6,
          profile=[(0, 0), (0.22, 0), (0.22, 0.04), (0.06, 0.1), (0.04, 0.4), (0.07, 0.5), (0.05, 0.62), (0.16, 0.66), (0.0, 0.66)])
    p.add("sphere", "water", (0, 0, 0.88), (0.38, 0.38, 0.38), sub=2, rot=(0.4, 0, 0))
    for c in ((0.1, 0.13, 0.95, 0.16), (-0.12, 0.08, 0.8, 0.12), (0.05, -0.12, 0.98, 0.1)):
        x, y, z, s = c
        v = Vector((x, y, z - 0.88)).normalized() * 0.19
        p.add("box", "bk_green", (v.x, v.y, 0.88 + v.z), (s, s * 0.8, 0.03), rot=tuple(v.to_track_quat("Z", "Y").to_euler()), bevel=-1)
    p.add("cyl", "brass", (0, 0, 0.88), (0.46, 0.46, 0.03), seg=12, rot=(math.pi / 2, 0, 0.3))
    p.add("cyl", "brass", (0, 0, 0.66), (0.04, 0.04, 0.06), seg=6)
    p.build()


@_kit
def bank_stair():
    """Steep stair to the banker's office upstairs (decorative), 0.95 m wide, 2.55 m run, rising
    2.97 m towards -Y with a turned handrail on the +X side and a dark hatch under the ceiling
    (3.12 m). Origin: floor, footprint centre; the low end is at +Y (front)."""
    p = Part("bank_stair")
    n, run, rise, wd = 11, 2.55, 2.97, 0.95
    for i in range(n):
        y = run / 2 - (i + 0.5) * run / n
        z = (i + 1) * rise / n
        p.add("box", "wood_light" if i % 2 else "wood", (0, y, z - 0.03), (wd, run / n + 0.04, 0.06), bevel=-1)
        p.add("box", "wood_dark", (0, y + run / n / 2 - 0.01, z - rise / n / 2), (wd - 0.04, 0.03, rise / n), bevel=-1)
    ang = math.atan2(rise, run)
    L = math.hypot(run, rise)
    for sx in (-1, 1):  # strings
        p.add("box", "wood_dark", (sx * (wd / 2 + 0.03), 0, rise / 2 - 0.05), (0.06, L + 0.1, 0.26), rot=(ang, 0, 0))
    for i in range(0, n, 2):  # balusters and rail on +x
        y = run / 2 - (i + 0.5) * run / n
        z = (i + 1) * rise / n
        p.add("cyl", "wood", (wd / 2 + 0.03, y, z + 0.45), (0.05, 0.05, 0.9), seg=5)
    p.add("box", "wood", (wd / 2 + 0.03, 0, rise / 2 + 0.92), (0.08, L, 0.06), rot=(ang, 0, 0))
    p.add("cyl", "wood_dark", (wd / 2 + 0.03, run / 2 - 0.05, 0.55), (0.1, 0.1, 1.1), seg=6)  # newel post
    p.add("sphere", "brass", (wd / 2 + 0.03, run / 2 - 0.05, 1.14), (0.1, 0.1, 0.1), sub=1)
    p.add("box", "charcoal", (0, -run / 2 + 0.5, 3.12), (wd + 0.1, 1.1, 0.02), bevel=-1)  # hatch
    p.add("box", "wood_dark", (0, -run / 2 + 0.5, 3.1), (wd + 0.2, 1.2, 0.02), bevel=-1)
    p.build()


@_kit
def bank_money_sack():
    """Money sack with a $ on its front (+Y), 0.7 m tall. Origin: floor, centre."""
    p = Part("bank_money_sack")
    _sack(p, 0, 0, 0, 1.0)
    p.build()
