"""Barber shop (owner's concept sheet "BARBIER", 2026-12-13), on the south-row barber lot.

Small barn-red board-and-batten shop under a shed roof falling to the back, a cream false front with a
curly scroll top carrying the sign board (Label3D key SIGN_BARBER) under crossed scissors, a red and
cream striped awning with a scalloped valance over the big arched shop window and the door, a raised
porch with steps, a railing and a barber pole on its corner post, a bench, a barrel, a lantern, a dark
brick chimney over the stove, a closed lean-to store on the +x side and crates behind.
Finished with the town style pass. Writes assets/models/town_barber.json. Also builds the shop props
(barber_*): chair, vanity with two basins, arched mirror, wall lamp, shelf of bottles and towels,
towel rail, rug, stove, cabinet with a shaving bowl and the washroom corner.
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "bb_red": "923A2C", "bb_red_d": "7A3022", "bb_red_l": "A44434",
    "bb_trim": "E3D2AE", "bb_trim_d": "8A6340", "bb_cream": "EADBB8",
    "bb_roof": "6A4A36", "bb_roof_l": "7A5640", "bb_sign": "F0E2C2", "bb_brick": "4E4644",
    "bb_awn_r": "B33A2C", "bb_awn_c": "EFE3C8", "bb_pole_b": "3E5C8A",
    "barber_red": "B0362C",
})
REDS = ["bb_red", "bb_red", "bb_red_d", "bb_red_l"]

W, HW = 6.0, 3.0
YF, YB = 1.5, -3.4
FL = 0.4
EAVE_F, EAVE_B = 3.75, 3.2      # shed roof falls to the back
YP = 3.0                         # porch edge (top step nosing)
STEP_D, STEPS = 0.32, 2
DOOR = (-1.3, -0.1, 2.65)        # x0, x1, top (absolute): 1.2 m for NPCs
DOOR_C = (DOOR[0] + DOOR[1]) / 2
# (side, along, z centre, width, height, kind); along = x on front/back, y on the sides
WINDOWS = [("front", 1.45, 1.72, 1.7, 1.5, "arch"), ("front", -2.25, 1.85, 0.55, 0.8, "plain"),
           ("left", 0.5, 1.85, 0.9, 1.0, "plain"), ("back", 2.2, 1.95, 0.7, 0.8, "plain")]
SIGN = (0.0, 4.32, 3.5, 0.82)    # x, z centre, width, height
CHIMNEY = (2.3, -1.75)           # over Interiors._barber's stove
SHED = (HW, HW + 1.15, YB, YB + 2.3)  # closed lean-to store on the +x side: x0, x1, y0, y1


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def slope(y):
    return EAVE_B + (EAVE_F - EAVE_B) * (y - YB) / (YF - YB)


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h, _ in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _boards(p, rnd, along_x, fixed, s0, s1, z0, top, holes, out, bw=0.34):
    """Board-and-batten wall: vertical boards from z0 to top(a) with battens on the seams, cut around
    the holes (x0, x1, z0, z1); out = +1/-1, the side the wall faces."""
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
    cols = []
    for a, b in zip(cuts, cuts[1:]):
        if b - a < 0.04:
            continue
        zt = top((a + b) / 2)
        ranges = [(z0, zt)]
        for h0, h1, hz0, hz1 in holes:
            if h0 < (a + b) / 2 < h1:
                nr = []
                for r0, r1 in ranges:
                    if hz0 > r0:
                        nr.append((r0, min(r1, hz0)))
                    if hz1 < r1:
                        nr.append((max(r0, hz1), r1))
                ranges = nr
        cols.append((a, b, ranges))
    for a, b, ranges in cols:
        d = 0.08 + rnd.uniform(-0.01, 0.01)
        m = rnd.choice(REDS)
        for r0, r1 in ranges:
            if r1 - r0 < 0.05:
                continue
            _vbox(p, along_x, fixed - out * d / 2, (a + b) / 2, (r0 + r1) / 2, b - a - 0.012, d, r1 - r0, m)
            _vbox(p, along_x, fixed + out * 0.015, a, (r0 + r1) / 2, 0.06, 0.03, r1 - r0, "bb_red_d")  # batten


def _vbox(p, along_x, c, s, z, w, d, h, m):
    if along_x:
        p.add("box", m, (s, c, z), (w, d, h), bevel=-1)
    else:
        p.add("box", m, (c, s, z), (d, w, h), bevel=-1)


def _frame(p, side, a, zc, w, h, kind):
    if side in ("front", "back"):
        y = YF + 0.04 if side == "front" else YB - 0.04
        o = 1 if side == "front" else -1
        put = lambda u, z, sx, sz, d=0.07, m="bb_trim", off=0.0: p.add("box", m, (a + u, y + o * off, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.04) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="bb_trim", off=0.0: p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    top = zc + h / 2
    if kind == "arch":  # red spandrels hide the hole's top corners, a cream arched header over them
        rise = 0.34
        for sgn in (-1, 1):
            corner = [(sgn * (w / 2 + 0.02), top - rise), (sgn * (w / 2 + 0.02), top + 0.02), (0.0, top + 0.02)]
            for i in range(6, -1, -1):
                t = math.pi / 2 * i / 6
                corner.append((sgn * (w / 2) * math.cos(t), top - rise + rise * math.sin(t)))
            corner = corner[:3] + corner[4:]  # (0, top) duplicates the top edge
            p.add("prism", "bb_red", (a, y - o * 0.01, 0), (1, 0.06, 1), profile=corner)
        arch = []
        n = 8
        for i in range(n + 1):
            t = math.pi * i / n
            arch.append(((w / 2 + 0.14) * math.cos(t), top - rise + (rise + 0.14) * math.sin(t)))
        for i in range(n, -1, -1):
            t = math.pi * i / n
            arch.append(((w / 2) * math.cos(t), top - rise + rise * math.sin(t)))
        p.add("prism", "bb_trim", (a, y + o * 0.02, 0), (1, 0.08, 1), profile=arch)
        for u in (-w / 2 - 0.07, w / 2 + 0.07):
            put(u, zc - 0.17, 0.14, h - 0.34 + 0.02)
        put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, 0.16, "bb_trim_d")
        # muntins: 3 x 2 panes below the arch, a fan bar in it
        for u in (-w / 6, w / 6):
            put(u, zc - 0.17, 0.05, h - 0.34, 0.04, "bb_trim")
        put(0, zc + h / 2 - rise, w, 0.05, 0.04, "bb_trim")
        put(0, zc - 0.25, w, 0.05, 0.04, "bb_trim")
        put(0, zc + h / 2 - rise / 2, 0.05, rise, 0.04, "bb_trim")
        return
    put(0, top + 0.08, w + 0.32, 0.16)
    put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, 0.16, "bb_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.22)
    put(0, zc, 0.05, h, 0.04, "bb_trim")
    put(0, zc + h * 0.05, w, 0.05, 0.04, "bb_trim")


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


def _bench(p, x, y, z, length=1.6):
    p.add("box", "wood_light", (x, y, z + 0.44), (length, 0.42, 0.07))
    for dz in (0.68, 0.86):
        p.add("box", "wood", (x, y - 0.19, z + dz), (length, 0.05, 0.12), bevel=-1)
    for dx in (-length / 2 + 0.15, length / 2 - 0.15):
        p.add("box", "wood_dark", (x + dx, y, z + 0.22), (0.08, 0.38, 0.44), bevel=-1)
        p.add("box", "wood_dark", (x + dx, y - 0.2, z + 0.6), (0.07, 0.05, 0.6), bevel=-1)
        p.add("box", "wood", (x + dx, y, z + 0.62), (0.07, 0.4, 0.05), bevel=-1)  # armrest


def _pole(p, x, y, z0):
    """Barber pole: brass caps, white shaft with red and blue helical stripes, brass ball on top."""
    h, r = 1.0, 0.12
    p.add("cyl", "brass", (x, y, z0 + 0.06), (0.3, 0.3, 0.12), seg=8)
    p.add("cyl", "brass", (x, y, z0 + 0.15), (0.24, 0.24, 0.06), seg=8)
    p.add("cyl", "white", (x, y, z0 + 0.18 + h / 2), (2 * r, 2 * r, h), seg=8)
    turns, n = 2.0, 18
    for col, off in (("bb_awn_r", 0.0), ("bb_pole_b", math.pi)):
        for i in range(n):
            t0 = i / n
            a = off + turns * math.tau * (t0 + 0.5 / n)
            zc = z0 + 0.18 + h * (t0 + 0.5 / n)
            pitch = math.atan2(h / turns, math.tau * r)
            p.add("box", col, (x + (r + 0.004) * math.cos(a), y + (r + 0.004) * math.sin(a), zc),
                  (0.02, math.tau * r * turns / n * 1.25, 0.06), rot=(pitch, 0, a), bevel=-1)
    p.add("cyl", "brass", (x, y, z0 + 0.2 + h + 0.03), (0.24, 0.24, 0.06), seg=8)
    p.add("cyl", "brass", (x, y, z0 + 0.26 + h + 0.04), (0.3, 0.3, 0.08), seg=8)
    p.add("sphere", "brass", (x, y, z0 + 0.42 + h), (0.18, 0.18, 0.18), sub=1)


def _scissors(p, x, y, z, s=1.0, mat="iron"):
    """Crossed open scissors facing +Y (blades up), centre at the pivot."""
    for sgn in (-1, 1):
        a = sgn * 0.5
        p.add("box", mat, (x + sgn * 0.11 * s, y, z + 0.17 * s), (0.07 * s, 0.05, 0.42 * s), rot=(0, a, 0), bevel=-1)  # blade
        p.add("box", mat, (x - sgn * 0.08 * s, y, z - 0.13 * s), (0.05 * s, 0.05, 0.28 * s), rot=(0, a, 0), bevel=-1)  # shank
        p.add("cyl", mat, (x - sgn * 0.17 * s, y, z - 0.3 * s), (0.17 * s, 0.17 * s, 0.05), seg=8, rot=(math.pi / 2, 0, 0))  # ring
        p.add("cyl", "bb_sign", (x - sgn * 0.17 * s, y + 0.01, z - 0.3 * s), (0.09 * s, 0.09 * s, 0.05), seg=8, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "brass", (x, y + 0.02, z), (0.06 * s, 0.06 * s, 0.05), seg=6, rot=(math.pi / 2, 0, 0))


def _curl(p, x, y, z, sgn, s=1.0):
    """Little painted flourish beside the sign text (three short strokes)."""
    for i, (dx, dz, a) in enumerate(((-0.12, 0.0, 0.6), (0.0, 0.03, -0.5), (0.12, 0.0, 0.6))):
        p.add("box", "wood_dark", (x + sgn * dx * s, y, z + dz * s), (0.13 * s, 0.02, 0.03), rot=(0, sgn * a, 0), bevel=-1)


def _false_front():
    """Outline of the false front (x, z): straight shoulders, scroll curls, a round crown."""
    right = [(HW + 0.05, 3.55), (HW + 0.05, 4.62), (2.75, 4.7), (2.55, 4.86), (2.4, 5.04), (2.2, 5.1), (2.0, 5.02),
             (1.85, 5.06), (1.65, 5.26), (1.4, 5.46), (1.05, 5.62), (0.6, 5.74), (0.0, 5.78)]
    left = [(-x, z) for x, z in reversed(right[:-1])]
    return right + left


def _inset(pts, d):
    """Shrinks an outline towards its centroid-ish by d (good enough for this convex-ish crown)."""
    out = []
    for x, z in pts:
        nx = x - math.copysign(d, x) if abs(x) > d else x
        nz = z - d if z > 3.6 else z + d
        out.append((nx, nz))
    return out


@asset(family="town", budget=9000)
def town_barber():
    rnd = random.Random(1881)
    p = Part("town_barber")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    p.add("box", "rock", (0, (YF + YB) / 2, 0.1), (W + 0.24, YF - YB + 0.24, 0.2), bevel=-1)  # footing
    # walls: board and batten, front to the false front, sides under the shed roof, back to its eave
    _boards(p, rnd, True, YF, -HW, HW, FL - 0.25, lambda a: EAVE_F + 0.1, _holes("front"), 1)
    _boards(p, rnd, True, YB, -HW, HW, FL - 0.25, lambda a: EAVE_B, _holes("back"), -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _boards(p, rnd, False, sgn * HW, YB, YF, FL - 0.25, slope, _holes(side), sgn, bw=0.38)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "bb_trim_d", (x, y, (FL - 0.25 + slope(y)) / 2), (0.16, 0.16, slope(y) - FL + 0.25), bevel=-1)
    p.add("box", "bb_trim_d", (0, YB - 0.05, EAVE_B), (W + 0.2, 0.12, 0.14), bevel=-1)
    # false front: red board with the cream panel, scroll crown, sign board, scissors and flourishes
    ff = _false_front()
    p.add("prism", "bb_red", (0, YF + 0.06, 0), (1, 0.12, 1), profile=ff)
    p.add("prism", "bb_cream", (0, YF + 0.13, 0), (1, 0.03, 1), profile=_inset(ff, 0.17))
    p.add("box", "bb_red_d", (0, YF + 0.1, 3.6), (W + 0.16, 0.16, 0.14), bevel=-1)  # belt under the panel
    sx, sz, sw, sh = SIGN
    p.add("box", "wood_dark", (sx, YF + 0.16, sz), (sw + 0.1, 0.04, sh + 0.1), bevel=-1)
    p.add("box", "bb_sign", (sx, YF + 0.18, sz), (sw, 0.04, sh), bevel=-1)
    _scissors(p, 0.0, YF + 0.19, 5.18, 0.95)
    for sgn in (-1, 1):
        _curl(p, sgn * (sw / 2 - 0.25), YF + 0.21, sz - 0.18, sgn, 1.1)
    # shed roof: boards running front to back, fascia boards
    ang = math.atan2(EAVE_F - EAVE_B, YF - YB)
    length = math.hypot(YF - YB + 0.5, EAVE_F - EAVE_B)
    ym = (YF + YB - 0.5) / 2
    x = -HW - 0.28
    while x < HW + 0.28 - 0.05:
        bw = min(rnd.uniform(0.36, 0.46), HW + 0.28 - x)
        p.add("box", rnd.choice(["bb_roof", "bb_roof", "bb_roof_l"]), (x + bw / 2, ym, slope(ym) + 0.1 + rnd.uniform(-0.012, 0.012)),
              (bw - 0.02, length, 0.08), rot=(ang, 0, 0), bevel=-1)
        x += bw
    for sgn in (-1, 1):
        p.add("box", "bb_trim_d", (sgn * (HW + 0.28), ym, slope(ym) + 0.04), (0.07, length, 0.2), rot=(ang, 0, 0), bevel=-1)
    p.add("box", "bb_trim_d", (0, YB - 0.51, slope(YB - 0.5) + 0.02), (W + 0.62, 0.07, 0.2), bevel=-1)
    # dark brick chimney over the stove
    cx, cy = CHIMNEY
    zr = slope(cy)
    p.add("box", "bb_brick", (cx, cy, (zr + 5.0) / 2), (0.5, 0.5, 5.0 - zr + 0.2))
    p.add("box", "bb_brick", (cx, cy, 5.0), (0.64, 0.64, 0.14), bevel=-1)
    p.add("box", "charcoal", (cx, cy, 5.06), (0.32, 0.32, 0.06), bevel=-1)
    for z in (zr + 0.45, zr + 0.9):
        p.add("box", "charcoal", (cx, cy, z), (0.52, 0.52, 0.03), bevel=-1)  # mortar courses
    # door trims with a little pediment (the SwingDoor itself is added by Godot) and window frames
    x0, x1, dtop = DOOR
    p.add("box", "bb_trim", (DOOR_C, YF + 0.04, dtop + 0.09), (x1 - x0 + 0.36, 0.09, 0.18), bevel=-1)
    p.add("prism", "bb_trim", (DOOR_C, YF + 0.04, dtop + 0.18), (1, 0.09, 1),
          profile=[(-(x1 - x0) / 2 - 0.22, 0), ((x1 - x0) / 2 + 0.22, 0), (0, 0.24)])
    for xx in (x0 - 0.08, x1 + 0.08):
        p.add("box", "bb_trim", (xx, YF + 0.04, (FL + dtop) / 2), (0.15, 0.09, dtop - FL), bevel=-1)
    p.add("cyl", "brass", (x0 + 0.12, YF + 0.06, 1.35), (0.06, 0.06, 0.04), seg=6, rot=(math.pi / 2, 0, 0))  # plate on the jamb
    for w in WINDOWS:
        _frame(p, *w)
    # striped awning over the window and the door, on iron brackets, scalloped valance
    ax0, ax1 = -2.75, HW + 0.05
    az1, az0, ay1 = 3.55, 3.0, YF + 1.15
    aang = math.atan2(az1 - az0, ay1 - YF)
    alen = math.hypot(ay1 - YF, az1 - az0)
    stripes = 12
    sw3 = (ax1 - ax0) / stripes
    for i in range(stripes):
        xc = ax0 + sw3 * (i + 0.5)
        m = "bb_awn_r" if i % 2 == 0 else "bb_awn_c"
        p.add("box", m, (xc, (YF + ay1) / 2, (az0 + az1) / 2 + 0.04), (sw3 + 0.004, alen, 0.05), rot=(-aang, 0, 0), bevel=-1)
        p.add("box", m, (xc, ay1 + 0.02, az0 - 0.09), (sw3 + 0.004, 0.04, 0.22), bevel=-1)
        r = sw3 / 2
        scallop = [(r * math.cos(math.pi + math.pi * k / 4), r * 0.7 * math.sin(math.pi + math.pi * k / 4)) for k in range(5)]
        p.add("prism", m, (xc, ay1 + 0.02, az0 - 0.2), (1, 0.04, 1), profile=scallop)
    p.add("box", "bb_trim_d", ((ax0 + ax1) / 2, YF + 0.05, az1 + 0.05), (ax1 - ax0 + 0.1, 0.1, 0.12), bevel=-1)
    for bx in (ax0 + 0.15, ax1 - 0.15):
        p.add("box", "iron", (bx, (YF + ay1) / 2, (az0 + az1) / 2 - 0.08), (0.035, alen, 0.035), rot=(-aang, 0, 0), bevel=-1)
        p.add("box", "iron", (bx, YF + 0.3, az0 - 0.12), (0.035, 0.035, 0.75), rot=(0.7, 0, 0), bevel=-1)
    # raised porch: deck, skirting, steps before the door, railings, the pole post
    pw = W + 0.3
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.17, 0.23), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "bb_trim_d", (0, YP - 0.02, FL / 2 - 0.02), (pw, 0.06, FL - 0.04), bevel=-1)
    sw2 = 1.8
    for k in range(STEPS):
        h = FL * (k + 1) / (STEPS + 1)
        d = STEP_D * (STEPS - k)
        p.add("box", "wood_dark", (DOOR_C, YP + d / 2, h / 2), (sw2, d, h), bevel=-1)
        p.add("box", "wood_light", (DOOR_C, YP + d - 0.17, h - 0.025), (sw2 + 0.04, 0.34, 0.05), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "bb_trim_d", (DOOR_C + sgn * (sw2 / 2 + 0.05), YP + STEP_D * STEPS / 2, FL / 2), (0.1, STEP_D * STEPS, FL), bevel=-1)
    rx0, rx1 = -pw / 2 + 0.08, DOOR_C - sw2 / 2 - 0.08     # front railing between the pole post and the steps
    ry = YP - 0.1
    for xx in (rx1,):
        p.add("box", "bb_trim", (xx, ry, FL + 0.5), (0.12, 0.12, 1.0), bevel=-1)
        p.add("cone", "bb_trim", (xx, ry, FL + 1.06), (0.16, 0.16, 0.12), seg=4, rot=(0, 0, 0.785))
    for z in (FL + 0.12, FL + 0.92):
        p.add("box", "bb_trim", ((rx0 + rx1) / 2, ry, z), (rx1 - rx0, 0.08, 0.08), bevel=-1)
    n = 5
    for i in range(n):
        xx = rx0 + (rx1 - rx0) * (i + 0.5) / n
        p.add("cyl", "bb_trim", (xx, ry, FL + 0.52), (0.07, 0.07, 0.74), seg=6, taper=0.8)
    sx_ = -pw / 2 + 0.06   # side railing on the -x end
    for y in (YF + 0.15,):
        p.add("box", "bb_trim", (sx_, y, FL + 0.5), (0.1, 0.1, 1.0), bevel=-1)
    for z in (FL + 0.12, FL + 0.92):
        p.add("box", "bb_trim", (sx_, (YF + ry) / 2, z), (0.08, ry - YF, 0.08), bevel=-1)
    for i in range(3):
        p.add("cyl", "bb_trim", (sx_, YF + 0.45 + i * 0.4, FL + 0.52), (0.07, 0.07, 0.74), seg=6, taper=0.8)
    # pole post on the -x front corner, the barber pole on it
    px, py = -pw / 2 + 0.12, ry
    p.add("box", "bb_trim", (px, py, (FL + 1.55) / 2), (0.24, 0.24, 1.55 - FL))
    p.add("box", "bb_trim_d", (px, py, 1.55), (0.3, 0.3, 0.08), bevel=-1)
    _pole(p, px, py, 1.59)
    # dressing: lantern beside the shop window, bench under it, barrel, crates
    _lantern(p, ax1 - 0.35, YF + 0.32, 2.2)
    _bench(p, 1.45, YF + 0.42, FL, 1.7)
    _barrel(p, HW + 0.55, YF + 0.95)
    _crate(p, HW + 0.55, YF - 0.05, 0.0, 0.55, 0.2)
    # closed lean-to store on the +x side: board walls, small plank door, shed roof
    lx0, lx1, ly0, ly1 = SHED
    lz_in, lz_out = 2.85, 2.25
    ltop = lambda x: lz_in + (lz_out - lz_in) * (x - lx0) / (lx1 - lx0)
    _boards(p, rnd, False, lx1, ly0, ly1, 0.0, lambda y: lz_out, [], 1, bw=0.36)
    door = [(lx0 + 0.3, lx0 + 1.0, 0.0, 1.95)]
    _boards(p, rnd, True, ly1, lx0, lx1, 0.0, ltop, door, 1, bw=0.32)
    _boards(p, rnd, True, ly0, lx0, lx1, 0.0, ltop, [], -1, bw=0.32)
    p.add("box", "wood_dark", (lx0 + 0.65, ly1 - 0.03, 0.98), (0.7, 0.05, 1.95), bevel=-1)
    for z in (0.35, 1.6):
        p.add("box", "wood", (lx0 + 0.65, ly1 + 0.0, z), (0.72, 0.04, 0.1), bevel=-1)
    p.add("box", "wood", (lx0 + 0.65, ly1 + 0.0, 0.98), (0.1, 0.04, 1.3), rot=(0, 0.5, 0), bevel=-1)
    lang = math.atan2(lz_in - lz_out, lx1 - lx0)
    llen = math.hypot(lx1 - lx0 + 0.16, lz_in - lz_out)
    y = ly0 - 0.2
    while y < ly1 + 0.2 - 0.05:
        bw = min(rnd.uniform(0.36, 0.44), ly1 + 0.2 - y)
        p.add("box", rnd.choice(["bb_roof", "bb_roof_l"]), ((lx0 + lx1 + 0.16) / 2, y + bw / 2, (lz_in + lz_out) / 2 + 0.04),
              (llen, bw - 0.02, 0.07), rot=(0, lang, 0), bevel=-1)
        y += bw
    for xx in (0.6, 1.25):  # crates and a barrel against the back wall (the lot ends 0.6 m behind it)
        _crate(p, xx, YB - 0.33, 0.0, 0.55, rnd.uniform(-0.12, 0.12))
    _crate(p, 0.9, YB - 0.33, 0.55, 0.45, 0.25)
    _barrel(p, -1.6, YB - 0.33)
    ob = p.build()
    convert_refs.STYLE["town_barber"] = {}
    convert_refs.stylize(ob, "town_barber")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, 3.0)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h, _ in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -(YP + STEP_D * STEPS), "porch_y": FL, "ramp_in": True, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_BARBER", "center": g((SIGN[0], YF + 0.21, SIGN[1] + 0.02)), "size": [SIGN[2], SIGN[3]],
                 "normal": [0, 0, -1], "text_y": -0.1},
    }
    with open(os.path.join(OUT, "town_barber.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ shop props
_kit = lambda f: asset(f, family="building_kit")


def _bottle(p, x, y, z, h=0.24, r=0.08, mat="glass_amber"):
    p.add("cyl", mat, (x, y, z + h * 0.35), (r, r, h * 0.7), seg=6)
    p.add("cyl", mat, (x, y, z + h * 0.8), (r * 0.4, r * 0.4, h * 0.3), seg=5)
    p.add("cyl", "cap", (x, y, z + h * 0.97), (r * 0.45, r * 0.45, h * 0.06), seg=5)


def _towel(p, x, y, z, w=0.3, d=0.22, h=0.08, stripe="barber_red"):
    p.add("box", "white", (x, y, z + h / 2), (w, d, h))
    p.add("box", stripe, (x, y + d / 2 + 0.002, z + h * 0.6), (w, 0.006, h * 0.2), bevel=-1)


@_kit
def barber_chair2():
    """Red padded barber chair on a cream pedestal with a foot rest; seat faces +Y. Origin: floor centre."""
    p = Part("barber_chair2")
    p.add("cyl", "white", (0, 0, 0.04), (0.56, 0.56, 0.08), seg=10)
    p.add("cyl", "white", (0, 0, 0.25), (0.2, 0.2, 0.36), seg=8, taper=0.7)
    p.add("cyl", "metal", (0, 0, 0.45), (0.22, 0.22, 0.06), seg=8)
    p.add("box", "white", (0, 0, 0.5), (0.56, 0.56, 0.06))                   # seat frame
    p.add("box", "barber_red", (0, 0.02, 0.58), (0.5, 0.52, 0.12), bevel=0.04)  # cushion
    p.add("box", "metal", (0, -0.3, 0.6), (0.08, 0.05, 0.3), bevel=-1)                   # back stem
    p.add("box", "barber_red", (0, -0.25, 0.97), (0.5, 0.14, 0.74), rot=(-0.18, 0, 0), bevel=0.04)
    p.add("box", "white", (0, -0.2, 0.62), (0.52, 0.06, 0.05), rot=(-0.18, 0, 0), bevel=-1)  # piping
    p.add("box", "barber_red", (0, -0.34, 1.43), (0.28, 0.1, 0.16), rot=(-0.18, 0, 0), bevel=0.03)  # head rest
    p.add("box", "metal", (0, -0.32, 1.32), (0.05, 0.04, 0.16), rot=(-0.18, 0, 0), bevel=-1)
    for sx in (-1, 1):
        p.add("box", "white", (sx * 0.3, -0.02, 0.7), (0.06, 0.5, 0.06), bevel=-1)     # arm frame
        p.add("box", "wood_dark", (sx * 0.31, 0.0, 0.77), (0.09, 0.52, 0.05))          # arm rest
        p.add("box", "white", (sx * 0.3, 0.2, 0.66), (0.05, 0.05, 0.16), bevel=-1)
    p.add("box", "metal", (0, 0.38, 0.3), (0.42, 0.04, 0.3), rot=(0.5, 0, 0), bevel=-1)  # foot rest stem
    p.add("box", "metal", (0, 0.5, 0.16), (0.42, 0.2, 0.03), rot=(0.25, 0, 0), bevel=-1)
    p.add("box", "metal", (0.32, -0.05, 0.42), (0.05, 0.05, 0.2), rot=(0, 0.4, 0), bevel=-1)  # pump lever
    p.build()


@_kit
def barber_vanity():
    """Counter 2.6 x 0.55 x 0.9 m against a wall with two basins, brass taps, drawers, bottles, towels and a
    shaving mug; back at y = 0, front +Y. Origin: floor, middle of the back."""
    p = Part("barber_vanity")
    W2, D, H = 2.6, 0.55, 0.9
    p.add("box", "wood", (0, D / 2, H / 2 - 0.03), (W2, D - 0.04, H - 0.06))
    p.add("box", "wood_light", (0, D / 2 + 0.01, H - 0.025), (W2 + 0.06, D + 0.04, 0.05))
    p.add("box", "wood_dark", (0, D / 2, 0.04), (W2 - 0.04, D - 0.08, 0.08), bevel=-1)
    p.add("box", "wood_dark", (0, 0.02, H + 0.12), (W2, 0.04, 0.24))  # splash board
    for i in range(4):  # drawer and door fronts
        x = -W2 / 2 + W2 * (i + 0.5) / 4
        p.add("box", "wood_light", (x, D - 0.01, 0.62), (W2 / 4 - 0.1, 0.03, 0.2))
        p.add("box", "wood_light", (x, D - 0.01, 0.28), (W2 / 4 - 0.1, 0.03, 0.36))
        p.add("cyl", "brass", (x, D + 0.01, 0.62), (0.04, 0.04, 0.03), seg=6, rot=(math.pi / 2, 0, 0))
    for x in (-0.65, 0.65):
        p.add("cyl", "ceramic", (x, D / 2 + 0.02, H + 0.02), (0.46, 0.38, 0.1), seg=10, taper=1.1)
        p.add("cyl", "water", (x, D / 2 + 0.02, H + 0.07), (0.36, 0.28, 0.01), seg=10)
        p.add("cyl", "brass", (x, 0.1, H + 0.14), (0.04, 0.04, 0.22), seg=6)
        p.add("box", "brass", (x, 0.17, H + 0.24), (0.035, 0.16, 0.035), bevel=-1)
        p.add("box", "brass", (x, 0.25, H + 0.21), (0.03, 0.03, 0.06), bevel=-1)
    for x, h, m in ((-1.1, 0.22, "glass_amber"), (-0.98, 0.18, "glass"), (-0.2, 0.24, "glass_amber"), (0.0, 0.2, "glass"),
                    (0.14, 0.17, "glass_amber"), (1.1, 0.23, "glass")):
        _bottle(p, x, 0.12, H, h, 0.07, m)
    _towel(p, 1.05, 0.38, H, 0.3, 0.24, 0.1)
    _towel(p, 1.05, 0.38, H + 0.1, 0.28, 0.22, 0.08)
    p.add("cyl", "white", (-1.08, 0.36, H + 0.06), (0.11, 0.11, 0.12), seg=8)  # shaving mug
    p.add("cyl", "wood_light", (-1.08, 0.36, H + 0.16), (0.05, 0.05, 0.1), seg=6)
    p.add("sphere", "cream", (-1.08, 0.36, H + 0.23), (0.09, 0.09, 0.08), sub=1)
    p.add("box", "metal", (0.3, 0.38, H + 0.01), (0.2, 0.04, 0.015), rot=(0, 0, 0.3), bevel=-1)  # razor
    p.build()


@_kit
def barber_mirror():
    """Arched wall mirror 0.72 x 1.1 m in a dark frame; back at y = 0, origin on the floor under it
    (mirror from 1.18 m to 2.23 m, over the vanity splash board)."""
    p = Part("barber_mirror")
    w, h, z0, rise = 0.72, 0.75, 1.18, 0.3

    def outline(ww, hh, rr, zz):
        pts = [(-ww / 2, zz), (ww / 2, zz)]
        for i in range(9):
            t = math.pi * i / 8
            pts.append(((ww / 2) * math.cos(t), zz + hh + rr * math.sin(t)))
        return pts[:2] + pts[3:]
    p.add("prism", "wood_dark", (0, 0.025, 0), (1, 0.05, 1), profile=outline(w + 0.14, h, rise + 0.07, z0 - 0.07))
    p.add("prism", "mirror", (0, 0.055, 0), (1, 0.012, 1), profile=outline(w, h, rise, z0))
    p.add("box", "white", (0.15, 0.063, z0 + 0.65), (0.06, 0.004, 0.42), rot=(0, 0.5, 0), bevel=-1)  # glint
    p.add("box", "brass", (0, 0.05, z0 + h + rise + 0.1), (0.1, 0.04, 0.06), bevel=-1)
    p.build()


@_kit
def barber_wall_lamp():
    """Brass wall bracket with a glass lamp (glowing); back at y = 0, origin at the back plate."""
    p = Part("barber_wall_lamp")
    p.add("box", "brass", (0, 0.015, 0), (0.1, 0.03, 0.18), bevel=-1)
    p.add("box", "brass", (0, 0.12, -0.04), (0.03, 0.22, 0.03), bevel=-1)
    p.add("cyl", "brass", (0, 0.22, 0.0), (0.12, 0.12, 0.05), seg=8)
    p.add("cyl", "lamp_glow", (0, 0.22, 0.12), (0.12, 0.12, 0.2), seg=8, taper=0.8)
    p.add("cone", "iron", (0, 0.22, 0.29), (0.2, 0.2, 0.12), seg=8)
    p.build()


@_kit
def barber_shelf():
    """Open shelf 0.9 x 0.36 x 1.9 m with tonic bottles, jars and folded towels; front +Y.
    Origin: floor centre."""
    p = Part("barber_shelf")
    rnd = random.Random(5)
    Wd, D, H = 0.9, 0.36, 1.9
    for sx in (-1, 1):
        p.add("box", "wood_dark", (sx * (Wd / 2 - 0.03), 0, H / 2), (0.06, D, H))
    p.add("box", "wood_dark", (0, -D / 2 + 0.015, H / 2), (Wd, 0.03, H), bevel=-1)
    p.add("box", "wood_dark", (0, 0, H - 0.03), (Wd + 0.06, D + 0.04, 0.06))
    levels = (0.08, 0.5, 0.92, 1.34)
    for z in levels:
        p.add("box", "wood", (0, 0, z), (Wd - 0.08, D - 0.04, 0.04))
    for z in levels[1:]:
        x = -0.34
        while x < 0.32:
            m = rnd.choice(["glass_amber", "glass_amber", "glass", "liquid"])
            h = rnd.uniform(0.17, 0.26)
            _bottle(p, x, 0.02, z + 0.02, h, 0.08, m)
            x += rnd.uniform(0.12, 0.16)
    for k in range(3):  # folded towels on the bottom shelf
        _towel(p, -0.2, 0.0, 0.1 + k * 0.08, 0.32, 0.26, 0.08)
    for k in range(2):
        _towel(p, 0.2, 0.0, 0.1 + k * 0.08, 0.32, 0.26, 0.08)
    p.add("cyl", "ceramic", (0.25, 0.02, H + 0.08), (0.18, 0.18, 0.16), seg=8)  # jar on top
    p.build()


@_kit
def barber_towel_rail():
    """Wall rail with a red and a white towel; back at y = 0, origin at the rail height."""
    p = Part("barber_towel_rail")
    for x in (-0.4, 0.4):
        p.add("box", "wood_dark", (x, 0.04, 0), (0.06, 0.08, 0.1), bevel=-1)
    p.add("cyl", "brass", (0, 0.08, 0), (0.035, 0.035, 0.86), seg=6, rot=(0, math.pi / 2, 0))
    p.add("box", "barber_red", (-0.15, 0.09, -0.3), (0.4, 0.03, 0.6))
    p.add("box", "cream", (-0.15, 0.106, -0.52), (0.4, 0.005, 0.04), bevel=-1)
    p.add("box", "white", (0.22, 0.09, -0.22), (0.3, 0.03, 0.44))
    p.add("box", "barber_red", (0.22, 0.106, -0.38), (0.3, 0.005, 0.04), bevel=-1)
    p.build()


@_kit
def barber_rug():
    """Red rug 2.0 x 1.3 m with a cream border and a diamond; origin at its centre on the floor."""
    p = Part("barber_rug")
    p.add("box", "barber_red", (0, 0, 0.005), (2.0, 1.3, 0.01), bevel=-1)
    for y in (-0.52, 0.52):
        p.add("box", "cream", (0, y, 0.011), (1.76, 0.04, 0.005), bevel=-1)
    for x in (-0.86, 0.86):
        p.add("box", "cream", (x, 0, 0.011), (0.04, 1.08, 0.005), bevel=-1)
    p.add("box", "cream", (0, 0, 0.012), (0.5, 0.5, 0.005), rot=(0, 0, math.pi / 4), bevel=-1)
    p.add("box", "barber_red", (0, 0, 0.014), (0.36, 0.36, 0.005), rot=(0, 0, math.pi / 4), bevel=-1)
    p.add("box", "ochre", (0, 0, 0.016), (0.12, 0.12, 0.005), rot=(0, 0, math.pi / 4), bevel=-1)
    for x in (-1.02, 1.02):  # fringes
        for k in range(7):
            p.add("box", "cream", (x, -0.5 + k * 0.166, 0.004), (0.06, 0.02, 0.005), bevel=-1)
    p.build()


@_kit
def barber_stove():
    """Black pot-belly stove with a glowing door and a pipe up to 2.6 m; front +Y. Origin: floor centre."""
    p = Part("barber_stove")
    for a in range(4):
        aa = a * math.tau / 4 + math.pi / 4
        p.add("box", "charcoal", (math.cos(aa) * 0.2, math.sin(aa) * 0.2, 0.08), (0.06, 0.06, 0.16), bevel=-1)
    p.add("cyl", "charcoal", (0, 0, 0.2), (0.56, 0.56, 0.08), seg=10)
    p.add("lathe", "charcoal", (0, 0, 0), profile=[(0.24, 0.24), (0.32, 0.45), (0.3, 0.75), (0.22, 0.95), (0.0, 0.98)], seg=10)
    p.add("box", "iron", (0, 0.28, 0.52), (0.26, 0.06, 0.24))
    p.add("box", "lamp_glow", (0, 0.31, 0.52), (0.18, 0.02, 0.14), bevel=-1)
    for x in (-0.05, 0.05):
        p.add("box", "iron", (x, 0.325, 0.52), (0.02, 0.01, 0.16), bevel=-1)
    p.add("cyl", "charcoal", (0, 0, 1.0), (0.4, 0.4, 0.06), seg=10)
    p.add("cyl", "charcoal", (0, 0, 1.85), (0.16, 0.16, 1.7), seg=8)
    p.add("cyl", "charcoal", (0, 0, 1.25), (0.2, 0.2, 0.04), seg=8)
    p.add("cyl", "metal", (0.0, 0.3, 0.12), (0.18, 0.18, 0.2), seg=6)  # coal scuttle
    p.build()


@_kit
def barber_cabinet():
    """Small cabinet 0.6 x 0.45 x 0.8 m with a shaving bowl and brush, scissors and a strop; front +Y.
    Origin: floor centre."""
    p = Part("barber_cabinet")
    p.add("box", "wood", (0, 0, 0.4), (0.6, 0.45, 0.8))
    p.add("box", "wood_light", (0, 0, 0.82), (0.66, 0.5, 0.04))
    p.add("box", "wood_dark", (0, 0.23, 0.4), (0.5, 0.02, 0.6))
    for sgn in (-1, 1):
        p.add("box", "wood_light", (0, 0.24, 0.4), (0.5, 0.02, 0.05), rot=(0, sgn * 0.88, 0), bevel=-1)
    p.add("cyl", "metal", (-0.1, 0.0, 0.88), (0.24, 0.24, 0.08), seg=8, taper=1.3)  # bowl
    p.add("cyl", "cream", (-0.1, 0.0, 0.92), (0.2, 0.2, 0.02), seg=8)
    p.add("cyl", "wood_light", (0.08, 0.06, 0.88), (0.05, 0.05, 0.1), seg=6)       # brush
    p.add("sphere", "cream", (0.08, 0.06, 0.96), (0.08, 0.08, 0.08), sub=1)
    for sgn in (-1, 1):  # scissors lying open
        p.add("box", "metal", (0.16 + sgn * 0.03, -0.1, 0.85), (0.03, 0.18, 0.01), rot=(0, 0, sgn * 0.25), bevel=-1)
    p.add("box", "leather", (0.29, 0.0, 0.55), (0.02, 0.06, 0.5), bevel=-1)  # strop on the side
    p.build()


@_kit
def barber_washroom():
    """Washroom corner 1.3 x 1.5 m: plank partitions 2.2 m high with an opening on the back, a washstand
    and a commode. Origin: floor at the room corner it fills; the partitions run along +x (to 1.3) and -y
    (to -1.5), so in Godot it sits at the interior's front -x corner with no rotation."""
    p = Part("barber_washroom")
    rnd = random.Random(9)
    WX, WY, H, T = 1.3, 1.5, 2.2, 0.06
    O0, O1 = 0.5, 1.2  # opening along the back partition (x)
    def planks(along_x, fixed, s0, s1):
        s = s0
        while s < s1 - 0.03:
            b = min(s + rnd.uniform(0.17, 0.23), s1)
            m = rnd.choice(["wood", "wood_light", "wood"])
            if along_x:
                p.add("box", m, ((s + b) / 2, fixed, H / 2), (b - s - 0.008, T, H), bevel=-1)
            else:
                p.add("box", m, (fixed, (s + b) / 2, H / 2), (T, b - s - 0.008, H), bevel=-1)
            s = b
    planks(False, WX, -WY, 0.0)
    planks(True, -WY, 0.0, O0)
    planks(True, -WY, O1, WX)
    for x0, x1 in ((0.0, O0), (O1, WX)):
        p.add("box", "wood_dark", ((x0 + x1) / 2, -WY, H + 0.03), (x1 - x0 + 0.04, T + 0.04, 0.06), bevel=-1)
    p.add("box", "wood_dark", (WX, -WY / 2, H + 0.03), (T + 0.04, WY + 0.04, 0.06), bevel=-1)
    p.add("box", "wood_dark", ((O0 + O1) / 2, -WY, H - 0.1), (O1 - O0, T + 0.02, 0.2), bevel=-1)  # lintel
    for x in (O0, O1):
        p.add("box", "wood_dark", (x, -WY, (H - 0.2) / 2), (0.06, T + 0.04, H - 0.2), bevel=-1)
    p.add("cyl", "brass", ((O0 + O1) / 2, -WY - 0.02, H - 0.24), (0.025, 0.025, O1 - O0), seg=5, rot=(0, math.pi / 2, 0))
    p.add("box", "barber_red", (O0 + 0.12, -WY - 0.03, 1.0), (0.2, 0.03, 1.7))  # drawn curtain
    # washstand under the window and a commode in the corner
    p.add("box", "wood", (0.95, -0.24, 0.38), (0.5, 0.4, 0.76))
    p.add("cyl", "ceramic", (0.95, -0.24, 0.8), (0.36, 0.3, 0.1), seg=8, taper=1.15)
    p.add("cyl", "ceramic", (0.82, -0.12, 0.92), (0.1, 0.1, 0.18), seg=6, taper=0.7)  # pitcher
    p.add("box", "wood_light", (0.28, -0.45, 0.22), (0.46, 0.5, 0.44))
    p.add("box", "wood_dark", (0.28, -0.45, 0.46), (0.5, 0.54, 0.05))
    p.add("cyl", "ceramic", (0.28, -0.5, 0.5), (0.34, 0.3, 0.04), seg=8)
    p.add("box", "wood_dark", (0.28, -0.13, 0.75), (0.46, 0.1, 0.5))   # cistern box on the wall
    p.add("box", "brass", (0.48, -0.08, 0.92), (0.03, 0.03, 0.15), bevel=-1)
    p.add("box", "white", (0.08, -0.95, 1.4), (0.03, 0.3, 0.45))       # towel on the side wall
    p.build()
