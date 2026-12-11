"""The stable (owner's concept sheet "ECURIE", 2026-12-11), on the old shed lot behind the street.

Gabled plank barn with a central aisle front to back and three boxes on each side; a front gable
with the sign board (Label3D, key SIGN_STABLE) under a horseshoe, a lean-to porch on braced posts,
half-door openings on the front boxes, a gated opening at the back of the aisle, a roof vent,
lanterns, a wagon wheel, a barrel, a crate, hay bales and a fence. Finished with the town style pass.
Writes assets/models/town_stable.json. Front = Blender +Y (Godot -Z); seen from the street the
viewer's left is +x (no mirror). Origin: ground, middle of the width.
"""
import json, math, os, random, sys
import bpy
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "st_wood": "7A4A30", "st_wood_d": "653C26", "st_wood_l": "8C5838",  # plank walls
    "st_trim": "A47A50", "st_trim_d": "86603C",                          # posts, frames
    "st_roof": "6A4630", "st_roof_l": "7C5538", "st_sign": "D2B886",
})

W = 8.4
HW = W / 2
YF, YB = 3.4, -4.4
FL = 0.1
EAVE, RIDGE = 3.4, 5.7
YP = 5.2          # porch roof front edge
AISLE = 1.1       # half width of the aisle doorway
DOOR_TOP = 2.85
# openings: (side, along, z centre, width, height, glass)
OPENINGS = [("front", 2.75, 1.85, 1.5, 0.95, False), ("front", -2.75, 1.85, 1.5, 0.95, False),
            ("back", 0.0, 1.45, 2.2, 2.7, False),
            ("back", 2.75, 2.1, 0.9, 0.6, True), ("back", -2.75, 2.1, 0.9, 0.6, True),
            ("left", 1.6, 2.2, 0.8, 0.55, True), ("right", 1.6, 2.2, 0.8, 0.55, True)]
SIGN = (0.0, 4.25, 2.6, 0.95)


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h, _ in OPENINGS if s == side]
    if side == "front":
        hs.append((-AISLE, AISLE, FL - 0.1, DOOR_TOP))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None):
    """Horizontal planks; span(zc) -> (s0, s1) clips each row (gables)."""
    z = z0
    while z < z1 - 0.03:
        h = min(rnd.uniform(0.24, 0.3), z1 - z)
        a0, a1 = span(z + h / 2) if span else (s0, s1)
        segs, s = [], a0
        for h0, h1, hz0, hz1 in sorted(holes):
            if hz0 < z + h and z < hz1:
                if h0 > s:
                    segs.append((s, h0))
                s = max(s, h1)
        segs.append((s, a1))
        for a, b in segs:
            if b - a < 0.05:
                continue
            d = 0.09 + rnd.uniform(-0.015, 0.012)
            c = fixed - out * d / 2
            m = rnd.choice(["st_wood", "st_wood", "st_wood_d", "st_wood_l"])
            if along_x:
                p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
            else:
                p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)
        z += h


def _frame(p, side, a, zc, w, h):
    y = YF + 0.03 if side == "front" else YB - 0.03
    if side in ("front", "back"):
        put = lambda u, z, sx, sz, d=0.07, m="st_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="st_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.06, w + 0.28, 0.12)
    put(0, zc - h / 2 - 0.05, w + 0.3, 0.1, 0.12, "st_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.2)


def _half_door(p, x, y, w, z0, h):
    """Dutch box door (lower leaf) with a Z brace, seen in the front box openings."""
    for i in range(4):
        p.add("box", "st_trim_d" if i % 2 else "st_trim", (x - w / 2 + w / 8 + i * w / 4, y, z0 + h / 2), (w / 4 - 0.02, 0.05, h), bevel=-1)
    for dz in (0.12, h - 0.12):
        p.add("box", "st_wood_d", (x, y + 0.04, z0 + dz), (w, 0.04, 0.1), bevel=-1)
    p.add("box", "st_wood_d", (x, y + 0.04, z0 + h / 2), (math.hypot(w, h - 0.24) - 0.05, 0.04, 0.1),
          rot=(0, -math.atan2(h - 0.24, w), 0), bevel=-1)


def _lantern(p, x, y, z):
    p.add("box", "iron", (x, y - 0.1, z + 0.22), (0.05, 0.2, 0.05), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.22), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))


def _horseshoe(p, x, y, z, r=0.32, mat="iron"):
    for k in range(7):
        a = math.pi * (0.1 + 0.8 * k / 6) + math.pi
        p.add("box", mat, (x + r * math.cos(a), y, z - r * math.sin(a)), (0.16, 0.06, 0.1), rot=(0, a + math.pi / 2, 0), bevel=-1)


def _bale(p, x, y, z, rot=0.0):
    p.add("box", "hay", (x, y, z + 0.23), (1.0, 0.5, 0.46), rot=(0, 0, rot))
    for dx in (-0.25, 0.25):
        c, s = math.cos(rot), math.sin(rot)
        p.add("box", "dry", (x + c * dx, y + s * dx, z + 0.23), (0.03, 0.52, 0.48), rot=(0, 0, rot), bevel=-1)


@asset(family="town", budget=9000)
def town_stable():
    rnd = random.Random(1885)
    p = Part("town_stable")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    gable = lambda z: (-HW * max(0.0, (RIDGE - z) / (RIDGE - EAVE)), HW * max(0.0, (RIDGE - z) / (RIDGE - EAVE)))
    _planks(p, rnd, True, YF, -HW, HW, 0.0, EAVE, _holes("front"), 1)
    _planks(p, rnd, True, YF, -HW, HW, EAVE, RIDGE - 0.15, [], 1, span=gable)
    _planks(p, rnd, True, YB, -HW, HW, 0.0, EAVE, _holes("back"), -1)
    _planks(p, rnd, True, YB, -HW, HW, EAVE, RIDGE - 0.15, [], -1, span=gable)
    _planks(p, rnd, False, HW, YB, YF, 0.0, EAVE, _holes("left"), 1)
    _planks(p, rnd, False, -HW, YB, YF, 0.0, EAVE, _holes("right"), -1)
    for x in (-HW - 0.04, HW + 0.04):  # corner posts
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "st_trim", (x, y, EAVE / 2), (0.18, 0.18, EAVE))
    for y in (YF + 0.05, YB - 0.05):  # tie beam at the eaves
        p.add("box", "st_trim_d", (0, y, EAVE), (W + 0.2, 0.14, 0.18), bevel=-1)
    # aisle doorway posts and lintel with braces
    for x in (-AISLE - 0.1, AISLE + 0.1):
        p.add("box", "st_trim", (x, YF + 0.05, DOOR_TOP / 2), (0.2, 0.2, DOOR_TOP))
        p.add("box", "st_trim_d", (x - math.copysign(0.25, x), YF + 0.08, DOOR_TOP - 0.25), (0.08, 0.08, 0.7),
              rot=(0, math.copysign(0.785, x), 0), bevel=-1)
    p.add("box", "st_trim", (0, YF + 0.05, DOOR_TOP + 0.1), (2 * AISLE + 0.6, 0.2, 0.2))
    for s, a, z, w, h, glass in OPENINGS:
        _frame(p, s, a, z, w, h)
        if s == "front":
            _half_door(p, a, YF + 0.02, w, FL, z - h / 2 - FL)
    # back gate across the aisle opening (outside): rails on two posts
    for x in (-1.15, 1.15):
        p.add("box", "st_trim", (x, YB - 0.25, 0.75), (0.14, 0.14, 1.5))
    for z in (0.45, 0.88, 1.32):
        p.add("box", "st_trim_d", (0, YB - 0.25, z), (2.4, 0.07, 0.12), bevel=-1)
    p.add("box", "st_trim_d", (0, YB - 0.22, 0.82), (2.5, 0.06, 0.1), rot=(0, 0.3, 0), bevel=-1)
    # gable roof: boards down each slope, bargeboards, ridge cap, vent
    ang = math.atan2(RIDGE - EAVE, HW)
    ov = 0.45
    slope = math.hypot(HW + ov, (RIDGE - EAVE) * (HW + ov) / HW)
    for sgn in (-1, 1):
        y = YB - 0.4
        while y < YF + 0.45 - 0.05:
            bw = min(rnd.uniform(0.32, 0.42), YF + 0.45 - y)
            xm = sgn * (HW + ov) / 2
            zm = RIDGE - (RIDGE - EAVE) * abs(xm) / HW + 0.17 + rnd.uniform(-0.01, 0.01)
            p.add("box", rnd.choice(["st_roof", "st_roof", "st_roof_l"]), (xm, y + bw / 2, zm), (slope, bw - 0.02, 0.08),
                  rot=(0, sgn * ang, 0), bevel=-1)
            y += bw
        for y in (YF + 0.47, YB - 0.42):
            p.add("box", "st_trim_d", (sgn * (HW + ov) / 2, y, RIDGE - (RIDGE - EAVE) * (HW + ov) / 2 / HW + 0.1),
                  (slope, 0.07, 0.24), rot=(0, sgn * ang, 0), bevel=-1)
    p.add("box", "st_trim_d", (0, (YF + YB) / 2, RIDGE + 0.24), (0.3, YF - YB + 0.9, 0.12), bevel=-1)
    p.add("box", "iron", (0.9, -1.8, RIDGE + 0.3), (0.22, 0.22, 0.7))
    p.add("box", "iron", (0.9, -1.8, RIDGE + 0.7), (0.36, 0.36, 0.08), bevel=-1)
    # sign board under a big horseshoe
    sx, sz, sw, sh = SIGN
    p.add("box", "st_sign", (sx, YF + 0.12, sz), (sw, 0.06, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "wood_dark", (sx, YF + 0.15, sz + dz), (sw + 0.14, 0.08, 0.09), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "wood_dark", (sx + dx, YF + 0.15, sz), (0.09, 0.08, sh + 0.14), bevel=-1)
    p.add("box", "st_sign", (sx, YF + 0.1, sz + sh / 2 + 0.38), (0.9, 0.06, 0.62), bevel=-1)
    _horseshoe(p, sx, YF + 0.16, sz + sh / 2 + 0.36, 0.22, "wood_dark")
    # lean-to porch across the front on braced posts
    pw = W + 0.5
    py = YP - 0.15
    for px in (-pw / 2 + 0.1, -AISLE - 0.1, AISLE + 0.1, pw / 2 - 0.1):
        p.add("box", "st_trim", (px, py, 1.45), (0.18, 0.18, 2.9))
        p.add("box", "st_trim_d", (px, py, 0.05), (0.26, 0.26, 0.1), bevel=-1)
        p.add("box", "st_trim_d", (px, py - 0.25, 2.7), (0.07, 0.07, 0.65), rot=(-0.785, 0, 0), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.3) < pw / 2:
                p.add("box", "st_trim_d", (px + d * 0.22, py, 2.68), (0.07, 0.08, 0.55), rot=(0, d * 0.785, 0), bevel=-1)
    p.add("box", "st_trim", (0, py, 2.98), (pw + 0.1, 0.18, 0.18), bevel=-1)
    pang = math.atan2(EAVE - 0.05 - 3.05, YP - YF)
    x = -pw / 2 - 0.1
    while x < pw / 2 + 0.1 - 0.05:
        bw = min(rnd.uniform(0.28, 0.36), pw / 2 + 0.1 - x)
        p.add("box", rnd.choice(["st_roof_l", "st_roof", "st_wood_l"]), (x + bw / 2, (YF + YP + 0.25) / 2, 3.2 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, YP + 0.25 - YF, 0.07), rot=(-pang, 0, 0), bevel=-1)
        x += bw
    # dressing: lanterns, wagon wheel, barrel, crate, hay bales, fence on the right
    _lantern(p, AISLE + 0.45, YF + 0.16, 2.35)
    _lantern(p, -pw / 2 + 0.1, py - 0.16, 2.3)
    wx, wy = HW - 0.25, YF + 0.22  # wagon wheel standing against the wall, facing the street
    for k in range(12):  # rim: a ring of felloes
        a = k * math.tau / 12
        p.add("box", "wood", (wx + 0.56 * math.cos(a), wy, 0.62 + 0.56 * math.sin(a)), (0.32, 0.09, 0.1),
              rot=(0, -a - math.pi / 2, 0), bevel=-1)
    for k in range(6):
        p.add("box", "wood_light", (wx, wy + 0.02, 0.62), (0.06, 0.06, 1.05), rot=(0, k * math.pi / 6, 0), bevel=-1)
    p.add("cyl", "iron", (wx, wy + 0.03, 0.62), (0.22, 0.22, 0.2), seg=8, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "wood_light", (HW - 1.25, YF + 0.55, 0.45), (0.56, 0.56, 0.9), seg=10, taper=0.92)
    for dz in (0.12, 0.78):
        p.add("cyl", "iron", (HW - 1.25, YF + 0.55, dz), (0.58, 0.58, 0.05), seg=10)
    p.add("box", "wood_light", (HW + 0.6, YF - 0.6, 0.35), (0.7, 0.7, 0.7), rot=(0, 0, 0.2))
    for i, (bx, by, bz, r) in enumerate(((-2.6, YF + 0.6, 0, 0), (-3.6, YF + 0.65, 0, 0.05), (-3.1, YF + 0.6, 0.46, -0.04))):
        _bale(p, bx, by, bz, r)
    for k in range(3):  # fence along the right side, toward the street
        fy = YF + 0.3 - k * 2.0
        p.add("box", "st_trim", (-HW - 1.4, fy, 0.6), (0.14, 0.14, 1.2))
        for z in (0.5, 0.95):
            if k < 2:
                p.add("box", "st_trim_d", (-HW - 1.4, fy - 1.0, z), (0.07, 2.0, 0.12), bevel=-1)
    ob = p.build()
    convert_refs.STYLE["town_stable"] = {}
    convert_refs.stylize(ob, "town_stable")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, 3.25)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h, glass in OPENINGS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side]), "glass": glass})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": -AISLE, "x1": AISLE, "top": DOOR_TOP, "z": -YF},
        "porch_z": -YF, "porch_y": FL, "ramp_in": False, "top_step_z": -YF, "windows": wins,
        "sign": {"text": "SIGN_STABLE", "center": g((SIGN[0], YF + 0.16, SIGN[1] - 0.03)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_stable.json"), "w") as f:
        json.dump(info, f, indent=1)
