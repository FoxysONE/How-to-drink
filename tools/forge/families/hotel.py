"""Hotel Dusty Spur (owner's concept sheet "HOTEL DUSTY SPUR", assets/concepts/ville/hotel.png), on
the north-row hotel lot (8 m x 8.5 m, faces the saloon across the street).

Two-storey red clapboard house with cream trim under a hipped brown shingle roof with two brick
chimneys; a big arched red sign with a gold star stands on the cornice (Label3D key SIGN_HOTEL on its
cream panel); a full-width upper balcony with a cream balustrade sits on the porch posts and knee
braces, red-and-cream bunting hangs in the bays; lit transom, lanterns by the door, red curtains in
every window; benches, rocking chairs, flower barrels and a luggage pile on the porch; small side
balconies on the upper floor, a narrow outside stair on the -x side. Finished with the town style pass.
Writes assets/models/town_hotel2.json ("floors": 2: Interiors._hotel builds the upper floor).
Also builds the lobby props (hotel_*) so the shared generator stays untouched.
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from mathutils import Vector
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "ht_red": "A23A2C", "ht_red_d": "8A2F24", "ht_red_l": "B04434",
    "ht_trim": "E6CFA2", "ht_trim_d": "C9A877",
    "ht_roof": "6A4636", "ht_roof_l": "7A5442", "ht_roof_d": "4F3328",
    "ht_brick": "8A4A38", "ht_stone": "7E766C", "ht_sign": "9A2E24", "ht_panel": "EEDDB6",
    "ht_velvet": "9E2F2A", "ht_velvet_d": "7E2420", "ht_curtain": "A8302A", "ht_pot": "B0673E",
})
REDS = ["ht_red", "ht_red", "ht_red_d", "ht_red_l"]

W, HW = 7.3, 3.65
YF, YB = 2.2, -3.5          # facade and back wall (outer faces)
FL = 0.45                   # ground floor level
UP = 3.3                    # storey height (Interiors._hotel: upper floor at FL + 3.3)
BZ = FL + UP                # balcony / upper floor level
WT = 6.55                   # wall top (cornice)
TOP = FL + 6.0              # interior ceiling (upper rooms 2.7 m)
YP = 3.6                    # porch edge
STEP_D, STEPS = 0.33, 2
PW = W + 0.4                # porch and balcony width
DOOR = (-0.65, 0.65, FL + 2.5)  # x0, x1, top (absolute)
ZG, ZU = FL + 1.55, BZ + 1.3    # window centres: ground, upper
# (side, along, z centre, width, height); along = x (front/back) or y (left = +x, right = -x)
WINDOWS = ([("front", x, ZG, 0.85, 1.4) for x in (-2.9, -1.65, 1.65, 2.9)] +
           [("front", x, ZU, 0.85, 1.25) for x in (-2.85, -1.45, 0.0, 1.45, 2.85)] +
           [("left", y, ZG, 0.85, 1.4) for y in (-1.6, 0.75)] + [("left", y, ZU, 0.85, 1.25) for y in (-2.0, 0.7)] +
           [("right", 1.0, ZG, 0.85, 1.4)] + [("right", y, ZU, 0.85, 1.25) for y in (-2.0, 0.7)] +
           [("back", x, ZG, 0.8, 1.4) for x in (-1.2, 2.5)] + [("back", x, ZU, 0.8, 1.25) for x in (-2.7, -0.9, 0.9, 2.7)])
# hipped roof: eave rectangle, pitch, ridge
XE, YEF, YEB = HW + 0.35, YF + 0.35, YB - 0.35
Z0 = WT + 0.1
RUN = (YEF - YEB) / 2
RISE = 1.45
YC = (YEF + YEB) / 2
RH = XE - RUN               # ridge half length
ZR = Z0 + RISE
SIGN_Y = YF + 0.44          # front face of the sign board (clears the eave)
SIGN = (0.0, 6.62, 3.1, 1.0)   # text panel: x, z centre, width, height
POSTS = (-PW / 2 + 0.12, -2.3, -1.0, 1.0, 2.3, PW / 2 - 0.12)
SIDE_BAL = (-2.6, -0.6)     # side balconies (y span), 0.4 m out
SB = 0.4


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def roof_z(x, y):
    """Height of the hipped roof surface above (x, y)."""
    d = min(XE - abs(x), YEF - y, y - YEB)
    return Z0 + RISE * max(0.0, d) / RUN


# ------------------------------------------------------------------ geometry helpers
def _quad(p, m, a, b, c, d, t, out=None, lift=(0, 0, 0, 0)):
    """Slab whose outer face is the quad a-b-c-d (a->b and a->d its edges), t thick, lifted per corner
    along its normal. `out` picks the outer side."""
    a, b, c, d = Vector(a), Vector(b), Vector(c), Vector(d)
    n = (b - a).cross(d - a).normalized()
    if out is not None and n.dot(Vector(out)) < 0:
        b, d = d, b
        lift = (lift[0], lift[3], lift[2], lift[1])
        n = -n

    def f(co):
        u, v, w = co.x + 0.5, co.y + 0.5, co.z + 0.5
        pt = a * (1 - u) * (1 - v) + b * u * (1 - v) + c * u * v + d * (1 - u) * v
        lf = lift[0] * (1 - u) * (1 - v) + lift[1] * u * (1 - v) + lift[2] * u * v + lift[3] * (1 - u) * v
        return pt + n * (lf + t * (w - 1))
    p.add("box", m, (0, 0, 0), (1, 1, 1), bevel=-1, deform=f)


def _beam(p, m, a, b, w, h=None):
    """Square-ish beam from a to b (w wide, h deep)."""
    a, b = Vector(a), Vector(b)
    h = h or w
    dv = (b - a)
    di = dv.normalized()
    side = di.cross(Vector((0, 0, 1)))
    side = side.normalized() if side.length > 1e-4 else Vector((1, 0, 0))
    upv = di.cross(side)
    p.add("box", m, (0, 0, 0), (1, 1, 1), bevel=-1,
          deform=lambda co: a + dv * (co.x + 0.5) + side * (w * co.y) + upv * (h * co.z))


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out):
    """Horizontal clapboard rows between z0 and z1, split around the openings."""
    z = z0
    while z < z1 - 0.03:
        h = min(rnd.uniform(0.3, 0.34), z1 - z)
        segs, s = [], s0
        for h0, h1, hz0, hz1 in sorted(holes):
            if hz0 < z + h and z < hz1:
                if h0 > s:
                    segs.append((s, min(h0, s1)))
                s = max(s, h1)
        segs.append((s, s1))
        for a, b in segs:
            if b - a < 0.05:
                continue
            d = 0.09 + rnd.uniform(-0.015, 0.012)
            c = fixed - out * d / 2
            m = rnd.choice(REDS)
            if along_x:
                p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.016), bevel=-1)
            else:
                p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.016), bevel=-1)
        z += h


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.4, DOOR[2]))
    return hs


def _frame(p, rnd, side, a, zc, w, h):
    """Cream casing with a capped head, sill, a glazing cross and red curtains tied back inside."""
    tilt = rnd.uniform(-0.012, 0.012)
    if side in ("front", "back"):
        o = 1 if side == "front" else -1
        y = YF if side == "front" else YB
        def put(u, z, sx, sz, d, m, off):
            p.add("box", m, (a + u, y + o * off, z), (sx, d, sz), rot=(0, tilt, 0), bevel=-1)
    else:
        o = 1 if side == "left" else -1
        x = HW * o
        def put(u, z, sx, sz, d, m, off):
            p.add("box", m, (x + o * off, a + u, z), (d, sx, sz), rot=(tilt, 0, 0), bevel=-1)
    put(0, zc + h / 2 + 0.1, w + 0.34, 0.2, 0.08, "ht_trim", 0.04)            # head
    put(0, zc + h / 2 + 0.24, w + 0.46, 0.08, 0.16, "ht_trim_d", 0.07)        # cap
    put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, 0.16, "ht_trim_d", 0.06)         # sill
    for u in (-w / 2 - 0.07, w / 2 + 0.07):
        put(u, zc, 0.14, h + 0.1, 0.08, "ht_trim", 0.04)
    put(0, zc, 0.04, h, 0.03, "ht_trim", -0.03)                               # glazing cross
    put(0, zc + h * 0.1, w, 0.04, 0.03, "ht_trim", -0.03)
    for u in (-w / 2 + 0.08, w / 2 - 0.08):                                   # curtains
        put(u, zc - h * 0.05, 0.16, h * 0.9, 0.04, "ht_curtain", -0.09)
    put(0, zc + h / 2 - 0.08, w, 0.16, 0.04, "ht_curtain", -0.09)             # valance


def _star(p, x, y, z, r, mat="gold", depth=0.06, rot=(0, 0, 0)):
    pts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        rr = r if k % 2 == 0 else r * 0.45
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    p.add("prism", mat, (x, y, z), (1, depth, 1), rot=rot, profile=pts)


def _swag(p, x0, x1, y, z, sag, depth=0.04):
    """Bunting drape hanging from z between x0 and x1: cream edge, red cloth in front."""
    cx = (x0 + x1) / 2
    p.add("prism", "ht_trim", (cx, y, z), (1, depth, 1), profile=_swag_outline(x1 - x0, sag))
    p.add("prism", "ht_curtain", (cx, y + depth * 0.8, z + 0.01), (1, depth, 1), profile=_swag_outline((x1 - x0) * 0.94, sag * 0.8))


def _swag_outline(w, sag, n=5):
    """Closed outline (counter-clockwise seen from -Y): sagging bottom edge left to right, straight top."""
    pts = [(-w / 2 + w * i / n, -sag * math.sin(math.pi * i / n)) for i in range(n + 1)]
    return pts + [(w / 2, 0.03), (-w / 2, 0.03)]


def _lantern(p, x, y, z, bracket=0.0):
    if bracket:
        p.add("box", "iron", (x, y - bracket / 2, z + 0.42), (0.04, bracket, 0.04), bevel=-1)
        p.add("box", "iron", (x, y, z + 0.36), (0.02, 0.02, 0.12), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.24), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, y, z - 0.15), (0.1, 0.1, 0.06), bevel=-1)


def _barrel_flowers(p, rnd, x, y, z=0.0):
    p.add("cyl", "wood_light", (x, y, z + 0.3), (0.56, 0.56, 0.6), seg=10, taper=0.94)
    for dz in (0.1, 0.5):
        p.add("cyl", "iron", (x, y, z + dz), (0.58, 0.58, 0.04), seg=10)
    p.add("cyl", "wood_dark", (x, y, z + 0.6), (0.48, 0.48, 0.03), seg=8)
    for k in range(5):
        a = k * math.tau / 5 + rnd.uniform(-0.3, 0.3)
        p.add("cone", "leaf", (x + 0.13 * math.cos(a), y + 0.13 * math.sin(a), z + 0.75), (0.16, 0.16, 0.34), seg=4,
              rot=(0.4 * math.sin(a), -0.4 * math.cos(a), a))
    for k, m in enumerate(("cloth_red", "ochre", "cloth_red", "gold", "ochre", "cloth_red")):
        a = k * math.tau / 6 + 0.4
        r = 0.08 if k == 5 else 0.17
        p.add("box", m, (x + r * math.cos(a), y + r * math.sin(a), z + 0.84 + 0.05 * (k % 2)), (0.13, 0.13, 0.1),
              rot=(0.3, 0.2, a), bevel=-1)


def _bench(p, x, y, z, length=1.4, rot=0.0):
    c, s = math.cos(rot), math.sin(rot)
    tr = lambda dx, dy: (x + dx * c - dy * s, y + dx * s + dy * c)
    p.add("box", "wood_light", (*tr(0, 0), z + 0.44), (length, 0.4, 0.06), rot=(0, 0, rot))
    p.add("box", "wood", (*tr(0, -0.18), z + 0.75), (length, 0.05, 0.3), rot=(0, 0, rot), bevel=-1)
    for dx in (-length / 2 + 0.12, length / 2 - 0.12):
        p.add("box", "wood_dark", (*tr(dx, 0), z + 0.22), (0.07, 0.36, 0.44), rot=(0, 0, rot), bevel=-1)
        p.add("box", "wood_dark", (*tr(dx, -0.16), z + 0.6), (0.06, 0.06, 0.32), rot=(0, 0, rot), bevel=-1)


def _rocker(p, x, y, z, rot=0.0, seat="ht_velvet"):
    """Rocking chair facing +Y turned by rot."""
    c, s = math.cos(rot), math.sin(rot)
    tr = lambda dx, dy, dz: (x + dx * c - dy * s, y + dx * s + dy * c, z + dz)
    R = (0, 0, rot)
    p.add("box", "wood_light", tr(0, 0.02, 0.45), (0.52, 0.48, 0.05), rot=R)
    p.add("box", seat, tr(0, 0.02, 0.49), (0.46, 0.42, 0.05), rot=R, bevel=-1)
    for dx in (-0.24, 0.24):
        for dy in (-0.2, 0.22):
            p.add("box", "wood", tr(dx, dy, 0.28), (0.05, 0.05, 0.34), rot=R, bevel=-1)
        p.add("box", "wood", tr(dx, -0.24, 0.85), (0.05, 0.05, 0.85), rot=(-0.18, 0, rot), bevel=-1)
        p.add("box", "wood_light", tr(dx, 0.0, 0.7), (0.06, 0.48, 0.04), rot=R, bevel=-1)   # arm
        # rocker: shallow arc (two segments)
        p.add("box", "wood_dark", tr(dx, 0.22, 0.12), (0.05, 0.42, 0.04), rot=(0.22, 0, rot), bevel=-1)
        p.add("box", "wood_dark", tr(dx, -0.2, 0.12), (0.05, 0.42, 0.04), rot=(-0.22, 0, rot), bevel=-1)
    for i in range(3):
        p.add("box", "wood_light", tr(-0.12 + i * 0.12, -0.26, 0.86), (0.05, 0.03, 0.62), rot=(-0.18, 0, rot), bevel=-1)
    p.add("box", "wood", tr(0, -0.32, 1.25), (0.56, 0.06, 0.08), rot=(-0.18, 0, rot), bevel=-1)


def _trunk(p, x, y, z, sx, sy, sz, rot=0.0, m="leather"):
    p.add("box", m, (x, y, z + sz / 2), (sx, sy, sz), rot=(0, 0, rot))
    c, s = math.cos(rot), math.sin(rot)
    for f in (-0.3, 0.3):
        p.add("box", "iron", (x + f * sx * c, y + f * sx * s, z + sz / 2), (0.04, sy + 0.02, sz + 0.02), rot=(0, 0, rot), bevel=-1)
    p.add("box", "brass", (x - s * (sy / 2 + 0.01), y + c * (sy / 2 + 0.01), z + sz * 0.7), (0.08, 0.02, 0.06), rot=(0, 0, rot), bevel=-1)


def _luggage(p, x, y, z, rot=0.0):
    _trunk(p, x, y, z, 0.9, 0.5, 0.45, rot, "leather")
    _trunk(p, x + 0.05, y + 0.02, z + 0.45, 0.7, 0.4, 0.32, rot + 0.12, "ht_red_d")
    _trunk(p, x - 0.08, y - 0.02, z + 0.77, 0.5, 0.3, 0.2, rot - 0.1, "wood_light")
    p.add("cyl", "cream", (x + 0.55, y + 0.1, z + 0.18), (0.38, 0.38, 0.36), seg=8)       # hat box
    p.add("cyl", "ht_red", (x + 0.55, y + 0.1, z + 0.37), (0.4, 0.4, 0.04), seg=8)


def _chimney(p, rnd, x, y):
    base = roof_z(x, y) - 0.25
    top = ZR + 0.75
    lean = rnd.uniform(-0.03, 0.03)
    h = top - base
    p.add("box", "ht_brick", (x, y, base + h / 2), (0.62, 0.62, h), rot=(lean, 0, 0))
    for dz in (h - 0.55, h - 0.95):
        p.add("box", "ht_red_d", (x, y + lean * (dz - h / 2), base + dz), (0.67, 0.67, 0.08), rot=(lean, 0, 0), bevel=-1)
    p.add("box", "ht_stone", (x, y + lean * h / 2, top + 0.04), (0.78, 0.78, 0.12), rot=(lean, 0, 0))
    p.add("box", "charcoal", (x, y + lean * h / 2, top + 0.11), (0.38, 0.38, 0.04), rot=(lean, 0, 0), bevel=-1)


def _railing(p, along_x, fixed, s0, s1, z, posts=True, step=0.28):
    """Cream balustrade between s0 and s1: two rails, flat balusters, posts at the ends."""
    def at(s, zz):
        return (s, fixed, zz) if along_x else (fixed, s, zz)
    size = lambda l, a, b: (l, a, b) if along_x else (a, l, b)
    L = s1 - s0
    m = (s0 + s1) / 2
    p.add("box", "ht_trim", at(m, z + 0.95), size(L, 0.12, 0.08), bevel=-1)
    p.add("box", "ht_trim_d", at(m, z + 0.1), size(L, 0.08, 0.06), bevel=-1)
    n = max(1, int(L / step))
    for i in range(n):
        s = s0 + L * (i + 0.5) / n
        p.add("box", "ht_trim", at(s, z + 0.52), size(0.07, 0.035, 0.78), bevel=-1)
    if posts:
        for s in (s0, s1):
            p.add("box", "ht_trim", at(s, z + 0.52), size(0.14, 0.14, 1.05), bevel=-1)
            p.add("box", "ht_trim_d", at(s, z + 1.08), size(0.18, 0.18, 0.06), bevel=-1)


@asset(family="town", budget=12000)
def town_hotel2():
    rnd = random.Random(1882)
    p = Part("town_hotel2")
    ym = (YF + YB) / 2
    p.add("box", "wood_dark", (0, ym, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)        # floor
    p.add("box", "ht_stone", (0, ym, 0.12), (W + 0.3, YF - YB + 0.3, 0.24))              # footing
    # clapboard walls (hipped roof: every wall runs up to the cornice)
    _planks(p, rnd, True, YF, -HW, HW, FL - 0.3, WT, _holes("front"), 1)
    _planks(p, rnd, True, YB, -HW, HW, FL - 0.3, WT, _holes("back"), -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _planks(p, rnd, False, sgn * HW, YB, YF, FL - 0.3, WT, _holes(side), sgn)
    for x in (-HW - 0.02, HW + 0.02):  # corner boards
        for y in (YF + 0.02, YB - 0.02):
            p.add("box", "ht_trim", (x, y, (FL - 0.3 + WT) / 2), (0.2, 0.2, WT - FL + 0.3), bevel=-1)
    # belt course at the upper floor, frieze and crown cornice
    for y, l in ((YF + 0.03, W + 0.1), (YB - 0.03, W + 0.1)):
        p.add("box", "ht_trim", (0, y, BZ + 0.05), (l, 0.08, 0.2), bevel=-1)
        p.add("box", "ht_trim", (0, y, WT - 0.23), (l, 0.08, 0.42), bevel=-1)
        p.add("box", "ht_trim_d", (0, y + (0.1 if y > 0 else -0.1), WT + 0.02), (l + 0.5, 0.28, 0.16), bevel=-1)
    for x in (-HW - 0.03, HW + 0.03):
        p.add("box", "ht_trim", (x, ym, BZ + 0.05), (0.08, YF - YB + 0.1, 0.2), bevel=-1)
        p.add("box", "ht_trim", (x, ym, WT - 0.23), (0.08, YF - YB + 0.1, 0.42), bevel=-1)
        p.add("box", "ht_trim_d", (x + (0.1 if x > 0 else -0.1), ym, WT + 0.02), (0.28, YF - YB + 0.5, 0.16), bevel=-1)
    for x in (-HW, HW):  # urn finials on the front corners
        p.add("lathe", "ht_trim", (x, YF + 0.02, WT + 0.1), (1, 1, 1), seg=8,
              profile=[(0.0, 0.0), (0.14, 0.0), (0.14, 0.06), (0.08, 0.1), (0.13, 0.24), (0.08, 0.36), (0.1, 0.4), (0.0, 0.5)])
    # hipped shingle roof: courses as stepped slabs, hips and ridge capped
    n = 6
    for k in range(n):
        f0, f1 = max(0.0, k / n - 0.03), (k + 1) / n
        mats = ("ht_roof", "ht_roof_l", "ht_roof", "ht_roof_d")
        mf = mats[k % 4]
        zz = lambda f: Z0 + RISE * f
        hx = lambda f: XE - (XE - RH) * f
        for sy in (1, -1):  # front and back faces
            ye = lambda f: YC + sy * RUN * (1 - f)
            _quad(p, mf, (-hx(f0), ye(f0), zz(f0)), (hx(f0), ye(f0), zz(f0)), (hx(f1), ye(f1), zz(f1)), (-hx(f1), ye(f1), zz(f1)),
                  0.1, out=(0, sy, 1), lift=(0.05, 0.05, 0, 0))
        for sx in (1, -1):  # hip ends
            xe = lambda f: sx * (XE - RUN * f)
            hy = lambda f: RUN * (1 - f)
            _quad(p, mats[(k + 1) % 4], (xe(f0), YC - hy(f0), zz(f0)), (xe(f0), YC + hy(f0), zz(f0)),
                  (xe(f1), YC + hy(f1) + 0.001, zz(f1)), (xe(f1), YC - hy(f1) - 0.001, zz(f1)),
                  0.1, out=(sx, 0, 1), lift=(0.05, 0.05, 0, 0))
    for sx in (1, -1):
        for sy in (1, -1):
            _beam(p, "ht_roof_d", (sx * (XE + 0.04), YC + sy * (RUN + 0.04), Z0 + 0.06), (sx * RH, YC, ZR + 0.08), 0.16, 0.12)
    _beam(p, "ht_roof_d", (-RH - 0.05, YC, ZR + 0.08), (RH + 0.05, YC, ZR + 0.08), 0.2, 0.14)
    for x, y in ((2.3, 0.9), (-2.0, -2.3)):  # two brick chimneys (stoves of the lobby and the rooms)
        _chimney(p, rnd, x, y)
    # door: trims, lit transom, a little pediment
    x0, x1, top = DOOR
    p.add("box", "ht_trim", (0, YF + 0.04, top + 0.42), (x1 - x0 + 0.5, 0.1, 0.16), bevel=-1)
    p.add("box", "ht_trim_d", (0, YF + 0.08, top + 0.56), (x1 - x0 + 0.66, 0.18, 0.1), bevel=-1)
    p.add("box", "lamp_glow", (0, YF - 0.05, top + 0.2), (x1 - x0, 0.04, 0.3), bevel=-1)      # transom
    p.add("box", "ht_trim", (0, YF + 0.03, top + 0.04), (x1 - x0 + 0.1, 0.08, 0.08), bevel=-1)
    for xx in (x0 - 0.09, x1 + 0.09):
        p.add("box", "ht_trim", (xx, YF + 0.04, (FL + top + 0.5) / 2), (0.16, 0.1, top + 0.5 - FL), bevel=-1)
    p.add("box", "ht_trim", (0, YF + 0.04, top + 0.36), (0.06, 0.1, 0.32), bevel=-1)
    for wnd in WINDOWS:
        _frame(p, rnd, *wnd)
    # porch: deck boards, skirting, steps
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (PW - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -PW / 2
    while x < PW / 2 - 0.05:
        bw = min(rnd.uniform(0.26, 0.32), PW / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "ht_trim_d", (0, YP - 0.02, FL / 2 - 0.02), (PW, 0.06, FL - 0.04), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "ht_trim_d", (sgn * (PW / 2 - 0.02), (YF + YP) / 2, FL / 2 - 0.02), (0.06, YP - YF, FL - 0.04), bevel=-1)
    sw2 = 2.0
    for k in range(STEPS):
        h = FL * (k + 1) / (STEPS + 1)
        d = STEP_D * (STEPS - k)
        p.add("box", "wood_dark", (0, YP + d / 2, h / 2), (sw2, d, h), bevel=-1)
        p.add("box", "wood_light", (0, YP + d - 0.17, h - 0.025), (sw2 + 0.04, 0.34, 0.05), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "ht_trim", (sgn * (sw2 / 2 + 0.05), YP + STEP_D * STEPS / 2, FL / 2), (0.1, STEP_D * STEPS, FL), bevel=-1)
    # porch posts with knee braces carrying the balcony
    py, ptop = YP - 0.15, BZ - 0.3
    for px in POSTS:
        lean = rnd.uniform(-0.012, 0.012)
        p.add("box", "ht_trim", (px, py, (FL + ptop) / 2), (0.2, 0.2, ptop - FL), rot=(0, lean, 0))
        p.add("box", "wood_dark", (px, py, FL + 0.12), (0.26, 0.26, 0.24), bevel=-1)
        p.add("box", "ht_trim_d", (px, py, ptop - 0.05), (0.26, 0.26, 0.1), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.4) < PW / 2:
                _beam(p, "ht_trim_d", (px + d * 0.08, py, ptop - 0.55), (px + d * 0.5, py, ptop - 0.04), 0.08, 0.09)
        _beam(p, "ht_trim_d", (px, py - 0.08, ptop - 0.55), (px, py - 0.48, ptop - 0.04), 0.08, 0.09)
    # balcony: beam, deck (porch ceiling), balustrade with rail posts over the porch posts, bunting
    p.add("box", "ht_trim", (0, py, BZ - 0.17), (PW + 0.1, 0.24, 0.3), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "ht_trim", (sgn * (PW / 2 - 0.05), (YF + py) / 2, BZ - 0.17), (0.18, py - YF, 0.3), bevel=-1)
    p.add("box", "wood", (0, (YF + YP) / 2 + 0.02, BZ - 0.05), (PW, YP - YF + 0.04, 0.1), bevel=-1)
    p.add("box", "wood_light", (0, (YF + YP) / 2 + 0.02, BZ + 0.02), (PW - 0.06, YP - YF, 0.04), bevel=-1)
    p.add("box", "ht_trim_d", (0, YP + 0.02, BZ - 0.06), (PW + 0.04, 0.06, 0.12), bevel=-1)
    ry = YP - 0.06
    for a, b in zip(POSTS, POSTS[1:]):
        _railing(p, True, ry, a, b, BZ, posts=False)
    for px in POSTS:
        p.add("box", "ht_trim", (px, ry, BZ + 0.55), (0.16, 0.16, 1.1), bevel=-1)
        p.add("box", "ht_trim_d", (px, ry, BZ + 1.12), (0.2, 0.2, 0.06), bevel=-1)
        p.add("cyl", "ht_trim", (px, ry, BZ + 1.22), (0.12, 0.12, 0.14), seg=6)
    for sgn in (-1, 1):
        _railing(p, False, sgn * (PW / 2 - 0.06), YF + 0.08, ry - 0.08, BZ, posts=False)
    for a, b in ((POSTS[0], POSTS[1]), (POSTS[1], POSTS[2]), (POSTS[3], POSTS[4]), (POSTS[4], POSTS[5])):
        _swag(p, a + 0.12, b - 0.12, py + 0.13, BZ - 0.33, 0.42)              # under the balcony
        _swag(p, a + 0.1, b - 0.1, ry + 0.05, BZ + 0.9, 0.3, 0.03)            # over the balustrade
    # side balconies on the upper floor, a narrow outside stair down the -x side
    for sgn in (-1, 1):
        bx = sgn * (HW + SB / 2)
        y0, y1 = SIDE_BAL
        p.add("box", "wood", (bx, (y0 + y1) / 2, BZ - 0.05), (SB, y1 - y0, 0.1), bevel=-1)
        p.add("box", "ht_trim", (bx + sgn * (SB / 2 - 0.03), (y0 + y1) / 2, BZ - 0.15), (0.08, y1 - y0, 0.22), bevel=-1)
        _railing(p, False, sgn * (HW + SB - 0.07), y0, y1, BZ, step=0.26)
        _railing(p, True, y0, sgn * HW, sgn * (HW + SB), BZ, posts=False)
        if sgn > 0:
            _railing(p, True, y1, sgn * HW, sgn * (HW + SB), BZ, posts=False)
        for y in (y0 + 0.2, y1 - 0.2):
            _beam(p, "ht_trim_d", (sgn * HW, y, BZ - 1.0), (sgn * (HW + SB - 0.05), y, BZ - 0.1), 0.09, 0.09)
    sx = -(HW + SB / 2)
    nst = 15
    y_top, y_bot = SIDE_BAL[1], YF - 0.15
    for i in range(nst):
        t = (i + 0.5) / nst
        p.add("box", "wood_light", (sx, y_bot + (y_top - y_bot) * t, BZ * t), (SB - 0.05, (y_bot - y_top) / nst + 0.04, 0.05), bevel=-1)
    for dx in (-SB / 2 + 0.03, SB / 2 - 0.03):
        _beam(p, "wood_dark", (sx + dx, y_bot + 0.1, 0.05), (sx + dx, y_top, BZ - 0.05), 0.05, 0.2)
    _beam(p, "ht_trim", (sx - SB / 2 + 0.03, y_bot + 0.05, 0.95), (sx - SB / 2 + 0.03, y_top, BZ + 0.95), 0.06, 0.06)
    _beam(p, "ht_trim", (sx - SB / 2 + 0.03, y_bot + 0.05, 0.0), (sx - SB / 2 + 0.03, y_bot + 0.05, 1.0), 0.08, 0.08)
    # big arched sign on the cornice: cream frame, red board, cream text panel, gold star and scrolls
    cx, cz, sw, sh = SIGN
    lean = 0.025
    bw2, bz0, bz1, arch = 1.95, 6.0, 7.2, 0.6
    def board(hw2, z0, z1, ar):
        pts = [(-hw2, z0), (hw2, z0), (hw2, z1)]
        pts += [(hw2 * 0.72, z1 + 0.06), (hw2 * 0.6, z1 + 0.16)]  # scrolled shoulder
        for i in range(1, 8):
            a = math.pi * i / 8
            pts.append((hw2 * 0.58 * math.cos(a), z1 + 0.16 + ar * math.sin(a)))
        pts += [(-hw2 * 0.6, z1 + 0.16), (-hw2 * 0.72, z1 + 0.06), (-hw2, z1)]
        return [(x, z - cz) for x, z in pts]
    p.add("prism", "ht_trim", (cx, SIGN_Y - 0.12, cz), (1, 0.1, 1), rot=(0, lean, 0), profile=board(bw2, bz0, bz1, arch))
    p.add("prism", "ht_sign", (cx, SIGN_Y - 0.06, cz), (1, 0.06, 1), rot=(0, lean, 0), profile=board(bw2 - 0.1, bz0 + 0.1, bz1 - 0.06, arch - 0.06))
    p.add("box", "ht_trim_d", (cx, SIGN_Y - 0.02, cz), (sw + 0.12, 0.03, sh + 0.12), rot=(0, lean, 0), bevel=-1)
    p.add("box", "ht_panel", (cx, SIGN_Y, cz), (sw, 0.03, sh), rot=(0, lean, 0), bevel=-1)
    _star(p, cx - 0.03, SIGN_Y - 0.02, bz1 + 0.16 + arch + 0.18, 0.34, depth=0.1)
    _star(p, cx - 0.01, SIGN_Y - 0.03, bz1 + 0.34, 0.16, depth=0.06)
    for sgn in (-1, 1):
        p.add("cyl", "gold", (sgn * (bw2 - 0.25), SIGN_Y - 0.03, bz1 + 0.14), (0.16, 0.06, 0.16), seg=8, rot=(math.pi / 2, 0, 0))
        p.add("box", "ht_trim", (sgn * (bw2 - 0.3), SIGN_Y - 0.25, (WT + bz0) / 2 + 0.05), (0.16, 0.3, bz0 - WT + 0.3), bevel=-1)
    # lanterns by the door, dressing on the porch and the ground
    _lantern(p, 1.0, YF + 0.16, FL + 2.05, bracket=0.16)
    _lantern(p, -1.0, YF + 0.16, FL + 2.05, bracket=0.16)
    _bench(p, 2.25, YF + 0.32, FL, 1.3)
    _barrel_flowers(p, rnd, 3.25, YF + 0.38, FL)
    _barrel_flowers(p, rnd, 1.3, YF + 0.36, FL)
    _barrel_flowers(p, rnd, -1.3, YF + 0.36, FL)
    _rocker(p, 1.75, 3.0, FL, 0.35)
    _rocker(p, -2.05, 3.0, FL, -0.3)
    _luggage(p, -3.0, YF + 0.36, FL, 0.08)
    _barrel_flowers(p, rnd, 1.45, YP + 0.42, 0.0)
    _barrel_flowers(p, rnd, -1.45, YP + 0.42, 0.0)
    ob = p.build()
    convert_refs.STYLE["town_hotel2"] = {}
    convert_refs.stylize(ob, "town_hotel2")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, TOP)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 2,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -(YP + STEP_D * STEPS), "porch_y": FL, "ramp_in": True, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_HOTEL", "center": g((SIGN[0], SIGN_Y + 0.02, SIGN[1])), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1],
                 "text_y": -0.06},
    }
    with open(os.path.join(OUT, "town_hotel2.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ lobby props
_kit = lambda f: asset(f, family="building_kit")


@_kit
def hotel_reception_desk():
    """Reception counter 2.4 x 0.7 m, 1.1 m high, panelled front (+Y, guests' side), brass bell, open
    register and two lit desk lamps; a shelf on the clerk's side. Origin: floor, centre."""
    p = Part("hotel_reception_desk")
    L, D, H = 2.4, 0.7, 1.05
    p.add("box", "wood", (0, 0, H / 2), (L, D, H))
    p.add("box", "wood_dark", (0, 0.03, H + 0.03), (L + 0.12, D + 0.14, 0.06))
    p.add("box", "wood_dark", (0, D / 2 + 0.01, 0.06), (L + 0.04, 0.06, 0.12))
    for i in range(4):
        x = -L / 2 + L * (i + 0.5) / 4
        p.add("box", "wood_light", (x, D / 2 + 0.01, H * 0.52), (L / 4 - 0.16, 0.03, H * 0.62))
        p.add("box", "wood_dark", (x, D / 2 + 0.03, H * 0.52), (L / 4 - 0.3, 0.02, H * 0.42))
    for x in (-L / 2 + 0.01, L / 2 - 0.01):
        p.add("box", "wood_dark", (x, 0.02, H / 2), (0.08, D + 0.06, H))
    p.add("box", "wood_light", (0, -D / 2 + 0.02, 0.55), (L - 0.2, 0.04, 0.03))  # clerk's shelf edge
    p.add("box", "paper", (-0.25, -0.02, H + 0.08), (0.34, 0.26, 0.02), rot=(0, 0.06, 0.1))   # register
    p.add("box", "paper", (0.08, -0.0, H + 0.08), (0.34, 0.26, 0.02), rot=(0, -0.06, 0.1))
    p.add("box", "cloth_red", (-0.08, -0.01, H + 0.065), (0.72, 0.3, 0.02), rot=(0, 0, 0.1))
    p.add("cyl", "brass", (0.55, 0.15, H + 0.075), (0.16, 0.16, 0.03), seg=8)
    p.add("sphere", "brass", (0.55, 0.15, H + 0.12), (0.12, 0.12, 0.1), sub=1)
    p.add("cyl", "iron", (0.4, -0.05, H + 0.08), (0.05, 0.05, 0.04), seg=6)       # ink pot
    p.add("box", "cream", (0.43, -0.07, H + 0.14), (0.01, 0.01, 0.16), rot=(0.3, 0, 0), bevel=-1)  # quill
    for x in (-L / 2 + 0.25, L / 2 - 0.25):  # desk lamps
        p.add("cyl", "brass", (x, -0.05, H + 0.08), (0.18, 0.18, 0.04), seg=8)
        p.add("cyl", "brass", (x, -0.05, H + 0.25), (0.04, 0.04, 0.32), seg=6)
        p.add("cone", "lamp_glow", (x, -0.05, H + 0.46), (0.34, 0.34, 0.2), seg=8, taper=1.0)
        p.add("cyl", "lamp_glow", (x, -0.05, H + 0.4), (0.14, 0.14, 0.12), seg=6)
    p.build()


@_kit
def hotel_key_board():
    """Pigeonhole key board for the back wall: 1.6 m wide, 0.95 m high, mounted 1.25 m up (back at
    y = 0, origin on the floor below it), a brass key on a red tag under most cubbies, a crest on top."""
    p = Part("hotel_key_board")
    Wd, Hh, z0 = 1.6, 0.95, 1.25
    p.add("box", "wood_dark", (0, 0.02, z0 + Hh / 2), (Wd + 0.1, 0.04, Hh + 0.1))
    cols, rows = 8, 3
    for i in range(rows + 1):
        p.add("box", "wood", (0, 0.11, z0 + Hh * i / rows), (Wd, 0.18, 0.04))
    for j in range(cols + 1):
        p.add("box", "wood", (-Wd / 2 + Wd * j / cols, 0.11, z0 + Hh / 2), (0.04, 0.18, Hh))
    for i in range(rows):
        for j in range(cols):
            if (i * 3 + j) % 5 == 2:
                continue  # rooms taken: no key
            x = -Wd / 2 + Wd * (j + 0.5) / cols
            z = z0 + Hh * i / rows + 0.04
            p.add("box", "paper", (x, 0.07, z + 0.12), (0.12, 0.08, 0.08), bevel=-1)     # letters in the cubby
            p.add("box", "brass", (x, 0.205, z - 0.06), (0.025, 0.01, 0.09), bevel=-1)
            p.add("box", "cloth_red", (x, 0.205, z - 0.13), (0.06, 0.01, 0.06), bevel=-1)
    p.add("prism", "wood", (0, 0.06, z0 + Hh + 0.05), (1, 0.08, 1),
          profile=[(-0.5, 0.0), (0.5, 0.0), (0.42, 0.12), (0.0, 0.24), (-0.42, 0.12)])
    _star(p, 0.0, 0.11, z0 + Hh + 0.16, 0.08)
    p.build()


@_kit
def hotel_chandelier():
    """Brass ring chandelier with six candles. Origin: the ceiling hook (top); hangs 1.0 m."""
    p = Part("hotel_chandelier")
    p.add("cyl", "brass", (0, 0, -0.03), (0.16, 0.16, 0.06), seg=8)
    for k in range(5):  # chain links
        p.add("box", "brass", (0, 0, -0.1 - k * 0.08), (0.03 if k % 2 else 0.01, 0.01 if k % 2 else 0.03, 0.08), bevel=-1)
    p.add("lathe", "brass", (0, 0, -0.9), (1, 1, 1), seg=8,
          profile=[(0.0, 0.0), (0.08, 0.02), (0.14, 0.12), (0.06, 0.22), (0.04, 0.48), (0.0, 0.5)])
    r = 0.5
    n = 6
    for k in range(n):  # ring as a polygon of short bars
        a0, a1 = k * math.tau / n, (k + 1) * math.tau / n
        _beam(p, "brass", (r * math.cos(a0), r * math.sin(a0), -0.72), (r * math.cos(a1), r * math.sin(a1), -0.72), 0.05, 0.05)
    for k in range(n):
        a = (k + 0.5) * math.tau / n
        cx, cy = r * math.cos(a) * 0.87, r * math.sin(a) * 0.87
        _beam(p, "brass", (0, 0, -0.78), (cx, cy, -0.72), 0.03, 0.03)
        p.add("cyl", "brass", (cx, cy, -0.69), (0.12, 0.12, 0.03), seg=6)
        p.add("cyl", "cream", (cx, cy, -0.6), (0.05, 0.05, 0.16), seg=6)
        p.add("cone", "lamp_glow", (cx, cy, -0.47), (0.06, 0.06, 0.1), seg=4)
    p.build()


@_kit
def hotel_sofa():
    """Red velvet sofa, 1.9 m long, seat at 0.45 m; front +Y. Origin: floor, centre."""
    p = Part("hotel_sofa")
    L = 1.9
    p.add("box", "wood_dark", (0, 0, 0.2), (L, 0.8, 0.14))
    for x in (-L / 2 + 0.08, L / 2 - 0.08):
        for y in (-0.32, 0.32):
            p.add("cyl", "wood_dark", (x, y, 0.07), (0.07, 0.07, 0.14), seg=6, taper=0.7)
    for i in range(2):
        p.add("box", "ht_velvet", (-L / 4 + i * L / 2 - (0.01 if i else -0.01), 0.08, 0.36), (L / 2 - 0.14, 0.62, 0.18))
    p.add("box", "ht_velvet_d", (0, -0.31, 0.66), (L - 0.2, 0.2, 0.72))
    p.add("box", "wood_dark", (0, -0.34, 1.03), (L - 0.1, 0.16, 0.06))
    p.add("prism", "wood_dark", (0, -0.36, 1.05), (1, 0.06, 1), profile=[(-0.35, 0.0), (0.35, 0.0), (0.0, 0.14)])
    for sgn in (-1, 1):
        p.add("box", "ht_velvet_d", (sgn * (L / 2 - 0.1), 0.0, 0.46), (0.2, 0.78, 0.38))
        p.add("cyl", "ht_velvet", (sgn * (L / 2 - 0.1), 0.02, 0.66), (0.24, 0.24, 0.78), seg=8, rot=(math.pi / 2, 0, 0))
    for x in (-0.45, 0.0, 0.45):  # buttons
        p.add("box", "ht_velvet_d", (x, -0.2, 0.8), (0.05, 0.02, 0.05), bevel=-1)
    p.add("box", "ht_trim", (0.55, 0.0, 0.5), (0.3, 0.12, 0.28), rot=(-0.35, 0, 0.2))  # cushion
    p.build()


@_kit
def hotel_armchair():
    """Red velvet wing armchair, 0.85 m wide; front +Y. Origin: floor, centre."""
    p = Part("hotel_armchair")
    p.add("box", "wood_dark", (0, 0, 0.2), (0.82, 0.78, 0.14))
    for x in (-0.34, 0.34):
        for y in (-0.3, 0.3):
            p.add("cyl", "wood_dark", (x, y, 0.07), (0.07, 0.07, 0.14), seg=6, taper=0.7)
    p.add("box", "ht_velvet", (0, 0.08, 0.36), (0.56, 0.6, 0.18))
    p.add("box", "ht_velvet_d", (0, -0.3, 0.72), (0.74, 0.2, 0.86), rot=(-0.08, 0, 0))
    for sgn in (-1, 1):
        p.add("box", "ht_velvet_d", (sgn * 0.33, 0.0, 0.46), (0.16, 0.76, 0.38))
        p.add("cyl", "ht_velvet", (sgn * 0.33, 0.02, 0.66), (0.2, 0.2, 0.76), seg=8, rot=(math.pi / 2, 0, 0))
        p.add("box", "ht_velvet_d", (sgn * 0.36, -0.24, 0.95), (0.1, 0.28, 0.4), rot=(0, 0, sgn * 0.15))  # wing
    p.add("box", "wood_dark", (0, -0.34, 1.16), (0.6, 0.1, 0.06))
    p.build()


@_kit
def hotel_rug():
    """Red lobby rug 3.0 x 2.0 m with a cream border, an inner line, a gold medallion and fringes."""
    p = Part("hotel_rug")
    p.add("box", "ht_trim", (0, 0, 0.006), (3.0, 2.0, 0.012), bevel=-1)
    p.add("box", "ht_velvet", (0, 0, 0.009), (2.8, 1.8, 0.012), bevel=-1)
    p.add("box", "ht_trim", (0, 0, 0.011), (2.4, 1.4, 0.012), bevel=-1)
    p.add("box", "ht_velvet", (0, 0, 0.013), (2.3, 1.3, 0.012), bevel=-1)
    p.add("box", "gold", (0, 0, 0.015), (0.55, 0.55, 0.012), rot=(0, 0, math.pi / 4), bevel=-1)
    p.add("box", "ht_velvet_d", (0, 0, 0.017), (0.3, 0.3, 0.012), rot=(0, 0, math.pi / 4), bevel=-1)
    for sgn in (-1, 1):
        for i in range(9):
            p.add("box", "cream", (sgn * 1.54, -0.9 + i * 0.225, 0.004), (0.08, 0.04, 0.008), bevel=-1)
    p.build()


@_kit
def hotel_plant():
    """Potted parlour palm, about 1.3 m high. Origin: floor, centre."""
    p = Part("hotel_plant")
    p.add("lathe", "ht_pot", (0, 0, 0), (1, 1, 1), seg=8,
          profile=[(0.0, 0.0), (0.16, 0.0), (0.2, 0.08), (0.23, 0.38), (0.26, 0.42), (0.2, 0.42), (0.0, 0.4)])
    p.add("cyl", "wood_dark", (0, 0, 0.41), (0.4, 0.4, 0.02), seg=8)
    p.add("cyl", "wood", (0, 0, 0.6), (0.04, 0.04, 0.4), seg=5)
    for k in range(7):
        a = k * math.tau / 7
        tilt = 0.55 + 0.25 * (k % 3) / 2
        ln = 0.65 - 0.06 * (k % 2)
        dx, dy = math.cos(a), math.sin(a)
        base = Vector((0, 0, 0.75))
        mid = base + Vector((dx * ln * 0.5 * math.sin(tilt), dy * ln * 0.5 * math.sin(tilt), ln * 0.5 * math.cos(tilt)))
        tip = mid + Vector((dx * ln * 0.6, dy * ln * 0.6, -0.12))
        _beam(p, "leaf", base, mid, 0.16, 0.02)
        _beam(p, "leaf", mid, tip, 0.12, 0.02)
    p.build()


@_kit
def hotel_lamp_table():
    """Round side table with a lit oil lamp, 0.5 m across. Origin: floor, centre."""
    p = Part("hotel_lamp_table")
    p.add("cyl", "wood_dark", (0, 0, 0.66), (0.5, 0.5, 0.04), seg=10)
    p.add("cyl", "wood", (0, 0, 0.34), (0.07, 0.07, 0.62), seg=6)
    for k in range(3):
        a = k * math.tau / 3
        _beam(p, "wood", (0, 0, 0.12), (0.22 * math.cos(a), 0.22 * math.sin(a), 0.0), 0.05, 0.05)
    p.add("cyl", "ht_trim", (0, 0, 0.685), (0.48, 0.48, 0.01), seg=10)   # doily
    p.add("lathe", "brass", (0, 0, 0.69), (1, 1, 1), seg=8, profile=[(0.0, 0.0), (0.08, 0.0), (0.06, 0.06), (0.1, 0.14), (0.04, 0.2), (0.0, 0.2)])
    p.add("lathe", "lamp_glow", (0, 0, 0.89), (1, 1, 1), seg=8, profile=[(0.0, 0.0), (0.06, 0.0), (0.09, 0.1), (0.05, 0.22), (0.0, 0.22)])
    p.build()


@_kit
def hotel_coffee_table():
    """Low oval table 1.0 x 0.55 m with a tea tray. Origin: floor, centre; long side along x."""
    p = Part("hotel_coffee_table")
    p.add("cyl", "wood_dark", (0, 0, 0.42), (1.0, 0.55, 0.05), seg=10)
    for sx in (-0.38, 0.38):
        for sy in (-0.16, 0.16):
            p.add("cyl", "wood", (sx, sy, 0.2), (0.06, 0.06, 0.4), seg=6, taper=0.7)
    p.add("box", "brass", (0.1, 0.0, 0.455), (0.4, 0.28, 0.02))
    p.add("lathe", "ceramic", (0.05, 0.0, 0.465), (1, 1, 1), seg=8, profile=[(0.0, 0.0), (0.06, 0.0), (0.08, 0.06), (0.04, 0.12), (0.0, 0.13)])
    p.add("cyl", "ceramic", (0.22, 0.06, 0.49), (0.07, 0.07, 0.05), seg=6)
    p.add("box", "paper", (-0.3, 0.05, 0.455), (0.22, 0.16, 0.02), rot=(0, 0, 0.3))
    p.build()


@_kit
def hotel_luggage():
    """Guests' luggage: trunk, suitcase, satchel and a hat box. Origin: floor, centre."""
    p = Part("hotel_luggage")
    _luggage(p, -0.2, 0.0, 0.0, 0.05)
    p.build()


@_kit
def hotel_bed():
    """Double bed 1.2 x 2.0 m (headboard at -Y), red blanket, cream pillows, a chest at its foot."""
    p = Part("hotel_bed")
    p.add("box", "wood", (0, 0, 0.3), (1.2, 2.0, 0.2))
    for y, h in ((-1.0, 1.25), (1.0, 0.7)):
        p.add("box", "wood_dark", (0, y, h / 2), (1.26, 0.08, h))
        p.add("box", "wood_light", (0, y, h - 0.05), (1.32, 0.12, 0.08))
    p.add("prism", "wood_dark", (0, -1.0, 1.2), (1, 0.06, 1), profile=[(-0.5, 0.0), (0.5, 0.0), (0.0, 0.2)])
    for x in (-0.6, 0.6):
        for y in (-1.0, 1.0):
            p.add("cyl", "wood_light", (x, y, (1.35 if y < 0 else 0.8) / 2), (0.08, 0.08, 1.35 if y < 0 else 0.8), seg=6)
    p.add("box", "white", (0, 0, 0.47), (1.12, 1.9, 0.16))
    p.add("box", "ht_velvet", (0, 0.25, 0.57), (1.18, 1.35, 0.06))
    p.add("box", "ht_trim", (0, -0.38, 0.6), (1.2, 0.18, 0.03))
    for x in (-0.28, 0.28):
        p.add("box", "cream", (x, -0.72, 0.62), (0.44, 0.28, 0.14), rot=(0.2, 0, 0))
    p.build()
