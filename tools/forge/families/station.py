"""Dusty Spur station (owner's concept sheet "GARE DUSTY SPUR", 2026-12-11), on the station lot.

Barn-red plank depot under a gable roof (ridge along x), a front cross gable carrying the sign board
(Label3D keys SIGN_STATION / SIGN_STATION_SMALL) over a little locomotive, a clock tower with a
pyramid roof and a rooster weather vane, two stovepipes, a covered front porch on braced posts with
benches, barrels, trunks and a notice board, and a platform canopy along the back (the rails side).
The clock hands are their own nodes (ClockHour, ClockMinute; Building turns them with the game clock).
Finished with the town style pass. Writes assets/models/town_depot.json.
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
Keep the back (canopy) above y = -4.0: the robbery platform stands 4.6 m behind the origin.
"""
import json, math, os, random, sys
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "sn_red": "8E3E2B", "sn_red_d": "78331F", "sn_red_l": "9E4A34",
    "sn_trim": "B08454", "sn_trim_d": "8E6640",
    "sn_roof": "5E4436", "sn_roof_l": "6E5040", "sn_sign": "D8C39A", "sn_clock": "EFE3C8",
})
REDS = ["sn_red", "sn_red", "sn_red_d", "sn_red_l"]

W, HW = 10.0, 5.0
YF, YB = 2.4, -3.0
FL = 0.45
EAVE, RIDGE = 3.7, 5.5
YP = 4.4                  # front porch edge
YC = -4.0                 # back canopy edge (platform side)
DOOR = (-0.7, 0.7, 2.85)  # x0, x1, top (double door under the cross gable)
WINDOWS = [("front", 2.3, 1.9, 1.0, 1.3), ("front", -2.3, 1.9, 1.0, 1.3), ("front", -4.0, 1.9, 0.8, 1.3),
           ("back", 3.2, 1.9, 1.0, 1.3), ("back", -3.2, 1.9, 1.0, 1.3),
           ("left", 0.6, 1.9, 1.0, 1.3), ("left", -1.6, 1.9, 1.0, 1.3),
           ("right", 0.6, 1.9, 1.0, 1.3), ("right", -1.6, 1.9, 1.0, 1.3)]
GX, GTOP = 2.7, 6.4       # cross gable half width and apex
SIGN = (0.0, 4.55, 4.0, 1.4)
SY = YF + 0.58             # sign plane, in front of the cross gable bargeboards
TOWER = (0.0, -0.3, 1.7)  # x, y, side
CLOCK_Z = 7.25


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None, mats=REDS):
    z = z0
    while z < z1 - 0.03:
        h = min(rnd.uniform(0.22, 0.27), z1 - z)
        a0, a1 = span(z + h / 2) if span else (s0, s1)
        segs, s = [], a0
        for h0, h1, hz0, hz1 in sorted(holes):
            if hz0 < z + h and z < hz1:
                if h0 > s:
                    segs.append((s, min(h0, a1)))
                s = max(s, h1)
        segs.append((s, a1))
        for a, b in segs:
            if b - a < 0.05:
                continue
            d = 0.09 + rnd.uniform(-0.015, 0.012)
            c = fixed - out * d / 2
            m = rnd.choice(mats)
            if along_x:
                p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
            else:
                p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)
        z += h


def _frame(p, side, a, zc, w, h):
    if side in ("front", "back"):
        y = YF + 0.03 if side == "front" else YB - 0.03
        put = lambda u, z, sx, sz, d=0.07, m="sn_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="sn_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.07, w + 0.3, 0.14)
    put(0, zc - h / 2 - 0.05, w + 0.34, 0.1, 0.14, "sn_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.22)
    put(0, zc, 0.05, h, 0.04, "sn_trim_d")
    put(0, zc + h * 0.1, w, 0.05, 0.04, "sn_trim_d")


def _roof_x(p, rnd, x0, x1, yc, half, eave, ridge, ov=0.45):
    """Gable roof, ridge along x at y = yc: board strips down both slopes, fascia, ridge cap."""
    ang = math.atan2(ridge - eave, half)
    slope = math.hypot(half + ov, (ridge - eave) * (half + ov) / half)
    for sgn in (-1, 1):
        x = x0 - ov
        while x < x1 + ov - 0.05:
            bw = min(rnd.uniform(0.32, 0.42), x1 + ov - x)
            ym = yc + sgn * (half + ov) / 2
            zm = ridge - (ridge - eave) * (half + ov) / 2 / half + 0.17 + rnd.uniform(-0.01, 0.01)
            p.add("box", rnd.choice(["sn_roof", "sn_roof", "sn_roof_l"]), (x + bw / 2, ym, zm), (bw - 0.02, slope, 0.08),
                  rot=(-sgn * ang, 0, 0), bevel=-1)
            x += bw
        p.add("box", "sn_trim_d", ((x0 + x1) / 2, yc + sgn * (half + ov), eave - ov * (ridge - eave) / half + 0.12),
              (x1 - x0 + 2 * ov, 0.07, 0.22), bevel=-1)
    p.add("box", "sn_trim_d", ((x0 + x1) / 2, yc, ridge + 0.26), (x1 - x0 + 2 * ov, 0.3, 0.12), bevel=-1)


def _roof_y(p, rnd, xc, y0, y1, half, eave, ridge, ov=0.35):
    """Gable roof, ridge along y at x = xc (the front cross gable)."""
    ang = math.atan2(ridge - eave, half)
    slope = math.hypot(half + ov, (ridge - eave) * (half + ov) / half)
    for sgn in (-1, 1):
        y = y0
        while y < y1 - 0.05:
            bw = min(rnd.uniform(0.32, 0.42), y1 - y)
            xm = xc + sgn * (half + ov) / 2
            zm = ridge - (ridge - eave) * (half + ov) / 2 / half + 0.18 + rnd.uniform(-0.01, 0.01)
            p.add("box", rnd.choice(["sn_roof", "sn_roof_l"]), (xm, y + bw / 2, zm), (slope, bw - 0.02, 0.08),
                  rot=(0, sgn * ang, 0), bevel=-1)
            y += bw
        p.add("box", "sn_trim_d", (xc + sgn * (half + ov) / 2, y1 + 0.03, ridge - (ridge - eave) * (half + ov) / 2 / half + 0.12),
              (slope, 0.07, 0.24), rot=(0, sgn * ang, 0), bevel=-1)


def _lantern(p, x, y, z):
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.22), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, y, z - 0.14), (0.08, 0.08, 0.06), bevel=-1)


def _bench(p, x, y, z, length=1.6):
    p.add("box", "wood_light", (x, y, z + 0.44), (length, 0.4, 0.06))
    p.add("box", "wood", (x, y - 0.18, z + 0.75), (length, 0.05, 0.3), bevel=-1)
    for dx in (-length / 2 + 0.15, length / 2 - 0.15):
        p.add("box", "wood_dark", (x + dx, y, z + 0.22), (0.07, 0.36, 0.44), bevel=-1)


def _trunk(p, x, y, z, w, d, h, rot=0.0):
    p.add("box", "leather", (x, y, z + h / 2), (w, d, h), rot=(0, 0, rot))
    for dx in (-w / 3, w / 3):
        c, s = math.cos(rot), math.sin(rot)
        p.add("box", "wood_dark", (x + c * dx, y + s * dx, z + h / 2), (0.06, d + 0.02, h + 0.02), rot=(0, 0, rot), bevel=-1)
    p.add("box", "brass", (x, y, z + h * 0.7), (0.08, d + 0.03, 0.06), rot=(0, 0, rot), bevel=-1)


@asset(family="town", budget=12000)
def town_depot():
    rnd = random.Random(1869)
    p = Part("town_depot")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)
    yc = (YF + YB) / 2
    # walls; the side walls carry the main gables (ridge along x)
    _planks(p, rnd, True, YF, -HW, HW, FL - 0.3, EAVE, _holes("front"), 1)
    _planks(p, rnd, True, YB, -HW, HW, FL - 0.3, EAVE, _holes("back"), -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _planks(p, rnd, False, sgn * HW, YB, YF, FL - 0.3, EAVE, _holes(side), sgn)
        _planks(p, rnd, False, sgn * HW, YB, YF, EAVE, RIDGE - 0.12, [], sgn,
                span=lambda z: (yc - max(0.0, (RIDGE - z) / (RIDGE - EAVE)) * (YF - YB) / 2, yc + max(0.0, (RIDGE - z) / (RIDGE - EAVE)) * (YF - YB) / 2))
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "sn_trim", (x, y, (FL - 0.3 + EAVE) / 2), (0.18, 0.18, EAVE - FL + 0.3))
    for y in (YF + 0.05, YB - 0.05):
        p.add("box", "sn_trim_d", (0, y, EAVE), (W + 0.2, 0.14, 0.18), bevel=-1)
    _roof_x(p, rnd, -HW, HW, yc, (YF - YB) / 2, EAVE, RIDGE)
    # front cross gable: plank pediment, its roof back to the main ridge, the sign
    _planks(p, rnd, True, YF + 0.02, -GX, GX, EAVE, GTOP - 0.12, [], 1,
            span=lambda z: (-GX * max(0.0, (GTOP - z) / (GTOP - EAVE)), GX * max(0.0, (GTOP - z) / (GTOP - EAVE))))
    _roof_y(p, rnd, 0.0, yc, YF + 0.45, GX, EAVE, GTOP)
    sx, sz, sw, sh = SIGN
    p.add("box", "sn_sign", (sx, SY - 0.04, sz), (sw, 0.07, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "wood_dark", (sx, SY, sz + dz), (sw + 0.16, 0.08, 0.1), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "wood_dark", (sx + dx, SY, sz), (0.1, 0.08, sh + 0.16), bevel=-1)
    for dx in (-1.2, 1.2):  # hangers to the gable
        p.add("box", "wood_dark", (dx, (SY + YF) / 2, sz + sh / 2 + 0.1), (0.08, SY - YF, 0.08), bevel=-1)
    ly, lz = SY + 0.01, sz - sh / 2 + 0.22  # little locomotive under the name
    p.add("box", "charcoal", (0.05, ly, lz), (0.5, 0.03, 0.16), bevel=-1)
    p.add("box", "charcoal", (0.38, ly, lz + 0.06), (0.18, 0.03, 0.26), bevel=-1)
    p.add("box", "charcoal", (-0.12, ly, lz + 0.14), (0.07, 0.03, 0.14), bevel=-1)
    for dx in (-0.12, 0.08, 0.3):
        p.add("cyl", "charcoal", (dx, ly, lz - 0.1), (0.1, 0.1, 0.03), seg=8, rot=(math.pi / 2, 0, 0))
    p.add("box", "charcoal", (-0.3, ly, lz - 0.08), (0.14, 0.03, 0.06), rot=(0, 0.6, 0), bevel=-1)
    # clock tower on the ridge: planked box, clock faces front and back, pyramid roof, rooster vane
    tx, ty, ts = TOWER
    zt0, zt1 = RIDGE - 0.4, 8.0
    for sgn in (-1, 1):
        _planks(p, rnd, True, ty + sgn * ts / 2, tx - ts / 2, tx + ts / 2, zt0, zt1, [], sgn)
        _planks(p, rnd, False, tx + sgn * ts / 2, ty - ts / 2, ty + ts / 2, zt0, zt1, [], sgn)
    for dx in (-1, 1):
        for dy in (-1, 1):
            p.add("box", "sn_trim", (tx + dx * ts / 2, ty + dy * ts / 2, (zt0 + zt1) / 2), (0.14, 0.14, zt1 - zt0), bevel=-1)
    p.add("box", "sn_trim_d", (tx, ty, zt1 + 0.05), (ts + 0.3, ts + 0.3, 0.14), bevel=-1)
    p.add("cone", "sn_roof", (tx, ty, zt1 + 0.62), (ts * 1.55, ts * 1.55, 1.0), seg=4, rot=(0, 0, math.pi / 4))
    for sgn in (-1, 1):  # clock faces with a frame and hour marks
        cy = ty + sgn * (ts / 2 + 0.03)
        p.add("cyl", "sn_trim_d", (tx, cy, CLOCK_Z), (1.15, 1.15, 0.06), seg=12, rot=(math.pi / 2, 0, 0))
        p.add("cyl", "sn_clock", (tx, cy + sgn * 0.035, CLOCK_Z), (0.98, 0.98, 0.04), seg=12, rot=(math.pi / 2, 0, 0))
        for k in range(12):
            a = k * math.tau / 12
            p.add("box", "charcoal", (tx + 0.4 * math.cos(a), cy + sgn * 0.06, CLOCK_Z + 0.4 * math.sin(a)),
                  (0.05 if k % 3 else 0.09, 0.01, 0.05 if k % 3 else 0.09), bevel=-1)
    vz = zt1 + 1.1
    p.add("cyl", "iron", (tx, ty, vz + 0.4), (0.04, 0.04, 0.8), seg=6)
    p.add("box", "iron", (tx, ty, vz + 0.45), (0.7, 0.03, 0.03), bevel=-1)
    p.add("box", "iron", (tx, ty, vz + 0.45), (0.03, 0.7, 0.03), bevel=-1)
    p.add("box", "iron", (tx, ty, vz + 0.85), (0.5, 0.03, 0.05), bevel=-1)        # arrow shaft
    p.add("cone", "iron", (tx + 0.3, ty, vz + 0.85), (0.14, 0.03, 0.14), seg=3, rot=(0, math.pi / 2, 0))
    p.add("box", "iron", (tx - 0.05, ty, vz + 1.0), (0.26, 0.03, 0.2), bevel=-1)  # rooster body
    p.add("box", "iron", (tx + 0.1, ty, vz + 1.17), (0.08, 0.03, 0.16), bevel=-1)  # neck and head
    p.add("box", "brick", (tx + 0.13, ty, vz + 1.27), (0.05, 0.035, 0.05), bevel=-1)  # comb
    p.add("box", "iron", (tx - 0.22, ty, vz + 1.12), (0.1, 0.03, 0.22), rot=(0, -0.5, 0), bevel=-1)  # tail
    # two stovepipes
    for cx, cy in ((-3.6, -1.6), (3.4, -1.9)):
        zr = RIDGE - (RIDGE - EAVE) * abs(cy - yc) / ((YF - YB) / 2)
        p.add("cyl", "iron", (cx, cy, zr + 0.6), (0.24, 0.24, 1.4), seg=8)
        p.add("cyl", "iron", (cx, cy, zr + 1.32), (0.32, 0.32, 0.08), seg=8)
        p.add("cone", "iron", (cx, cy, zr + 1.52), (0.44, 0.44, 0.2), seg=8)
    # door and window trims; decorative doors on the platform side
    x0, x1, top = DOOR
    p.add("box", "sn_trim", (0, YF + 0.03, top + 0.08), (x1 - x0 + 0.34, 0.08, 0.16), bevel=-1)
    for x in (x0 - 0.08, x1 + 0.08):
        p.add("box", "sn_trim", (x, YF + 0.03, (FL + top) / 2), (0.14, 0.08, top - FL), bevel=-1)
    for w in WINDOWS:
        _frame(p, *w)
    for bx in (-0.9, 0.9):
        p.add("box", "sn_trim", (bx, YB - 0.03, 1.75), (1.1, 0.06, 2.5), bevel=-1)
        for i in range(3):
            p.add("box", "wood", (bx - 0.34 + i * 0.34, YB - 0.07, 1.68), (0.3, 0.04, 2.3), bevel=-1)
        p.add("box", "sn_trim_d", (bx, YB - 0.08, 2.1), (0.7, 0.05, 0.5), bevel=-1)  # transom panel
    # front porch: frame, deck, posts with braces, beam, lean-to roof
    pw = W + 0.6
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.16, 0.22), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    py, ptop = YP - 0.15, 3.15
    posts = (-pw / 2 + 0.12, -3.0, -1.0, 1.0, 3.0, pw / 2 - 0.12)
    for px in posts:
        p.add("box", "sn_trim", (px, py, (FL + ptop) / 2), (0.18, 0.18, ptop - FL))
        p.add("box", "sn_trim_d", (px, py, FL + 0.05), (0.24, 0.24, 0.1), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.3) < pw / 2:
                p.add("box", "sn_trim_d", (px + d * 0.22, py, ptop - 0.22), (0.07, 0.08, 0.55), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "sn_trim_d", (px, py - 0.2, ptop - 0.2), (0.07, 0.07, 0.6), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "sn_trim", (0, py, ptop + 0.1), (pw + 0.1, 0.2, 0.2), bevel=-1)
    pang = math.atan2(EAVE - 3.25, YP + 0.3 - YF)
    x = -pw / 2 - 0.15
    while x < pw / 2 + 0.15 - 0.05:
        bw = min(rnd.uniform(0.3, 0.38), pw / 2 + 0.15 - x)
        p.add("box", rnd.choice(["sn_roof", "sn_roof_l"]), (x + bw / 2, (YF + YP + 0.3) / 2, 3.47 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, YP + 0.3 - YF, 0.07), rot=(-pang, 0, 0), bevel=-1)
        x += bw
    # platform canopy along the back: posts on the ground, lean-to roof
    cy = YC + 0.15
    for px in (-HW, -1.7, 1.7, HW):
        p.add("box", "sn_trim", (px, cy, 1.6), (0.18, 0.18, 3.2))
        p.add("box", "sn_trim_d", (px, cy + 0.2, 2.95), (0.07, 0.07, 0.6), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "sn_trim", (0, cy, 3.25), (W + 0.3, 0.2, 0.2), bevel=-1)
    cang = math.atan2(EAVE - 3.35, YB - YC + 0.3)
    x = -HW - 0.2
    while x < HW + 0.2 - 0.05:
        bw = min(rnd.uniform(0.3, 0.38), HW + 0.2 - x)
        p.add("box", rnd.choice(["sn_roof", "sn_roof_l"]), (x + bw / 2, (YB + YC - 0.3) / 2, 3.55), (bw - 0.02, YB - YC + 0.3, 0.07),
              rot=(cang, 0, 0), bevel=-1)
        x += bw
    # dressing: lanterns, benches, barrel, trunks, notice board with timetables
    for lx in (posts[1], posts[4]):
        _lantern(p, lx, py - 0.12, 2.35)
    _lantern(p, x0 - 0.45, YF + 0.15, 2.3)
    _lantern(p, x1 + 0.45, YF + 0.15, 2.3)
    _bench(p, -2.3, YF + 0.45, FL)
    _bench(p, 2.3, YF + 0.45, FL)
    p.add("cyl", "wood_light", (4.5, YF + 0.55, FL + 0.45), (0.56, 0.56, 0.9), seg=10, taper=0.92)
    for dz in (0.12, 0.78):
        p.add("cyl", "iron", (4.5, YF + 0.55, FL + dz), (0.58, 0.58, 0.05), seg=10)
    _trunk(p, -4.5, YF + 0.55, FL, 0.8, 0.5, 0.5, 0.1)
    _trunk(p, -4.45, YF + 0.55, FL + 0.5, 0.6, 0.42, 0.36, -0.15)
    _bench(p, 2.5, YC + 0.6, 0.0, 1.8)
    _trunk(p, -2.8, YC + 0.65, 0.0, 0.8, 0.5, 0.5, 0.2)
    p.add("box", "wood_dark", (3.75, YF + 0.04, 1.9), (1.1, 0.04, 0.8))
    for i, (dx, dz) in enumerate(((-0.28, 0.12), (0.05, 0.16), (0.32, 0.08), (-0.15, -0.18), (0.25, -0.2))):
        p.add("box", "paper" if i % 2 else "cream", (3.75 + dx, YF + 0.07, 1.9 + dz), (0.24, 0.01, 0.3), rot=(0, rnd.uniform(-0.1, 0.1), 0), bevel=-1)
        p.add("box", "charcoal", (3.75 + dx, YF + 0.08, 1.9 + dz + 0.08), (0.16, 0.005, 0.03), bevel=-1)
    ob = p.build()
    convert_refs.STYLE["town_depot"] = {}
    convert_refs.stylize(ob, "town_depot")
    # clock hands: own nodes pivoting on the clock centre (front face only)
    cy = ty + ts / 2 + 0.1
    for name, length, width in (("ClockHour", 0.26, 0.06), ("ClockMinute", 0.38, 0.04)):
        h = Part(name)
        h.add("box", "charcoal", (tx, cy, CLOCK_Z + length / 2 - 0.04), (width, 0.02, length), bevel=-1)
        ho = h.build(origin=(tx, cy, CLOCK_Z))
        convert_refs.stylize(ho, "town_depot")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, 3.5)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -YP, "porch_y": FL, "ramp_in": False, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_STATION", "text_y": 0.14,
                 "center": g((SIGN[0], SY + 0.01, SIGN[1] + 0.05)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_depot.json"), "w") as f:
        json.dump(info, f, indent=1)
