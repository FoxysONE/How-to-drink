"""Sheriff's office (owner's concept sheet "BUREAU DU SHERIF", 2026-12-11), on the north-row sheriff lot.

Barn-red plank office under a shed roof falling to the back, a stepped false front carrying the sign
board (Label3D key SIGN_SHERIFF) and a gold star, a raised porch with a lean-to roof on braced posts,
a barred window left of the star door and a plain one right of it, side and back windows, a
stovepipe, lanterns, a bench, barrels, a crate and a wanted poster. Finished with the town style
pass. Writes assets/models/town_sheriff2.json. Also builds the office props (jail_cage, gun_rack,
bull_skull, key_ring, coat_hooks) so the shared generator stays untouched.
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "sh_red": "8A3B2A", "sh_red_d": "74311F", "sh_red_l": "9C4733",
    "sh_trim": "B08454", "sh_trim_d": "8A6340",
    "sh_roof": "5C4A3E", "sh_roof_l": "6C574A", "sh_sign": "C89A62", "sh_stone": "8C8478", "bone": "E6DCC4",
})
REDS = ["sh_red", "sh_red", "sh_red_d", "sh_red_l"]

W, HW = 7.0, 3.5
YF, YB = 1.05, -4.55
FL = 0.45
EAVE_F, EAVE_B = 3.75, 3.2   # shed roof falls to the back
YP = 2.85                    # porch edge (the old office's porch line)
DOOR = (-0.55, 0.55, 2.7)    # x0, x1, top (absolute)
# (side, along, z centre, width, height, barred)
WINDOWS = [("front", 1.95, 1.85, 1.1, 1.3, True), ("front", -1.95, 1.85, 1.0, 1.3, False),
           ("left", -0.9, 1.9, 0.9, 1.0, True), ("right", -0.9, 1.9, 0.9, 1.0, False),
           ("back", 0.6, 2.0, 0.9, 0.9, True)]
SIGN = (0.0, 4.6, 3.6, 1.3)   # x, z centre, width, height
FRONT_STEPS = [(HW, 4.85), (2.5, 5.55), (1.35, 5.95)]  # (half width, top z) of the stepped false front
POSTER = (3.0, 1.8)


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h, _ in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None, top=None, mats=REDS):
    """Horizontal planks; span(zc) clips a row (false-front steps); top(a) cuts a sloped edge."""
    z = z0
    while z < z1 - 0.03:
        h = min(rnd.uniform(0.22, 0.27), z1 - z)
        a0, a1 = span(z + h / 2) if span else (s0, s1)
        if a1 - a0 < 0.05:
            z += h
            continue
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
            if top:  # sloped wall top: shorten the row to where the roof line still clears it
                lo_top = min(top(a), top(b))
                if z + h > lo_top + 0.01:
                    # split into short pieces that follow the slope
                    n = max(1, int((b - a) / 0.5))
                    for i in range(n):
                        pa, pb = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
                        t = min(top(pa), top(pb))
                        if t - z > 0.05:
                            _plank(p, rnd, along_x, fixed, out, pa, pb, z, min(h, t - z))
                    continue
            _plank(p, rnd, along_x, fixed, out, a, b, z, h)
        z += h


def _plank(p, rnd, along_x, fixed, out, a, b, z, h, mats=REDS):
    d = 0.09 + rnd.uniform(-0.015, 0.012)
    c = fixed - out * d / 2
    m = rnd.choice(mats)
    if along_x:
        p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
    else:
        p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)


def _frame(p, side, a, zc, w, h, barred):
    if side in ("front", "back"):
        y = YF + 0.03 if side == "front" else YB - 0.03
        o = 1 if side == "front" else -1
        put = lambda u, z, sx, sz, d=0.07, m="sh_trim", off=0.0: p.add("box", m, (a + u, y + o * off, z), (sx, d, sz), bevel=-1)
        bar = lambda u: p.add("cyl", "iron", (a + u, y - o * 0.02, zc), (0.035, 0.035, h), seg=4)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="sh_trim", off=0.0: p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
        bar = lambda u: p.add("cyl", "iron", (x, a + u, zc), (0.035, 0.035, h), seg=4)
    put(0, zc + h / 2 + 0.08, w + 0.32, 0.16)
    put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, 0.16, "sh_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.22)
    if barred:
        for i in range(5):
            bar(-w / 2 + w * (i + 0.5) / 5)
    else:
        put(0, zc, 0.05, h, 0.04, "sh_trim_d")
        put(0, zc + h * 0.08, w, 0.05, 0.04, "sh_trim_d")


def _star(p, x, y, z, r, mat="gold", depth=0.06, rot=(0, 0, 0)):
    pts = []
    for k in range(10):
        a = math.pi / 2 + k * math.pi / 5
        rr = r if k % 2 == 0 else r * 0.45
        pts.append((rr * math.cos(a), rr * math.sin(a)))
    p.add("prism", mat, (x, y, z), (1, depth, 1), rot=rot, profile=pts)


def _lantern(p, x, y, z, bracket=0.0):
    if bracket:
        p.add("box", "iron", (x, y - bracket / 2, z + 0.42), (0.04, bracket, 0.04), bevel=-1)
        p.add("box", "iron", (x, y, z + 0.36), (0.02, 0.02, 0.12), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.24), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, y, z - 0.15), (0.1, 0.1, 0.06), bevel=-1)


def _barrel(p, x, y, z=0.0):
    p.add("cyl", "wood_light", (x, y, z + 0.45), (0.58, 0.58, 0.9), seg=10, taper=0.92)
    for dz in (0.14, 0.76):
        p.add("cyl", "iron", (x, y, z + dz), (0.6, 0.6, 0.05), seg=10)


def _crate(p, x, y, z, s, rot=0.0):
    p.add("box", "wood_light", (x, y, z + s / 2), (s, s, s), rot=(0, 0, rot))
    p.add("box", "wood_dark", (x, y, z + s / 2), (s + 0.02, s * 0.2, s + 0.02), rot=(0, 0, rot), bevel=-1)


@asset(family="town", budget=9000)
def town_sheriff2():
    rnd = random.Random(1877)
    p = Part("town_sheriff2")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    p.add("box", "sh_stone", (0, (YF + YB) / 2, 0.12), (W + 0.3, YF - YB + 0.3, 0.24))     # footing
    slope = lambda y: EAVE_B + (EAVE_F - EAVE_B) * (y - YB) / (YF - YB)
    # false front: full-width wall up to the steps, clipped row by row
    def front_span(z):
        hw = 0.0
        for half, top in FRONT_STEPS:
            if z < top:
                hw = max(hw, half)
        return -hw, hw
    _planks(p, rnd, True, YF, -HW, HW, FL - 0.3, FRONT_STEPS[-1][1], _holes("front"), 1, span=front_span)
    for half, top in FRONT_STEPS:  # cap boards along each step
        p.add("box", "sh_trim", (0, YF + 0.0, top + 0.06), (2 * half + 0.24, 0.3, 0.12), bevel=-1)
        for sgn in (-1, 1):
            p.add("box", "sh_trim", (sgn * (half + 0.04), YF - 0.02, top - 0.45), (0.14, 0.2, 0.9), bevel=-1)
    _star(p, 0.0, YF + 0.02, FRONT_STEPS[-1][1] + 0.48, 0.42, depth=0.1)
    p.add("box", "sh_trim_d", (0, YF - 0.01, FRONT_STEPS[-1][1] + 0.14), (0.12, 0.08, 0.24), bevel=-1)
    # side and back walls under the shed roof
    _planks(p, rnd, True, YB, -HW, HW, FL - 0.3, EAVE_B, _holes("back"), -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _planks(p, rnd, False, sgn * HW, YB, YF, FL - 0.3, EAVE_F, _holes(side), sgn, top=slope)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "sh_trim", (x, y, (FL - 0.3 + slope(y)) / 2), (0.18, 0.18, slope(y) - FL + 0.3))
    p.add("box", "sh_trim_d", (0, YB - 0.05, EAVE_B), (W + 0.2, 0.14, 0.16), bevel=-1)
    # shed roof: boards running front to back, fascia at the back and sides
    ang = math.atan2(EAVE_F - EAVE_B, YF - YB)
    length = math.hypot(YF - YB + 0.55, EAVE_F - EAVE_B)
    ym = (YF + YB - 0.55) / 2
    x = -HW - 0.3
    while x < HW + 0.3 - 0.05:
        bw = min(rnd.uniform(0.34, 0.44), HW + 0.3 - x)
        p.add("box", rnd.choice(["sh_roof", "sh_roof", "sh_roof_l"]), (x + bw / 2, ym, slope(ym) + 0.1 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, length, 0.08), rot=(ang, 0, 0), bevel=-1)
        x += bw
    for sgn in (-1, 1):
        p.add("box", "sh_trim_d", (sgn * (HW + 0.3), ym, slope(ym) + 0.03), (0.07, length, 0.2), rot=(ang, 0, 0), bevel=-1)
    p.add("box", "sh_trim_d", (0, YB - 0.56, EAVE_B - 0.04), (W + 0.66, 0.07, 0.2), bevel=-1)
    # stovepipe above the stove (front right corner inside, Godot -x)
    sx, sy = -2.75, YF - 1.05  # over Interiors._sheriff's stove
    p.add("cyl", "iron", (sx, sy, slope(sy) + 0.8), (0.26, 0.26, 1.7), seg=8)
    p.add("cyl", "iron", (sx, sy, slope(sy) + 1.62), (0.34, 0.34, 0.08), seg=8)
    p.add("cone", "iron", (sx, sy, slope(sy) + 1.82), (0.48, 0.48, 0.22), seg=8)
    # sign board on the false front
    cx, cz, sw, sh = SIGN
    p.add("box", "sh_sign", (cx, YF + 0.1, cz), (sw, 0.07, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "wood_dark", (cx, YF + 0.14, cz + dz), (sw + 0.16, 0.08, 0.1), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "wood_dark", (cx + dx, YF + 0.14, cz), (0.1, 0.08, sh + 0.16), bevel=-1)
    # door: plank leaf frame with a star (the SwingDoor itself is added by Godot), trims
    x0, x1, top = DOOR
    p.add("box", "sh_trim", (0, YF + 0.03, top + 0.09), (x1 - x0 + 0.36, 0.09, 0.18), bevel=-1)
    for xx in (x0 - 0.09, x1 + 0.09):
        p.add("box", "sh_trim", (xx, YF + 0.03, (FL + top) / 2), (0.16, 0.09, top - FL), bevel=-1)
    _star(p, 0.0, YF + 0.1, top + 0.38, 0.17)
    for w in WINDOWS:
        _frame(p, *w)
    # raised porch: deck, skirting, posts with braces, beam and lean-to roof
    pw = W + 0.4
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.16, 0.22), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "sh_trim_d", (0, YP - 0.02, FL / 2 - 0.02), (pw, 0.06, FL - 0.04), bevel=-1)
    py, ptop = YP - 0.15, 3.05
    posts = (-pw / 2 + 0.12, -1.0, 1.0, pw / 2 - 0.12)
    for px in posts:
        p.add("box", "sh_trim", (px, py, (FL + ptop) / 2), (0.2, 0.2, ptop - FL))
        p.add("box", "sh_trim_d", (px, py, FL + 0.05), (0.26, 0.26, 0.1), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.3) < pw / 2:
                p.add("box", "sh_trim_d", (px + d * 0.24, py, ptop - 0.24), (0.08, 0.09, 0.6), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "sh_trim_d", (px, py - 0.22, ptop - 0.22), (0.08, 0.08, 0.62), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "sh_trim", (0, py, ptop + 0.1), (pw + 0.1, 0.22, 0.2), bevel=-1)
    pz0, pz1 = ptop + 0.24, 3.62   # roof height at the porch edge and at the facade
    pang = math.atan2(pz1 - pz0, YP + 0.3 - YF)
    x = -pw / 2 - 0.15
    while x < pw / 2 + 0.15 - 0.05:
        bw = min(rnd.uniform(0.3, 0.38), pw / 2 + 0.15 - x)
        p.add("box", rnd.choice(["sh_roof", "sh_roof_l", "wood"]), (x + bw / 2, (YF + YP + 0.3) / 2, (pz0 + pz1) / 2 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, math.hypot(YP + 0.3 - YF, pz1 - pz0), 0.07), rot=(-pang, 0, 0), bevel=-1)
        x += bw
    # dressing: lanterns, bench, barrels, crates, wanted poster
    _lantern(p, 3.05, YF + 0.15, 2.45, bracket=0.0)
    _lantern(p, -1.0, py - 0.02, 2.35)
    _bench(p, 1.95, YF + 0.4, FL, 1.5)
    _barrel(p, pw / 2 + 0.45, YF + 0.9, 0.0)
    _barrel(p, -pw / 2 - 0.45, YF + 1.1, 0.0)
    _crate(p, -2.9, YF + 0.5, FL, 0.6, 0.1)
    _crate(p, pw / 2 + 0.5, YF + 0.0, 0.0, 0.62, -0.15)
    px, pz = POSTER
    p.add("box", "paper", (px, YF + 0.05, pz), (0.55, 0.02, 0.75), bevel=-1)
    p.add("box", "charcoal", (px, YF + 0.065, pz + 0.27), (0.42, 0.01, 0.08), bevel=-1)  # RECHERCHE line
    p.add("box", "leather", (px, YF + 0.065, pz + 0.03), (0.24, 0.01, 0.3), bevel=-1)    # portrait
    p.add("box", "charcoal", (px, YF + 0.065, pz - 0.23), (0.36, 0.01, 0.04), bevel=-1)
    p.add("box", "brick", (px, YF + 0.065, pz - 0.31), (0.22, 0.01, 0.05), bevel=-1)
    for y in (YB + 1.0, YB + 2.2):  # crates and a barrel along the back, as on the side views
        _crate(p, -HW - 0.45, y, 0.0, 0.55, 0.2)
    _barrel(p, 1.9, YB - 0.55)
    _crate(p, -0.9, YB - 0.45, 0.0, 0.6)
    _crate(p, -0.9, YB - 0.45, 0.6, 0.45, 0.3)
    ob = p.build()
    convert_refs.STYLE["town_sheriff2"] = {}
    convert_refs.stylize(ob, "town_sheriff2")
    _layout()


def _bench(p, x, y, z, length=1.6):
    p.add("box", "wood_light", (x, y, z + 0.44), (length, 0.4, 0.06))
    p.add("box", "wood", (x, y - 0.18, z + 0.75), (length, 0.05, 0.3), bevel=-1)
    for dx in (-length / 2 + 0.15, length / 2 - 0.15):
        p.add("box", "wood_dark", (x + dx, y, z + 0.22), (0.07, 0.36, 0.44), bevel=-1)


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
        "porch_z": -YP, "porch_y": FL, "ramp_in": False, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_SHERIFF", "center": g((SIGN[0], YF + 0.14, SIGN[1] + 0.02)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_sheriff2.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ office props
_kit = lambda f: asset(f, family="building_kit")


@_kit
def jail_cage():
    """Corner cell 2.4 m wide (x) x 2.0 m deep (y), bars on the front (+Y) and on the +x side, a barred
    door in the front, a bunk with a blanket against the back and straw on the floor. Origin: floor,
    middle of the front; the cell lies behind it (-Y), its -x side and back meet the room walls."""
    p = Part("jail_cage")
    W2, D, H = 2.4, 2.0, 2.45
    for z in (0.04, 1.25, H):  # front rails
        p.add("box", "iron", (0, 0, z), (W2, 0.08, 0.08), bevel=-1)
        p.add("box", "iron", (W2 / 2, -D / 2, z), (0.08, D, 0.08), bevel=-1)
    for y in (0.0, -D):
        p.add("box", "iron", (W2 / 2, y, H / 2), (0.1, 0.1, H), bevel=-1)
    p.add("box", "iron", (-W2 / 2, 0, H / 2), (0.1, 0.1, H), bevel=-1)
    n = 14
    for i in range(1, n):
        x = -W2 / 2 + W2 * i / n
        if abs(x - 0.35) < 0.02:
            continue
        p.add("cyl", "metal", (x, 0, H / 2), (0.035, 0.035, H), seg=4)
    for i in range(1, 11):
        p.add("cyl", "metal", (W2 / 2, -D * i / 11, H / 2), (0.035, 0.035, H), seg=4)
    p.add("box", "iron", (0.35, 0.0, H / 2), (0.08, 0.1, H), bevel=-1)       # door post
    p.add("box", "iron", (0.45, 0.07, 1.05), (0.14, 0.08, 0.22), bevel=-1)   # lock
    p.add("box", "brass", (0.45, 0.12, 1.02), (0.04, 0.02, 0.06), bevel=-1)
    # bunk against the back wall, blanket and pillow
    p.add("box", "wood_dark", (-0.1, -D + 0.38, 0.5), (1.9, 0.7, 0.08))
    for x in (-1.0, 0.8):
        p.add("box", "wood_dark", (x, -D + 0.12, 0.27), (0.07, 0.07, 0.5), bevel=-1)
        p.add("box", "wood_dark", (x, -D + 0.68, 0.27), (0.07, 0.07, 0.5), bevel=-1)
    p.add("box", "cream", (-0.85, -D + 0.38, 0.6), (0.4, 0.55, 0.12))
    p.add("box", "cloth_red", (0.1, -D + 0.4, 0.58), (1.3, 0.72, 0.08))
    p.add("box", "hay", (0.2, -0.75, 0.03), (1.6, 0.9, 0.06))
    for k in range(9):
        p.add("box", "hay", (-0.5 + k * 0.17, -0.55 - (k % 3) * 0.2, 0.08), (0.3, 0.03, 0.03), rot=(0, 0, k * 0.7), bevel=-1)
    p.add("cyl", "metal", (-0.85, -0.5, 0.15), (0.28, 0.28, 0.3), seg=8, taper=1.15)  # bucket
    p.build()


@_kit
def gun_rack():
    """Wall rack with three rifles standing in it, 1.0 m wide; back at y = 0, front +Y."""
    p = Part("gun_rack")
    p.add("box", "wood_dark", (0, 0.03, 1.0), (1.0, 0.04, 1.6))
    p.add("box", "wood", (0, 0.12, 0.25), (1.0, 0.2, 0.06))
    p.add("box", "wood", (0, 0.12, 1.35), (1.0, 0.2, 0.08))
    for i in range(3):
        x = -0.3 + i * 0.3
        p.add("box", "wood", (x, 0.13, 0.48), (0.1, 0.06, 0.4), bevel=-1)          # stock
        p.add("box", "wood_dark", (x, 0.13, 0.85), (0.06, 0.05, 0.4), bevel=-1)    # fore end
        p.add("cyl", "iron", (x, 0.13, 1.25), (0.035, 0.035, 0.8), seg=6)          # barrel
        p.add("box", "iron", (x + 0.03, 0.13, 0.7), (0.04, 0.05, 0.12), bevel=-1)  # action
    for x in (-0.48, 0.48):
        p.add("box", "wood", (x, 0.1, 1.0), (0.05, 0.16, 1.6), bevel=-1)
    p.build()


@_kit
def longhorn_skull():
    """Longhorn skull trophy on a plaque; back at y = 0."""
    p = Part("longhorn_skull")
    p.add("box", "wood_dark", (0, 0.02, 0.0), (0.42, 0.04, 0.5))
    p.add("box", "bone", (0, 0.12, 0.05), (0.3, 0.18, 0.3))
    p.add("box", "bone", (0, 0.16, -0.2), (0.18, 0.14, 0.32), rot=(0.15, 0, 0))
    for sgn in (-1, 1):
        p.add("box", "charcoal", (sgn * 0.08, 0.215, 0.07), (0.07, 0.02, 0.07), bevel=-1)
        p.add("cone", "bone", (sgn * 0.3, 0.12, 0.14), (0.11, 0.11, 0.38), seg=5, rot=(0, sgn * 1.35, 0))
        p.add("cone", "bone", (sgn * 0.5, 0.12, 0.24), (0.07, 0.07, 0.2), seg=5, rot=(0, sgn * 0.35, 0))
    p.build()


@_kit
def key_ring():
    """Iron ring with three brass keys on a nail; back at y = 0, origin at the nail."""
    p = Part("key_ring")
    p.add("box", "iron", (0, 0.03, 0), (0.03, 0.06, 0.03), bevel=-1)
    for k in range(8):
        a = k * math.tau / 8
        p.add("box", "iron", (0.07 * math.cos(a), 0.05, -0.08 + 0.07 * math.sin(a)), (0.04, 0.015, 0.015), rot=(0, -a - math.pi / 2, 0), bevel=-1)
    for i, dx in enumerate((-0.05, 0.0, 0.05)):
        z = -0.2 - (i % 2) * 0.03
        p.add("box", "brass", (dx, 0.06, z), (0.02, 0.012, 0.13), bevel=-1)
        p.add("cyl", "brass", (dx, 0.06, z + 0.08), (0.05, 0.05, 0.012), seg=6, rot=(math.pi / 2, 0, 0))
        p.add("box", "brass", (dx + 0.015, 0.06, z - 0.05), (0.03, 0.012, 0.02), bevel=-1)
    p.build()


@_kit
def coat_pegs():
    """Board with three pegs, a long coat and a hat; back at y = 0, origin at the board."""
    p = Part("coat_pegs")
    p.add("box", "wood", (0, 0.02, 0), (0.9, 0.04, 0.12))
    for x in (-0.3, 0.0, 0.3):
        p.add("box", "iron", (x, 0.08, 0.0), (0.03, 0.1, 0.03), bevel=-1)
    p.add("box", "jacket", (-0.3, 0.1, -0.55), (0.34, 0.1, 1.0))
    p.add("box", "jacket", (-0.3, 0.12, -0.08), (0.2, 0.08, 0.12))
    p.add("cyl", "leather", (0.3, 0.12, -0.04), (0.42, 0.42, 0.03), seg=10, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "leather", (0.3, 0.16, -0.0), (0.22, 0.22, 0.12), seg=8, rot=(math.pi / 2, 0, 0))
    p.build()
