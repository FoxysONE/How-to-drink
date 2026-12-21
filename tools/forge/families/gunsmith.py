"""Gunsmith (owner's concept sheet "ARMURERIE", assets/concepts/ville/armurerie.png, 2026-12-13).

On its own lot at the east end of the south row (Town.LOTS "gunsmith"). A big rust-red board-and-batten
shop, 8 x 10 m, under a plank gable roof hidden from the street by a stepped false front carrying the
sign board (Label3D key SIGN_GUNSMITH) under two crossed rifles, a brick chimney at the back, a deep
porch under a plank awning on posts with two steps before the door, the shop window full of rifles, a
lantern each side, a crate of ammunition under the window, the rifle rack at the porch end, the round
target sign hanging from a bracket at the corner, a barrel and a wagon wheel against the side wall, a
crossed-guns poster, crates behind. Finished with the town style pass; writes
assets/models/town_gunsmith.json.

Also builds the shop props (gunsmith_*): rifle and shotgun wall racks, revolver boards, ammunition
shelves, the glass display counter, a glass display case for the goods, a cash register, a barrel of
long guns, ammunition crates, the workbench with its vise and a target. Guns are simple low-poly
silhouettes (profile in the XZ plane, read from the front).
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from mathutils import Euler, Vector
from core import PALETTE, TRANSLUCENT, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "gs_wall": "8C4630", "gs_wall_d": "733725", "gs_wall_l": "9C5338",
    "gs_trim": "5C3522", "gs_trim_l": "A8703F", "gs_roof": "7A5136", "gs_roof_l": "8C6040",
    "gs_sign": "E2C48C", "gs_gold": "D9B064", "gs_brick": "6E6662",
    "gs_box_r": "9E3A2A", "gs_box_g": "5E6B48", "gs_box_y": "C8963E",
    "gs_target_r": "B0362C", "gs_steel": "4C4A48", "gs_glass": "E4EEE8",
})
TRANSLUCENT["gs_glass"] = 0.1  # show cases: the goods must read through the glass
WALLS = ["gs_wall", "gs_wall", "gs_wall_d", "gs_wall_l"]

W, HW = 8.0, 4.0
YF, YB = 1.6, -8.4               # front and back wall planes (10 m deep: room for many racks)
FL = 0.45
EAVE, RIDGE = 4.0, 5.3           # gable roof, ridge front to back over x = 0
YP = 3.6                         # porch edge (top step nosing)
STEP_D, STEPS = 0.32, 2
DOOR = (-2.0, -0.8, 2.8)         # x0, x1, top (absolute): door on the viewer's right of the centre
DOOR_C = (DOOR[0] + DOOR[1]) / 2
# (side, along, z centre, width, height); along = x on front/back, y on the sides
WINDOWS = [("front", 1.55, 1.8, 2.3, 1.4), ("left", 0.25, 1.95, 0.9, 1.0), ("right", 0.25, 1.95, 0.9, 1.0),
           ("back", 2.95, 2.1, 0.8, 0.8)]
SIGN = (0.0, 4.75, 4.6, 1.05)    # x, z centre, width, height
CHIMNEY = (2.7, -6.6)            # over the stove (GunsmithInterior)
WALL_T = 0.15


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def roof_z(x):
    return EAVE + (RIDGE - EAVE) * max(0.0, 1.0 - abs(x) / HW)


class X:
    """Adds primitives to a Part in a local frame (loc, rot, uniform scale): guns lying, standing, leaning."""

    def __init__(self, p, loc=(0, 0, 0), rot=(0, 0, 0), s=1.0):
        self.p, self.R, self.T, self.s = p, Euler(rot).to_matrix(), Vector(loc), s

    def add(self, kind, m, loc=(0, 0, 0), size=(1, 1, 1), rot=(0, 0, 0), **kw):
        r2 = (self.R @ Euler(rot).to_matrix()).to_euler()
        kw.setdefault("bevel", -1)
        self.p.add(kind, m, tuple(self.T + self.R @ (Vector(loc) * self.s)), tuple(v * self.s for v in size),
                   rot=tuple(r2), **kw)


# ------------------------------------------------------------------ guns (profile in XZ, +X = muzzle)
def rifle(p, loc, rot=(0, 0, 0), s=1.0, wood="wood_light"):
    """Lever-action rifle, 1.05 m: butt at x = 0, muzzle at +x, sights up (+z)."""
    x = X(p, loc, rot, s)
    x.add("prism", wood, (0, 0, 0), (1, 0.045, 1),
          profile=[(0.0, -0.075), (0.07, -0.08), (0.31, -0.025), (0.34, 0.02), (0.34, 0.035), (0.0, 0.05)])
    x.add("box", "iron", (0.006, 0, -0.012), (0.012, 0.05, 0.125))
    x.add("box", "iron", (0.41, 0, 0.018), (0.15, 0.04, 0.075))
    x.add("box", "iron", (0.4, 0, -0.04), (0.13, 0.014, 0.018))
    x.add("box", "iron", (0.35, 0, -0.026), (0.02, 0.014, 0.04))
    x.add("cyl", "iron", (0.765, 0, 0.038), (0.026, 0.026, 0.6), rot=(0, math.pi / 2, 0), seg=6)
    x.add("cyl", "gs_steel", (0.71, 0, 0.012), (0.018, 0.018, 0.48), rot=(0, math.pi / 2, 0), seg=5)
    x.add("box", wood, (0.58, 0, 0.012), (0.2, 0.042, 0.04))
    x.add("box", "iron", (1.04, 0, 0.056), (0.014, 0.01, 0.016))


def shotgun(p, loc, rot=(0, 0, 0), s=1.0, wood="wood"):
    """Double-barrelled coach gun, 0.95 m: two barrels side by side, hammers, a fat forend."""
    x = X(p, loc, rot, s)
    x.add("prism", wood, (0, 0, 0), (1, 0.05, 1),
          profile=[(0.0, -0.08), (0.08, -0.085), (0.3, -0.03), (0.33, 0.015), (0.33, 0.035), (0.0, 0.055)])
    x.add("box", "iron", (0.006, 0, -0.014), (0.012, 0.054, 0.13))
    x.add("box", "gs_steel", (0.39, 0, 0.012), (0.13, 0.05, 0.07))
    x.add("box", "iron", (0.36, 0, 0.06), (0.03, 0.05, 0.03), rot=(0, 0.4, 0))
    x.add("box", "iron", (0.38, 0, -0.038), (0.09, 0.012, 0.016))
    for dy in (-0.014, 0.014):
        x.add("cyl", "iron", (0.69, dy, 0.03), (0.03, 0.03, 0.5), rot=(0, math.pi / 2, 0), seg=6)
    x.add("box", wood, (0.55, 0, 0.004), (0.2, 0.05, 0.05))


def revolver(p, loc, rot=(0, 0, 0), s=1.0, metal="iron", grip="wood_dark"):
    """Single-action revolver, 0.3 m: grip down, cylinder, barrel to +x."""
    x = X(p, loc, rot, s)
    x.add("prism", grip, (0, 0, 0), (1, 0.034, 1), profile=[(-0.015, 0.0), (0.035, -0.005), (0.015, -0.105), (-0.045, -0.095)])
    x.add("box", metal, (0.06, 0, 0.012), (0.1, 0.032, 0.05))
    x.add("cyl", metal, (0.075, 0, 0.014), (0.05, 0.05, 0.05), rot=(0, math.pi / 2, 0), seg=6)
    x.add("cyl", metal, (0.185, 0, 0.026), (0.022, 0.022, 0.17), rot=(0, math.pi / 2, 0), seg=5)
    x.add("box", metal, (-0.005, 0, 0.04), (0.03, 0.012, 0.02), rot=(0, -0.5, 0))
    x.add("box", "brass", (0.045, 0, -0.025), (0.04, 0.01, 0.012))


def ammo_box(p, x, y, z, w=0.12, d=0.08, h=0.06, col="gs_box_r", rot=0.0):
    p.add("box", col, (x, y, z + h / 2), (w, d, h), rot=(0, 0, rot), bevel=-1)
    p.add("box", "cream", (x, y, z + h * 0.55), (w * 1.002 + 0.002, d * 0.6, h * 0.35), rot=(0, 0, rot), bevel=-1)


def cartridges(p, x, y, z, n=5, dx=0.03, h=0.07, r=0.014):
    for i in range(n):
        p.add("cyl", "brass", (x + i * dx, y, z + h * 0.35), (r * 2, r * 2, h * 0.7), seg=5)
        p.add("cone", "brass", (x + i * dx, y, z + h * 0.85), (r * 1.8, r * 1.8, h * 0.3), seg=5)


# ------------------------------------------------------------------ the building
def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _boards(p, rnd, along_x, fixed, s0, s1, z0, top, holes, out, bw=0.32, mats=WALLS, batten="gs_wall_d"):
    """Board-and-batten wall from z0 to top(a), cut around the holes (a0, a1, z0, z1); out = +1/-1."""
    cuts = {round(s0, 3), round(s1, 3)}
    a = s0
    while a < s1 - 0.12:
        cuts.add(round(a, 3))
        a += bw * rnd.uniform(0.9, 1.1)
    for h0, h1, _, _ in holes:
        for e in (h0, h1):
            if s0 < e < s1:
                cuts.add(round(e, 3))
    cuts = sorted(cuts)
    for a, b in zip(cuts, cuts[1:]):
        if b - a < 0.04:
            continue
        ranges = [(z0, top((a + b) / 2))]
        for h0, h1, hz0, hz1 in holes:
            if h0 < (a + b) / 2 < h1:
                nr = []
                for r0, r1 in ranges:
                    if hz0 > r0:
                        nr.append((r0, min(r1, hz0)))
                    if hz1 < r1:
                        nr.append((max(r0, hz1), r1))
                ranges = nr
        d = 0.08 + rnd.uniform(-0.01, 0.01)
        m = rnd.choice(mats)
        for r0, r1 in ranges:
            if r1 - r0 < 0.05:
                continue
            _vbox(p, along_x, fixed - out * d / 2, (a + b) / 2, (r0 + r1) / 2, b - a - 0.012, d, r1 - r0, m)
            _vbox(p, along_x, fixed + out * 0.015, a, (r0 + r1) / 2, 0.06, 0.03, r1 - r0, batten)


def _vbox(p, along_x, c, s, z, w, d, h, m):
    if along_x:
        p.add("box", m, (s, c, z), (w, d, h), bevel=-1)
    else:
        p.add("box", m, (c, s, z), (d, w, h), bevel=-1)


def _frame(p, side, a, zc, w, h):
    """Window trim: head, sill, jambs and muntins (3 x 2 panes on the shop window)."""
    if side in ("front", "back"):
        y = YF + 0.04 if side == "front" else YB - 0.04
        put = lambda u, z, sx, sz, d=0.07, m="gs_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.04) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="gs_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.08, w + 0.3, 0.16)
    put(0, zc - h / 2 - 0.05, w + 0.34, 0.1, 0.16, "gs_trim_l")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.2)
    cols = 3 if w > 1.5 else 2
    for i in range(1, cols):
        put(-w / 2 + w * i / cols, zc, 0.05, h, 0.04)
    put(0, zc + h * 0.1, w, 0.05, 0.04)


def _lantern(p, x, y, z):
    p.add("box", "iron", (x, y - 0.12, z + 0.42), (0.04, 0.26, 0.04), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.34), (0.02, 0.02, 0.12), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.24), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, y, z - 0.15), (0.1, 0.1, 0.06), bevel=-1)


def _barrel(p, x, y, z=0.0):
    p.add("cyl", "wood_light", (x, y, z + 0.45), (0.6, 0.6, 0.9), seg=10, taper=0.92)
    p.add("cyl", "wood", (x, y, z + 0.91), (0.5, 0.5, 0.03), seg=10)
    for dz in (0.14, 0.76):
        p.add("cyl", "iron", (x, y, z + dz), (0.62, 0.62, 0.05), seg=10)


def _crate(p, x, y, z, s, rot=0.0):
    p.add("box", "wood_light", (x, y, z + s / 2), (s, s, s), rot=(0, 0, rot))
    p.add("box", "wood_dark", (x, y, z + s / 2), (s + 0.02, s * 0.2, s + 0.02), rot=(0, 0, rot), bevel=-1)


def _wheel(p, x, y, z, r=0.62, along_y=True):
    """Wagon wheel standing against a wall: rim, hub and 10 spokes, its face along the wall."""
    rot = (0, math.pi / 2, 0) if along_y else (math.pi / 2, 0, 0)
    seg = 14
    for i in range(seg):
        a0 = math.tau * i / seg
        a1 = math.tau * (i + 1) / seg
        am = (a0 + a1) / 2
        L = 2 * r * math.sin(math.pi / seg) + 0.02
        if along_y:
            p.add("box", "wood", (x, y + r * math.cos(am), z + r * math.sin(am)), (0.07, L, 0.08), rot=(am + math.pi / 2, 0, 0), bevel=-1)
        else:
            p.add("box", "wood", (x + r * math.cos(am), y, z + r * math.sin(am)), (L, 0.07, 0.08), rot=(0, -(am + math.pi / 2), 0), bevel=-1)
    p.add("cyl", "wood_dark", (x, y, z), (0.2, 0.2, 0.14), rot=rot, seg=8)
    p.add("cyl", "iron", (x, y, z), (0.1, 0.1, 0.18), rot=rot, seg=6)
    for i in range(10):
        a = math.tau * i / 10
        if along_y:
            p.add("box", "wood_light", (x, y + r * 0.5 * math.cos(a), z + r * 0.5 * math.sin(a)), (0.04, 0.04, r - 0.1), rot=(a - math.pi / 2, 0, 0), bevel=-1)
        else:
            p.add("box", "wood_light", (x + r * 0.5 * math.cos(a), y, z + r * 0.5 * math.sin(a)), (0.04, 0.04, r - 0.1), rot=(0, math.pi / 2 - a, 0), bevel=-1)


def _target(p, x, y, z, r=0.3, face_y=True, d=1):
    """Round target, rings red and cream, its face +Y (or +X); d = -1 faces the other way."""
    rot = (math.pi / 2, 0, 0) if face_y else (0, math.pi / 2, 0)
    off = lambda k: (x, y + d * k, z) if face_y else (x + d * k, y, z)
    for k, (rr, m) in enumerate(((r, "cream"), (r * 0.8, "gs_target_r"), (r * 0.6, "cream"), (r * 0.4, "gs_target_r"),
                                 (r * 0.2, "cream"), (r * 0.08, "gs_target_r"))):
        p.add("cyl", m, off(0.012 * k), (2 * rr, 2 * rr, 0.02), rot=rot, seg=12)


def _false_front():
    """Outline (x, z) of the stepped false front: shoulders, two steps, a raised crown for the rifles."""
    right = [(HW + 0.05, 3.7), (HW + 0.05, 5.45), (3.2, 5.45), (3.2, 5.75), (2.35, 5.75), (2.35, 6.05),
             (1.25, 6.05), (1.05, 6.45), (0.6, 6.62), (0.0, 6.68)]
    left = [(-x, z) for x, z in reversed(right[:-1])]
    return right + left


@asset(family="town", budget=16000)
def town_gunsmith():
    rnd = random.Random(1873)
    p = Part("town_gunsmith")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    p.add("box", "rock", (0, (YF + YB) / 2, 0.1), (W + 0.26, YF - YB + 0.26, 0.2), bevel=-1)  # footing
    # walls: front up under the false front, back up to the gable, sides to the eaves
    _boards(p, rnd, True, YF, -HW, HW, FL - 0.25, lambda a: 3.8, _holes("front"), 1)
    _boards(p, rnd, True, YB, -HW, HW, FL - 0.25, roof_z, _holes("back"), -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _boards(p, rnd, False, sgn * HW, YB, YF, FL - 0.25, lambda a: EAVE, _holes(side), sgn, bw=0.36)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "gs_trim", (x, y, (FL - 0.25 + EAVE) / 2), (0.16, 0.16, EAVE - FL + 0.25), bevel=-1)
    # false front: board with a darker border, sign board, crossed rifles on the crown, lanterns' brackets
    ff = _false_front()
    p.add("prism", "gs_wall", (0, YF + 0.06, 0), (1, 0.12, 1), profile=ff)
    x = -HW
    while x < HW - 0.4:  # battens over the false front's boards
        x += rnd.uniform(0.3, 0.36)
        p.add("box", "gs_wall_d", (x, YF + 0.125, 4.6), (0.05, 0.02, 1.6), bevel=-1)
    p.add("box", "gs_trim", (0, YF + 0.1, 3.78), (W + 0.2, 0.18, 0.16), bevel=-1)  # belt
    for z, w in ((5.47, W + 0.18), (5.77, 6.6), (6.07, 4.9)):  # cap boards on the steps
        p.add("box", "gs_trim_l", (0, YF + 0.06, z), (w, 0.2, 0.08), bevel=-1)
    sx, sz, sw, sh = SIGN
    p.add("box", "gs_trim", (sx, YF + 0.16, sz), (sw + 0.24, 0.05, sh + 0.24), bevel=-1)
    p.add("box", "gs_gold", (sx, YF + 0.18, sz), (sw + 0.08, 0.04, sh + 0.08), bevel=-1)
    p.add("box", "gs_sign", (sx, YF + 0.2, sz), (sw, 0.04, sh), bevel=-1)
    for sgn, yy in ((-1, 0.16), (1, 0.21)):  # crossed rifles on the crown, cream like the concept
        rifle(p, (sgn * 0.81, YF + yy, 5.59), (0, -0.42 if sgn < 0 else math.pi + 0.42, 0), 1.7, "gs_gold")
    p.add("cyl", "gs_gold", (0, YF + 0.2, 5.95), (0.14, 0.14, 0.06), rot=(math.pi / 2, 0, 0), seg=8)
    # gable roof: planks down each slope, fascia, ridge cap
    ang = math.atan2(RIDGE - EAVE, HW)
    length = math.hypot(HW + 0.35, (RIDGE - EAVE) * (HW + 0.35) / HW)
    for sgn in (-1, 1):
        y = YB - 0.3
        while y < YF + 0.05:
            bw = min(rnd.uniform(0.34, 0.44), YF + 0.05 - y)
            xc = sgn * (HW + 0.35) / 2
            p.add("box", rnd.choice(["gs_roof", "gs_roof", "gs_roof_l"]), (xc, y + bw / 2, roof_z(xc) + 0.08 + rnd.uniform(-0.01, 0.01)),
                  (length, bw - 0.02, 0.08), rot=(0, sgn * ang, 0), bevel=-1)
            y += bw
        xc = sgn * (HW + 0.35)
        p.add("box", "gs_trim", (xc - sgn * 0.02, (YF + YB - 0.3) / 2, roof_z(xc) + 0.0), (0.07, YF - YB + 0.36, 0.2), bevel=-1)
    p.add("box", "gs_trim", (0, (YF + YB - 0.3) / 2, RIDGE + 0.16), (0.3, YF - YB + 0.36, 0.1), bevel=-1)
    for sgn in (-1, 1):  # barge boards on the back gable
        p.add("box", "gs_trim", (sgn * (HW + 0.35) / 2, YB - 0.32, roof_z(sgn * (HW + 0.35) / 2) + 0.04),
              (length, 0.07, 0.2), rot=(0, sgn * ang, 0), bevel=-1)
    # brick chimney at the back
    cx, cy = CHIMNEY
    zr = roof_z(cx)
    p.add("box", "gs_brick", (cx, cy, (zr + 6.1) / 2), (0.6, 0.6, 6.1 - zr + 0.2))
    p.add("box", "gs_brick", (cx, cy, 6.1), (0.76, 0.76, 0.14), bevel=-1)
    p.add("box", "charcoal", (cx, cy, 6.17), (0.4, 0.4, 0.06), bevel=-1)
    for z in (zr + 0.5, zr + 1.0):
        p.add("box", "charcoal", (cx, cy, z), (0.62, 0.62, 0.03), bevel=-1)
    # door trims and window frames (the SwingDoor itself is added by Godot)
    x0, x1, dtop = DOOR
    p.add("box", "gs_trim", (DOOR_C, YF + 0.04, dtop + 0.09), (x1 - x0 + 0.36, 0.09, 0.18), bevel=-1)
    for xx in (x0 - 0.08, x1 + 0.08):
        p.add("box", "gs_trim", (xx, YF + 0.04, (FL + dtop) / 2), (0.15, 0.09, dtop - FL), bevel=-1)
    for wdw in WINDOWS:
        _frame(p, *wdw)
    # porch: deck, skirting, steps before the door, posts, awning, railing at the -x end
    pw = W + 0.3
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.17, 0.23), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "gs_trim", (0, YP - 0.02, FL / 2 - 0.02), (pw, 0.06, FL - 0.04), bevel=-1)
    sw2 = 2.0
    for k in range(STEPS):
        h = FL * (k + 1) / (STEPS + 1)
        d = STEP_D * (STEPS - k)
        p.add("box", "wood_dark", (DOOR_C, YP + d / 2, h / 2), (sw2, d, h), bevel=-1)
        p.add("box", "wood_light", (DOOR_C, YP + d - 0.17, h - 0.025), (sw2 + 0.04, 0.34, 0.05), bevel=-1)
    az1, az0 = 3.7, 3.25  # awning: from the belt down to the posts' beam
    py = YP - 0.15
    posts = (-pw / 2 + 0.12, DOOR[0] - 0.45, DOOR[1] + 0.45, pw / 2 - 0.12)
    for xx in posts:
        p.add("box", "gs_trim_l", (xx, py, (FL + az0) / 2), (0.2, 0.2, az0 - FL), bevel=-1)
        for sgn in (-1, 1):  # knee braces
            if -pw / 2 + 0.2 < xx + sgn * 0.3 < pw / 2 - 0.2:
                p.add("box", "gs_trim_l", (xx + sgn * 0.22, py, az0 - 0.25), (0.08, 0.1, 0.5), rot=(0, sgn * 0.8, 0), bevel=-1)
    p.add("box", "gs_trim", (0, py, az0 - 0.04), (pw, 0.18, 0.18), bevel=-1)  # beam
    aang = math.atan2(az1 - az0, py - YF + 0.25)
    alen = math.hypot(py - YF + 0.4, az1 - az0)
    x = -pw / 2 - 0.1
    while x < pw / 2 + 0.1 - 0.05:
        bw = min(rnd.uniform(0.3, 0.4), pw / 2 + 0.1 - x)
        p.add("box", rnd.choice(["gs_roof", "gs_roof_l", "gs_roof"]), (x + bw / 2, (YF + py + 0.25) / 2, (az0 + az1) / 2 + 0.1),
              (bw - 0.02, alen, 0.06), rot=(-aang, 0, 0), bevel=-1)
        x += bw
    p.add("box", "gs_trim", (0, py + 0.26, az0 + 0.06), (pw + 0.2, 0.06, 0.16), bevel=-1)  # fascia
    for x0r, x1r in ((posts[2] + 0.1, posts[3] - 0.1),):  # railing on the +x part of the porch front
        for z in (FL + 0.15, FL + 0.9):
            p.add("box", "gs_trim_l", ((x0r + x1r) / 2, py, z), (x1r - x0r, 0.07, 0.07), bevel=-1)
        n = 7
        for i in range(n):
            xx = x0r + (x1r - x0r) * (i + 0.5) / n
            p.add("box", "gs_trim_l", (xx, py, FL + 0.52), (0.06, 0.05, 0.74), bevel=-1)
    # porch dressing: lanterns, ammo crate under the window, rifle rack at the -x end, target sign
    for xx in (DOOR[0] - 0.7, 3.25):
        _lantern(p, xx, YF + 0.32, 2.45)
    cx0 = 1.55
    p.add("box", "wood_light", (cx0, YF + 0.45, FL + 0.27), (1.3, 0.55, 0.54))
    p.add("box", "wood_dark", (cx0, YF + 0.45, FL + 0.27), (1.32, 0.12, 0.56), bevel=-1)
    for i in range(4):
        ammo_box(p, cx0 - 0.42 + i * 0.28, YF + 0.42, FL + 0.54, 0.22, 0.3, 0.1, ["gs_box_r", "gs_box_g", "gs_box_y", "gs_box_r"][i], rnd.uniform(-0.1, 0.1))
    rk = posts[0] + 0.55  # standing rifle rack against the front wall at the -x end
    p.add("box", "wood_dark", (rk + 0.35, YF + 0.25, FL + 0.08), (1.1, 0.34, 0.16))
    p.add("box", "wood_dark", (rk + 0.35, YF + 0.2, FL + 1.05), (1.1, 0.18, 0.08))
    for sgn in (-1, 1):
        p.add("box", "wood_dark", (rk + 0.35 + sgn * 0.52, YF + 0.22, FL + 0.6), (0.07, 0.3, 1.2), bevel=-1)
    for i in range(4):
        (rifle if i % 2 == 0 else shotgun)(p, (rk + i * 0.24, YF + 0.25, FL + 0.16), (0, -math.pi / 2 + 0.06, 0), 1.0)
    # hanging target sign on a bracket at the -x front corner
    bx = -HW - 0.05
    p.add("box", "gs_trim", (bx - 0.55, YF + 0.12, 3.35), (1.2, 0.08, 0.08), bevel=-1)
    p.add("box", "gs_trim", (bx - 0.3, YF + 0.12, 3.05), (0.06, 0.06, 0.7), rot=(0, 0.8, 0), bevel=-1)
    for k in (-0.3, 0.3):
        p.add("box", "iron", (bx - 0.95 + k, YF + 0.12, 3.18), (0.02, 0.02, 0.32), bevel=-1)
    p.add("box", "gs_trim", (bx - 0.95, YF + 0.12, 2.55), (0.86, 0.06, 0.95))
    p.add("box", "paper", (bx - 0.95, YF + 0.16, 2.55), (0.76, 0.03, 0.85), bevel=-1)
    _target(p, bx - 0.95, YF + 0.18, 2.55, 0.32)
    p.add("box", "paper", (bx - 0.95, YF + 0.06, 2.55), (0.76, 0.03, 0.85), bevel=-1)  # back face
    _target(p, bx - 0.95, YF + 0.035, 2.55, 0.32, True, -1)
    # +x side: barrel, wagon wheel and a crossed-guns poster on the wall
    _barrel(p, HW + 0.45, YF - 0.7)
    _wheel(p, HW + 0.12, YF - 2.0, 0.66, 0.66, True)
    p.add("box", "paper", (HW + 0.06, YF - 3.4, 2.1), (0.03, 0.7, 0.9), bevel=-1)
    rifle(p, (HW + 0.09, YF - 3.12, 1.92), (0, -0.62, -math.pi / 2), 0.55, "wood_dark")
    rifle(p, (HW + 0.09, YF - 3.68, 1.92), (0, -0.62, math.pi / 2), 0.55, "wood_dark")
    # crates and a barrel behind
    for xx in (-2.6, -1.95):
        _crate(p, xx, YB - 0.4, 0.0, 0.6, rnd.uniform(-0.12, 0.12))
    _crate(p, -2.3, YB - 0.4, 0.6, 0.5, 0.2)
    _barrel(p, 1.0, YB - 0.45)
    ob = p.build()
    convert_refs.STYLE["town_gunsmith"] = {}
    convert_refs.stylize(ob, "town_gunsmith")
    _layout()


def _layout():
    lo = (-HW + WALL_T, YB + WALL_T, FL + 0.01)
    hi = (HW - WALL_T, YF - WALL_T, 3.75)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -(YP + STEP_D * STEPS), "porch_y": FL, "ramp_in": True, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_GUNSMITH", "center": g((SIGN[0], YF + 0.23, SIGN[1] + 0.02)), "size": [SIGN[2], SIGN[3]],
                 "normal": [0, 0, -1], "text_y": -0.1},
    }
    with open(os.path.join(OUT, "town_gunsmith.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ shop props
def _kit(budget):
    return lambda f: asset(f, family="gunsmith", budget=budget)


def _gun_rack(name, width, guns, seed):
    """Wall rack `width` m wide, 2.15 m high: a low cabinet the butts stand on, a notched bar holding the
    barrels, a top shelf of ammunition boxes. guns: "r" rifle, "s" shotgun. Back at y = 0, front +Y."""
    p = Part(name)
    rnd = random.Random(seed)
    p.add("box", "wood_dark", (0, 0.02, 1.15), (width, 0.04, 1.7), bevel=-1)  # back board
    p.add("box", "wood", (0, 0.17, 0.16), (width, 0.32, 0.32))                # cabinet
    for i in range(int(width / 0.6)):
        xx = -width / 2 + (i + 0.5) * width / int(width / 0.6)
        p.add("box", "wood_light", (xx, 0.335, 0.16), (width / int(width / 0.6) - 0.06, 0.02, 0.22), bevel=-1)
        p.add("cyl", "brass", (xx, 0.35, 0.2), (0.03, 0.03, 0.02), rot=(math.pi / 2, 0, 0), seg=5)
    p.add("box", "wood_light", (0, 0.17, 0.33), (width + 0.04, 0.34, 0.03), bevel=-1)
    p.add("box", "wood_light", (0, 0.1, 1.42), (width, 0.16, 0.06), bevel=-1)  # barrel bar
    p.add("box", "wood_dark", (0, 0.13, 2.02), (width + 0.06, 0.26, 0.04), bevel=-1)  # top shelf
    for sgn in (-1, 1):
        p.add("box", "wood_dark", (sgn * (width / 2 - 0.03), 0.12, 1.08), (0.06, 0.24, 2.1), bevel=-1)
    n = len(guns)
    for i, kind in enumerate(guns):
        xx = -width / 2 + 0.2 + (width - 0.4) * i / max(1, n - 1)
        lean = rnd.uniform(-0.03, 0.03)
        if kind == "r":
            rifle(p, (xx + 0.03, 0.16, 0.36), (0, -math.pi / 2 + lean, 0), 1.0, rnd.choice(["wood_light", "wood"]))
        else:
            shotgun(p, (xx + 0.03, 0.16, 0.36), (0, -math.pi / 2 + lean, 0), 1.08, rnd.choice(["wood", "wood_dark"]))
    x = -width / 2 + 0.12
    while x < width / 2 - 0.15:
        w = rnd.uniform(0.12, 0.16)
        ammo_box(p, x + w / 2, 0.12, 2.04, w, 0.1, rnd.uniform(0.06, 0.09), rnd.choice(["gs_box_r", "gs_box_g", "gs_box_y"]))
        x += w + rnd.uniform(0.01, 0.05)
    p.build()


@_kit(3200)
def gunsmith_rifle_rack():
    """Rifle rack 2.6 x 0.34 x 2.15 m: nine lever-action rifles and a shotgun. Back at y = 0, front +Y."""
    _gun_rack("gunsmith_rifle_rack", 2.6, ["r", "r", "r", "s", "r", "r", "r", "r", "r"], 41)


@_kit(2600)
def gunsmith_shotgun_rack():
    """Rack 1.9 x 0.34 x 2.15 m of shotguns and two rifles. Back at y = 0, front +Y."""
    _gun_rack("gunsmith_shotgun_rack", 1.9, ["s", "s", "r", "s", "s", "r", "s"], 42)


@_kit(1500)
def gunsmith_gun_board():
    """Wall board 1.5 x 0.95 m: six revolvers on pegs in two rows and a rifle across the top.
    Back at y = 0, origin at the board's bottom centre (hang it with y = height)."""
    p = Part("gunsmith_gun_board")
    p.add("box", "gs_trim_l", (0, 0.02, 0.475), (1.5, 0.04, 0.95), bevel=-1)
    p.add("box", "wood_dark", (0, 0.03, 0.475), (1.58, 0.03, 1.03), bevel=-1)
    for r, z in enumerate((0.22, 0.48)):
        for i in range(3):
            x = -0.48 + i * 0.48
            p.add("cyl", "brass", (x - 0.02, 0.06, z + 0.08), (0.02, 0.02, 0.05), rot=(math.pi / 2, 0, 0), seg=5)
            revolver(p, (x - 0.08, 0.07, z + 0.08), (0, 0, 0), 1.0 + 0.1 * ((i + r) % 2), "iron" if (i + r) % 3 else "gs_steel",
                     ["wood_dark", "cream", "wood"][(i + 2 * r) % 3])
    rifle(p, (-0.55, 0.08, 0.8), (0, 0, 0), 1.05, "wood_light")
    for x in (-0.35, 0.4):
        p.add("box", "brass", (x, 0.06, 0.77), (0.03, 0.06, 0.03), bevel=-1)
    p.build()


@_kit(2000)
def gunsmith_ammo_shelf():
    """Open shelf 1.3 x 0.4 x 2.1 m stacked with ammunition boxes, cartridges and powder tins; front +Y.
    Origin: floor centre."""
    p = Part("gunsmith_ammo_shelf")
    rnd = random.Random(7)
    Wd, D, H = 1.3, 0.4, 2.1
    for sx in (-1, 1):
        p.add("box", "wood_dark", (sx * (Wd / 2 - 0.03), 0, H / 2), (0.06, D, H))
    p.add("box", "wood_dark", (0, -D / 2 + 0.015, H / 2), (Wd, 0.03, H), bevel=-1)
    p.add("box", "wood_dark", (0, 0, H - 0.03), (Wd + 0.06, D + 0.04, 0.06))
    levels = (0.08, 0.5, 0.92, 1.34, 1.72)
    for z in levels:
        p.add("box", "wood", (0, 0, z), (Wd - 0.08, D - 0.04, 0.04), bevel=-1)
    for k, z in enumerate(levels):
        x = -Wd / 2 + 0.1
        while x < Wd / 2 - 0.16:
            if k == 2 and x > 0.1:  # a row of loose cartridges on one shelf
                cartridges(p, x, 0.05, z + 0.02, 6, 0.035)
                break
            w = rnd.uniform(0.13, 0.2)
            col = rnd.choice(["gs_box_r", "gs_box_g", "gs_box_y", "gs_box_r"])
            h = rnd.uniform(0.07, 0.12)
            ammo_box(p, x + w / 2, 0.02, z + 0.02, w, 0.22, h, col)
            if rnd.random() < 0.5:
                ammo_box(p, x + w / 2, 0.02, z + 0.02 + h, w * 0.95, 0.2, h * 0.9, col)
            x += w + 0.02
    for x in (-0.42, -0.2):  # powder tins on the top
        p.add("cyl", "gs_steel", (x, 0.0, H + 0.1), (0.16, 0.16, 0.2), seg=8)
        p.add("cyl", "gs_box_r", (x, 0.0, H + 0.1), (0.165, 0.165, 0.08), seg=8)
    p.build()


@_kit(3000)
def gunsmith_counter():
    """Glass display counter 2.4 x 0.7 x 1.0 m: panelled wood front (+Y, the customers' side), a glass
    case on top with revolvers and a knife on red felt, shelves on the back. Origin: floor centre."""
    p = Part("gunsmith_counter")
    Wd, D, H = 2.4, 0.7, 1.0
    p.add("box", "wood", (0, 0, 0.36), (Wd, D, 0.72))
    p.add("box", "wood_dark", (0, 0.02, 0.04), (Wd - 0.04, D - 0.04, 0.08), bevel=-1)
    for i in range(3):  # raised panels on the front
        x = -Wd / 2 + Wd * (i + 0.5) / 3
        p.add("box", "wood_light", (x, D / 2 + 0.005, 0.4), (Wd / 3 - 0.16, 0.02, 0.46), bevel=-1)
        p.add("box", "wood_dark", (x, D / 2 + 0.012, 0.4), (Wd / 3 - 0.3, 0.012, 0.34), bevel=-1)
    for z in (0.25, 0.5):  # back shelves with boxes
        p.add("box", "wood_dark", (0, -D / 2 + 0.17, z), (Wd - 0.1, 0.3, 0.02), bevel=-1)
    p.add("box", "wood_dark", (0, -D / 2 - 0.005, 0.36), (Wd - 0.08, 0.01, 0.62), bevel=-1)
    for k in range(5):
        ammo_box(p, -0.9 + k * 0.42, -D / 2 + 0.17, 0.52, 0.16, 0.12, 0.08, ["gs_box_r", "gs_box_g", "gs_box_y"][k % 3])
    # glass case
    p.add("box", "wood_dark", (0, 0, 0.74), (Wd + 0.04, D + 0.04, 0.04))
    p.add("box", "cloth_red", (0, 0, 0.765), (Wd - 0.08, D - 0.08, 0.01), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "wood_dark", (sgn * (Wd / 2 - 0.02), 0, 0.88), (0.04, D, 0.24), bevel=-1)
        p.add("box", "wood_dark", (0, sgn * (D / 2 - 0.02), 0.99), (Wd, 0.04, 0.03), bevel=-1)
    p.add("box", "wood_dark", (0, -D / 2 + 0.02, 0.88), (Wd, 0.04, 0.24), bevel=-1)
    p.add("box", "gs_glass", (0, D / 2 - 0.02, 0.88), (Wd - 0.06, 0.01, 0.22), bevel=-1)
    p.add("box", "gs_glass", (0, 0, 1.0), (Wd - 0.06, D - 0.06, 0.01), bevel=-1)
    for i in range(5):
        x = -0.95 + i * 0.44
        revolver(p, (x - 0.1, 0.02, 0.78), (math.pi / 2, 0, 0.15 * (-1) ** i), 1.0, "iron" if i % 2 else "gs_steel",
                 ["wood_dark", "cream", "wood"][i % 3])
        p.add("box", "paper", (x + 0.08, 0.22, 0.775), (0.07, 0.04, 0.004), bevel=-1)  # price tag
    p.build()


@_kit(1500)
def gunsmith_display_case():
    """Free-standing glass case 1.7 x 0.7 x 1.0 m on turned legs, red felt inside (the goods are placed
    on it by GunsmithInterior). Origin: floor centre; long side along X."""
    p = Part("gunsmith_display_case")
    Wd, D = 1.7, 0.7
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("cyl", "wood_dark", (sx * (Wd / 2 - 0.08), sy * (D / 2 - 0.08), 0.3), (0.08, 0.08, 0.6), seg=6, taper=0.7)
    p.add("box", "wood", (0, 0, 0.62), (Wd, D, 0.1))
    p.add("box", "wood_dark", (0, 0, 0.2), (Wd - 0.2, D - 0.2, 0.03), bevel=-1)
    p.add("box", "cloth_red", (0, 0, 0.675), (Wd - 0.1, D - 0.1, 0.01), bevel=-1)
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("box", "brass", (sx * (Wd / 2 - 0.02), sy * (D / 2 - 0.02), 0.84), (0.03, 0.03, 0.34), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "brass", (0, sgn * (D / 2 - 0.02), 1.0), (Wd, 0.03, 0.03), bevel=-1)
        p.add("box", "brass", (sgn * (Wd / 2 - 0.02), 0, 1.0), (0.03, D, 0.03), bevel=-1)
        p.add("box", "gs_glass", (0, sgn * (D / 2 - 0.02), 0.84), (Wd - 0.06, 0.01, 0.3), bevel=-1)
        p.add("box", "gs_glass", (sgn * (Wd / 2 - 0.02), 0, 0.84), (0.01, D - 0.06, 0.3), bevel=-1)
    p.add("box", "gs_glass", (0, 0, 1.0), (Wd - 0.06, D - 0.06, 0.01), bevel=-1)
    p.build()


@_kit(800)
def gunsmith_register():
    """Brass cash register 0.42 x 0.36 x 0.4 m on its drawer; keys towards +Y. Origin: bottom centre."""
    p = Part("gunsmith_register")
    p.add("box", "wood_dark", (0, 0, 0.06), (0.44, 0.38, 0.12))
    p.add("prism", "brass", (0, 0, 0), (1, 0.36, 1), profile=[(-0.2, 0.12), (0.2, 0.12), (0.2, 0.32), (0.12, 0.4), (-0.12, 0.4), (-0.2, 0.32)])
    p.add("box", "cream", (0, 0.0, 0.42), (0.2, 0.06, 0.06), bevel=-1)
    p.add("prism", "brass", (0, 0.12, 0), (1, 0.14, 1), profile=[(-0.2, 0.12), (0.2, 0.12), (0.2, 0.2), (-0.2, 0.24)])
    for i in range(4):
        for j in range(2):
            p.add("cyl", "cream", (-0.14 + i * 0.09, 0.15 + j * 0.05, 0.22 - j * 0.02), (0.035, 0.035, 0.03), seg=5)
    p.add("box", "iron", (0.23, 0.0, 0.22), (0.03, 0.03, 0.16), bevel=-1)
    p.add("sphere", "iron", (0.23, 0.0, 0.31), (0.05, 0.05, 0.05), sub=1)
    p.build()


@_kit(1800)
def gunsmith_gun_barrel():
    """Barrel of long guns: three rifles and two shotguns standing in it muzzle down, stocks up. Origin: floor centre."""
    p = Part("gunsmith_gun_barrel")
    _barrel(p, 0, 0)
    p.add("cyl", "wood_dark", (0, 0, 0.88), (0.5, 0.5, 0.02), seg=10)
    for i, (kind, a) in enumerate((("r", 0.0), ("s", 1.3), ("r", 2.5), ("s", 3.8), ("r", 5.0))):
        x, y = 0.12 * math.cos(a), 0.12 * math.sin(a)
        fn = rifle if kind == "r" else shotgun
        fn(p, (x, y, 1.5), (0.08 * math.sin(a), math.pi / 2 + 0.08 * math.cos(a), a), 1.0, ["wood_light", "wood", "wood_dark"][i % 3])
    p.build()


@_kit(1600)
def gunsmith_ammo_crates():
    """Two stacked crates and an open one full of ammunition boxes and loose cartridges.
    Origin: floor, footprint about 1.3 x 0.7 m."""
    p = Part("gunsmith_ammo_crates")
    rnd = random.Random(3)
    _crate(p, -0.35, 0, 0, 0.6, 0.05)
    _crate(p, -0.33, 0, 0.6, 0.5, -0.1)
    p.add("box", "wood_light", (0.35, 0, 0.2), (0.62, 0.5, 0.4))
    p.add("box", "wood_dark", (0.35, 0.255, 0.2), (0.64, 0.02, 0.1), bevel=-1)
    p.add("box", "wood_light", (0.35, -0.32, 0.42), (0.62, 0.04, 0.42), rot=(-0.5, 0, 0), bevel=-1)  # open lid
    for i in range(3):
        for j in range(2):
            ammo_box(p, 0.17 + i * 0.18, -0.1 + j * 0.2, 0.33, 0.16, 0.16, 0.08, rnd.choice(["gs_box_r", "gs_box_g", "gs_box_y"]))
    cartridges(p, -0.05, 0.3, 0.0, 4, 0.04, 0.08, 0.016)
    p.build()


@_kit(1800)
def gunsmith_workbench():
    """Workbench 1.8 x 0.65 x 0.9 m: a vise, a rifle being fixed, a revolver in parts, an oil can and tools
    on a rail; front +Y. Origin: floor centre."""
    p = Part("gunsmith_workbench")
    Wd, D, H = 1.8, 0.65, 0.9
    p.add("box", "wood_light", (0, 0, H - 0.04), (Wd, D, 0.08))
    for sx in (-1, 1):
        for sy in (-1, 1):
            p.add("box", "wood_dark", (sx * (Wd / 2 - 0.08), sy * (D / 2 - 0.08), (H - 0.08) / 2), (0.08, 0.08, H - 0.08), bevel=-1)
    p.add("box", "wood", (0, 0, 0.2), (Wd - 0.1, D - 0.1, 0.03), bevel=-1)
    p.add("box", "wood_dark", (0, -D / 2 + 0.02, H + 0.3), (Wd, 0.04, 0.5), bevel=-1)  # tool board
    for i, (dx, h) in enumerate(((-0.7, 0.22), (-0.55, 0.18), (-0.4, 0.25), (0.5, 0.2), (0.65, 0.24))):
        p.add("box", "iron", (dx, -D / 2 + 0.06, H + 0.3), (0.025, 0.02, h), bevel=-1)
        p.add("box", "wood_light" if i % 2 else "iron", (dx, -D / 2 + 0.06, H + 0.3 + h / 2), (0.06, 0.03, 0.05), bevel=-1)
    p.add("box", "iron", (Wd / 2 - 0.2, 0.18, H + 0.06), (0.16, 0.12, 0.08))  # vise
    p.add("box", "iron", (Wd / 2 - 0.2, 0.18, H + 0.16), (0.06, 0.18, 0.12), bevel=-1)
    p.add("cyl", "iron", (Wd / 2 - 0.2, 0.33, H + 0.1), (0.02, 0.02, 0.22), rot=(0, math.pi / 2, 0), seg=5)
    rifle(p, (-0.3, 0.1, H + 0.02), (math.pi / 2, 0, 0.05), 1.0, "wood_light")
    revolver(p, (-0.55, -0.12, H + 0.02), (math.pi / 2, 0, -0.4), 1.0)
    p.add("cyl", "iron", (-0.2, -0.15, H + 0.02), (0.05, 0.05, 0.04), seg=6)
    p.add("cyl", "gs_steel", (0.15, -0.15, H + 0.08), (0.1, 0.1, 0.16), seg=8)  # oil can
    p.add("cone", "gs_steel", (0.15, -0.15, H + 0.2), (0.1, 0.1, 0.08), seg=8)
    p.add("cyl", "brass", (0.2, -0.15, H + 0.26), (0.012, 0.012, 0.16), rot=(0, 0.6, 0), seg=4)
    cartridges(p, 0.3, 0.05, H, 4, 0.03)
    p.build()


@_kit(600)
def gunsmith_target():
    """Shooting target on a square paper board 0.7 x 0.7 m; wall item: back at y = 0, origin at its centre."""
    p = Part("gunsmith_target")
    p.add("box", "wood_dark", (0, 0.015, 0), (0.74, 0.03, 0.74), bevel=-1)
    p.add("box", "paper", (0, 0.035, 0), (0.66, 0.02, 0.66), bevel=-1)
    _target(p, 0, 0.05, 0, 0.27)
    for x, z in ((0.07, 0.03), (-0.04, -0.08), (0.12, -0.15)):
        p.add("cyl", "charcoal", (x, 0.12, z), (0.025, 0.025, 0.01), rot=(math.pi / 2, 0, 0), seg=5)  # bullet holes
    p.build()


# ------------------------------------------------------------------ shop goods on their own (shop icons, preview)
# The gunsmith panel (GunsmithShop) shows every item from its own model: the revolvers come from the owner's
# pack (weapon_*), the long guns and ammunition from these. Origin: the piece's centre, lying along +x.
@_kit(400)
def gun_lever_rifle():
    """Lever-action rifle 1.05 m, light stock, lying along +x, sights up."""
    p = Part("gun_lever_rifle")
    rifle(p, (-0.525, 0, 0), (0, 0, 0), 1.0, "wood_light")
    p.build()


@_kit(400)
def gun_carbine():
    """Saddle carbine: a shorter dark-stocked rifle with brass bands and a saddle ring."""
    p = Part("gun_carbine")
    s = 0.84
    rifle(p, (-0.525 * s, 0, 0), (0, 0, 0), s, "wood_dark")
    for bx in (0.48, 0.66):
        p.add("box", "brass", ((bx - 0.525) * s, 0, 0.012 * s), (0.02 * s, 0.05 * s, 0.05 * s), bevel=-1)
    p.add("cyl", "brass", ((0.36 - 0.525) * s, 0.03, 0.0), (0.06 * s, 0.06 * s, 0.008), rot=(math.pi / 2, 0, 0), seg=8)
    p.build()


@_kit(400)
def gun_coach_gun():
    """Double-barrelled coach gun 0.95 m lying along +x."""
    p = Part("gun_coach_gun")
    shotgun(p, (-0.475, 0, 0), (0, 0, 0), 1.0, "wood")
    p.build()


def _ammo(name, col, n, h, r, tip, base="brass"):
    """A carton of ammunition, lid label up, with a row of loose rounds standing in front of it."""
    p = Part(name)
    ammo_box(p, 0, 0.02, 0, 0.16, 0.1, 0.075, col)
    for i in range(n):
        x = -0.06 + i * (0.12 / max(n - 1, 1))
        p.add("cyl", base, (x, -0.07, h * 0.3), (r * 2, r * 2, h * 0.6), seg=6)
        p.add("cyl" if tip != "cone" else "cone", tip if tip != "cone" else "brass",
              (x, -0.07, h * 0.6 + h * 0.2), (r * 1.8, r * 1.8, h * 0.4), seg=6)
    p.build()


@_kit(500)
def ammo_pistol():
    """Box of revolver cartridges, short brass rounds in front."""
    _ammo("ammo_pistol", "gs_box_r", 4, 0.05, 0.011, "cone")


@_kit(500)
def ammo_rifle():
    """Box of rifle cartridges, long bottle-necked rounds in front."""
    _ammo("ammo_rifle", "gs_box_g", 4, 0.09, 0.01, "cone")


@_kit(500)
def ammo_shells():
    """Box of shotgun shells, fat red paper shells on brass heads."""
    _ammo("ammo_shells", "gs_box_y", 3, 0.08, 0.016, "gs_box_r")
