"""Undertaker (owner's concept sheet "Undertaker", 2026-12-12), on the north-row undertaker lot.

Dark plank parlour under a shed roof falling to the back. A false front with an arched crown carries
the carved sign board (Label3D key SIGN_UNDERTAKER), a bull skull on the crown and a crow on the left
corner. A raised porch with a lean-to roof on braced posts, purple drape swags along its beam,
hanging lanterns; a coffin with a cross standing left of the shop window, a coffin bound with straps
right of the door with a shovel, a skull on a crate, a barrel; a hexagonal sign with a cross hangs
from an iron bracket at the right corner; brick chimney at the back. Inside the model: the open
underside of the shed roof with rafters and tie beams ("vault" in the JSON: no flat ceiling).
Finished with the town style pass. Writes assets/models/town_undertaker2.json. Also builds the
parlour props (undertaker_*).
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from mathutils import Vector
from core import PALETTE, Part, asset, OUT
from .ranch_stable import _skull

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "ut_wall": "5A3B2C", "ut_wall_d": "4B3024", "ut_wall_l": "694534",
    "ut_trim": "7E5638", "ut_trim_d": "5E3E28",
    "ut_roof": "4A3A34", "ut_roof_l": "5A4640", "ut_deck": "7A5A40",
    "ut_sign": "CDAA78", "ut_board": "4A2E20",
    "ut_purple": "6E4C86", "ut_purple_d": "553A6A",
    "ut_bone": "E8DCC0", "ut_crow": "2A2630", "ut_strap": "CDB892",
    "ut_brick": "8E4A38", "ut_brick_d": "7A3E2E", "ut_brick_l": "A25A40",
    "ut_candle": "F2E6C8", "ut_casket": "6A3828", "ut_casket_l": "7E4630",
})
WALLS = ["ut_wall", "ut_wall", "ut_wall_d", "ut_wall_l"]
BRICKS = ["ut_brick", "ut_brick_d", "ut_brick_l"]

W, HW = 6.6, 3.3
YF, YB = 1.1, -3.9
FL = 0.45
EAVE_F, EAVE_B = 4.0, 3.35   # shed roof falls to the back
IN_TOP = 2.95                # interior lining top (the open roof is above it)
YP = 2.75                    # porch edge
DOOR = (-0.95, 0.15, 2.75)   # x0, x1, top (absolute)
# (side, along, z centre, width, height)
WINDOWS = [("front", 1.3, 1.8, 1.2, 1.2), ("left", -1.4, 1.85, 0.85, 1.0), ("right", -1.4, 1.85, 0.85, 1.0)]
SIGN = (0.0, 4.42, 4.3, 1.0)   # x, z centre, width, height
FRONT_STEPS = [(HW, 4.8), (2.5, 5.2)]
CROWN = (1.5, 5.2, 0.72)       # arched crown: half width, base, rise
TIES = (-2.9, -1.6, -0.3)      # tie beams under the roof (the chandelier hangs from the middle one)
POSTS = (3.35, 2.15, -1.6, -3.35)


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _tilt(dy, dz, a):
    """Offset (dy, dz) rotated about X by a (top leans towards -Y for a > 0)."""
    return dy * math.cos(a) - dz * math.sin(a), dy * math.sin(a) + dz * math.cos(a)


def _bone(p, a, b, r, mat="ut_bone", seg=5):
    """Cylinder from point a to point b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    rot = Vector((0, 0, 1)).rotation_difference(d.normalized()).to_euler()
    p.add("cyl", mat, tuple((a + b) / 2), (r, r, d.length), rot=tuple(rot), seg=seg)


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None, top=None):
    """Horizontal planks; span(zc) clips a row (false front); top(a) cuts a sloped edge."""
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
            if top and z + h > min(top(a), top(b)) + 0.01:
                n = max(1, int((b - a) / 0.5))
                for i in range(n):
                    pa, pb = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
                    t = min(top(pa), top(pb))
                    if t - z > 0.05:
                        _plank(p, rnd, along_x, fixed, out, pa, pb, z, min(h, t - z))
                continue
            _plank(p, rnd, along_x, fixed, out, a, b, z, h)
        z += h


def _plank(p, rnd, along_x, fixed, out, a, b, z, h):
    d = 0.09 + rnd.uniform(-0.015, 0.012)
    c = fixed - out * d / 2
    m = rnd.choice(WALLS)
    if along_x:
        p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
    else:
        p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)


def _frame(p, side, a, zc, w, h):
    if side in ("front", "back"):
        y = YF + 0.03 if side == "front" else YB - 0.03
        put = lambda u, z, sx, sz, d=0.07, m="ut_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="ut_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.08, w + 0.32, 0.16)
    put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, 0.16, "ut_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.22)
    put(0, zc, 0.05, h, 0.04, "ut_trim_d")
    put(0, zc + h * 0.08, w, 0.05, 0.04, "ut_trim_d")


def _lantern(p, x, y, z, chain=0.0):
    if chain:
        p.add("box", "iron", (x, y, z + 0.3 + chain / 2), (0.03, 0.03, chain), bevel=-1)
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


def _hskull(p, x, y, z, s=1.0):
    """Human skull facing +Y, origin at the jaw bottom."""
    p.add("sphere", "ut_bone", (x, y, z + 0.13 * s), (0.2 * s, 0.22 * s, 0.19 * s))
    p.add("box", "ut_bone", (x, y + 0.05 * s, z + 0.035 * s), (0.13 * s, 0.11 * s, 0.07 * s), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "charcoal", (x + sgn * 0.045 * s, y + 0.1 * s, z + 0.12 * s), (0.055 * s, 0.03 * s, 0.05 * s), bevel=-1)
    p.add("box", "charcoal", (x, y + 0.11 * s, z + 0.075 * s), (0.025 * s, 0.02 * s, 0.035 * s), bevel=-1)
    p.add("box", "charcoal", (x, y + 0.105 * s, z + 0.035 * s), (0.09 * s, 0.01, 0.012 * s), bevel=-1)


COFFIN = [(-0.21, 0.0), (0.21, 0.0), (0.33, 1.42), (0.21, 1.95), (-0.21, 1.95), (-0.33, 1.42)]


def _coffin_upright(p, x, y, z, tilt=0.05, cross=True, straps=False, depth=0.3):
    """Coffin standing on its foot, lid facing +Y, leaning back by `tilt`; (x, y) = centre of the foot."""
    rot = (tilt, 0, 0)
    p.add("prism", "wood_light", (x, y, z), (1, depth, 1), rot=rot, profile=COFFIN)
    lid = [(px * 0.86, 0.1 + pz * 0.9) for px, pz in COFFIN]
    dy, dz = _tilt(depth / 2 + 0.01, 0, tilt)
    p.add("prism", "ut_trim", (x, y + dy, z + dz), (1, 0.04, 1), rot=rot, profile=lid)
    if cross:
        for lz, sx, sz in ((1.15, 0.07, 0.62), (1.3, 0.34, 0.07)):
            dy, dz = _tilt(depth / 2 + 0.04, lz, tilt)
            p.add("box", "ut_sign", (x, y + dy, z + dz), (sx, 0.03, sz), rot=rot, bevel=-1)
    if straps:
        for lz, w, a in ((0.55, 0.62, 0.12), (1.3, 0.72, -0.1), (1.62, 0.6, 0.06)):
            dy, dz = _tilt(0, lz, tilt)
            p.add("box", "ut_strap", (x, y + dy, z + dz), (w, depth + 0.05, 0.1), rot=(tilt, a, 0), bevel=-1)
        dy, dz = _tilt(depth / 2 + 0.04, 0.9, tilt)
        p.add("box", "ut_strap", (x + 0.05, y + dy, z + dz), (0.1, 0.02, 0.9), rot=(tilt, 0.5, 0), bevel=-1)


def _swag(p, x0, x1, y, z, sag, n=8, tails=True):
    """Purple drape hanging in a curve between x0 and x1 under height z, with a darker fold and tails."""
    for layer, (mat, s, hgt, dy) in enumerate((("ut_purple", sag, 0.28, 0.0), ("ut_purple_d", sag + 0.12, 0.12, 0.02))):
        pts = [(x0 + (x1 - x0) * i / n, z - s * math.sin(math.pi * i / n)) for i in range(n + 1)]
        for (a0, b0), (a1, b1) in zip(pts, pts[1:]):
            p.add("box", mat, ((a0 + a1) / 2, y + dy, (b0 + b1) / 2 - hgt / 2), (math.hypot(a1 - a0, b1 - b0) + 0.04, 0.05, hgt),
                  rot=(0, -math.atan2(b1 - b0, a1 - a0), 0), bevel=-1)
    if tails:
        for xe in (x0, x1):
            p.add("prism", "ut_purple_d", (xe, y + 0.03, z), (1, 0.05, 1), profile=[(-0.13, 0.0), (0.13, 0.0), (0.1, -0.75), (0.0, -0.9), (-0.1, -0.75)])


def _crow(p, x, y, z, yaw=0.0, k=1.0):
    """Black crow perched at (x, y, z), looking along yaw (0 = +Y); k scales it."""
    c, s = math.cos(yaw), math.sin(yaw)
    at = lambda f, u, h: (x + k * (u * c - f * s), y + k * (f * c + u * s), z + k * h)   # forward f, side u, height h
    sz = lambda *v: tuple(k * a for a in v)
    p.add("sphere", "ut_crow", at(0, 0, 0.2), sz(0.2, 0.34, 0.22), rot=(0.35, 0, yaw))
    p.add("sphere", "ut_crow", at(0.17, 0, 0.36), sz(0.15, 0.16, 0.15))
    p.add("cone", "charcoal", at(0.3, 0, 0.35), sz(0.06, 0.06, 0.14), seg=4, rot=(-math.pi / 2, 0, yaw))
    p.add("box", "ut_crow", at(-0.25, 0, 0.12), sz(0.14, 0.24, 0.03), rot=(-0.4, 0, yaw), bevel=-1)
    for u in (-0.09, 0.09):
        p.add("box", "ut_crow", at(-0.02, u, 0.2), sz(0.03, 0.26, 0.14), rot=(0.25, 0, yaw), bevel=-1)  # wings
        p.add("box", "ut_bone", at(0.2, u * 0.8, 0.4), sz(0.025, 0.01, 0.025), rot=(0, 0, yaw), bevel=-1)  # eyes
        p.add("box", "charcoal", at(0.02, u * 0.5, 0.04), sz(0.02, 0.02, 0.08), bevel=-1)  # legs


def _shovel(p, x, y, z, lean=0.22):
    rot = (lean, 0, 0)
    dy, dz = _tilt(0, 0.2, lean)
    p.add("box", "iron", (x, y + dy, z + dz), (0.26, 0.03, 0.36), rot=rot)
    dy, dz = _tilt(0, 0.9, lean)
    p.add("cyl", "wood_light", (x, y + dy, z + dz), (0.05, 0.05, 1.05), rot=rot, seg=5)
    dy, dz = _tilt(0, 1.44, lean)
    p.add("box", "wood_dark", (x, y + dy, z + dz), (0.16, 0.04, 0.05), rot=rot, bevel=-1)


@asset(family="town", budget=12000)
def town_undertaker2():
    rnd = random.Random(1881)
    p = Part("town_undertaker2")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    p.add("box", "ut_brick_d", (0, (YF + YB) / 2, 0.12), (W + 0.3, YF - YB + 0.3, 0.24))     # footing
    slope = lambda y: EAVE_B + (EAVE_F - EAVE_B) * (y - YB) / (YF - YB)
    cw, cb, cr = CROWN

    def front_span(z):
        if z > cb:
            k = (z - cb) / cr
            return (-cw * math.sqrt(1 - k * k), cw * math.sqrt(1 - k * k)) if k < 1 else (0, 0)
        hw = max([half for half, top in FRONT_STEPS if z < top] + [0.0])
        return -hw, hw
    _planks(p, rnd, True, YF, -HW, HW, FL - 0.3, cb + cr - 0.08, _holes("front"), 1, span=front_span)
    for half, top in FRONT_STEPS:  # cap boards along each step, posts down the step edges
        p.add("box", "ut_trim", (0, YF, top + 0.06), (2 * half + 0.24, 0.3, 0.12), bevel=-1)
        for sgn in (-1, 1):
            p.add("box", "ut_trim", (sgn * (half + 0.04), YF - 0.02, top - 0.45), (0.14, 0.2, 0.9), bevel=-1)
    pts = [(cw * math.cos(math.pi * i / 10), cb + cr * math.sin(math.pi * i / 10)) for i in range(11)]
    for (a0, b0), (a1, b1) in zip(pts, pts[1:]):  # arched cap over the crown
        p.add("box", "ut_trim", ((a0 + a1) / 2, YF, (b0 + b1) / 2 + 0.04), (math.hypot(a1 - a0, b1 - b0) + 0.05, 0.3, 0.12),
              rot=(0, -math.atan2(b1 - b0, a1 - a0), 0), bevel=-1)
    _skull(p, 0.0, YF + 0.14, cb + 0.36, 1.3, "ut_bone")
    _crow(p, 2.75, YF + 0.02, FRONT_STEPS[0][1] + 0.12, yaw=0.5, k=1.6)
    # side and back walls under the shed roof
    _planks(p, rnd, True, YB, -HW, HW, FL - 0.3, EAVE_B, [], -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _planks(p, rnd, False, sgn * HW, YB, YF, FL - 0.3, EAVE_F, _holes(side), sgn, top=slope)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "ut_trim_d", (x, y, (FL - 0.3 + slope(y)) / 2), (0.18, 0.18, slope(y) - FL + 0.3))
    p.add("box", "ut_trim_d", (0, YB - 0.05, EAVE_B), (W + 0.2, 0.14, 0.16), bevel=-1)
    # shed roof: boards running front to back, fascia at the back and sides
    ov = 0.4
    ang = math.atan2(EAVE_F - EAVE_B, YF - YB)
    length = math.hypot(YF - YB + ov, EAVE_F - EAVE_B)
    ym = (YF + YB - ov) / 2
    x = -HW - 0.3
    while x < HW + 0.3 - 0.05:
        bw = min(rnd.uniform(0.34, 0.44), HW + 0.3 - x)
        p.add("box", rnd.choice(["ut_roof", "ut_roof", "ut_roof_l"]), (x + bw / 2, ym, slope(ym) + 0.1 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, length, 0.08), rot=(ang, 0, 0), bevel=-1)
        x += bw
    for sgn in (-1, 1):
        p.add("box", "ut_trim_d", (sgn * (HW + 0.3), ym, slope(ym) + 0.03), (0.07, length, 0.2), rot=(ang, 0, 0), bevel=-1)
    p.add("box", "ut_trim_d", (0, YB - ov - 0.01, EAVE_B - 0.03), (W + 0.66, 0.07, 0.2), bevel=-1)
    # open roof inside: rafters under the boards, tie beams across the room
    yin = (YF + YB) / 2
    for x in (-2.3, -0.8, 0.8, 2.3):
        p.add("box", "ut_trim_d", (x, yin, slope(yin) - 0.05), (0.14, YF - YB - 0.2, 0.16), rot=(ang, 0, 0), bevel=-1)
    for y in TIES:
        p.add("box", "ut_trim", (0, y, IN_TOP + 0.12), (W - 0.2, 0.16, 0.18), bevel=-1)
        p.add("box", "ut_trim_d", (0, y, (IN_TOP + 0.2 + slope(y)) / 2), (0.12, 0.12, slope(y) - IN_TOP - 0.2), bevel=-1)
    # brick chimney at the back right (seen from the street)
    cx, cy = -2.3, -2.7
    z = slope(cy) - 0.3
    while z < 5.55:
        p.add("box", rnd.choice(BRICKS), (cx + rnd.uniform(-0.01, 0.01), cy, z + 0.1), (0.62, 0.62, 0.19), bevel=-1)
        z += 0.2
    p.add("box", "ut_brick_d", (cx, cy, z + 0.06), (0.76, 0.76, 0.12), bevel=-1)
    p.add("box", "charcoal", (cx, cy, z + 0.12), (0.4, 0.4, 0.02), bevel=-1)
    # sign board on the false front, scrolls at its ends
    sx, sz, sw, sh = SIGN
    p.add("box", "ut_sign", (sx, YF + 0.1, sz), (sw, 0.07, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "ut_board", (sx, YF + 0.14, sz + dz), (sw + 0.16, 0.08, 0.12), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "ut_board", (sx + dx, YF + 0.14, sz), (0.12, 0.08, sh + 0.16), bevel=-1)
        sg = 1 if dx > 0 else -1
        p.add("box", "ut_board", (sx + dx + sg * 0.16, YF + 0.12, sz), (0.22, 0.06, 0.22), rot=(0, 0.785, 0), bevel=-1)
    for dx in (-0.9, 0.9):  # carved flourish above the board
        p.add("box", "ut_board", (dx, YF + 0.06, sz + sh / 2 + 0.2), (0.7, 0.05, 0.06), rot=(0, 0.12 if dx > 0 else -0.12, 0), bevel=-1)
    # door trims and a little cross over the door
    x0, x1, top = DOOR
    p.add("box", "ut_trim", ((x0 + x1) / 2, YF + 0.03, top + 0.09), (x1 - x0 + 0.36, 0.09, 0.18), bevel=-1)
    for xx in (x0 - 0.09, x1 + 0.09):
        p.add("box", "ut_trim", (xx, YF + 0.03, (FL + top) / 2), (0.16, 0.09, top - FL), bevel=-1)
    p.add("box", "ut_sign", ((x0 + x1) / 2, YF + 0.09, top + 0.42), (0.06, 0.03, 0.4), bevel=-1)
    p.add("box", "ut_sign", ((x0 + x1) / 2, YF + 0.09, top + 0.5), (0.24, 0.03, 0.06), bevel=-1)
    for w in WINDOWS:
        _frame(p, *w)
    # raised porch: deck, skirting, posts with braces, beam and lean-to roof
    pw = W + 0.3
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.16, 0.22), pw / 2 - x)
        p.add("box", rnd.choice(["ut_deck", "wood", "ut_deck", "wood_light"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "ut_trim_d", (0, YP - 0.02, FL / 2 - 0.02), (pw, 0.06, FL - 0.04), bevel=-1)
    py, ptop = YP - 0.15, 3.05
    for px in POSTS:
        p.add("box", "ut_trim", (px, py, (FL + ptop) / 2), (0.2, 0.2, ptop - FL))
        p.add("box", "ut_trim_d", (px, py, FL + 0.05), (0.26, 0.26, 0.1), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.3) < pw / 2:
                p.add("box", "ut_trim_d", (px + d * 0.24, py, ptop - 0.24), (0.08, 0.09, 0.6), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "ut_trim_d", (px, py - 0.22, ptop - 0.22), (0.08, 0.08, 0.62), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "ut_trim", (0, py, ptop + 0.1), (pw + 0.1, 0.22, 0.2), bevel=-1)
    pz0, pz1 = ptop + 0.24, 3.75   # roof height at the porch edge and at the facade
    pang = math.atan2(pz1 - pz0, YP + 0.3 - YF)
    x = -pw / 2 - 0.15
    while x < pw / 2 + 0.15 - 0.05:
        bw = min(rnd.uniform(0.3, 0.38), pw / 2 + 0.15 - x)
        p.add("box", rnd.choice(["ut_roof", "ut_roof_l", "ut_trim_d"]), (x + bw / 2, (YF + YP + 0.3) / 2, (pz0 + pz1) / 2 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, math.hypot(YP + 0.3 - YF, pz1 - pz0), 0.07), rot=(-pang, 0, 0), bevel=-1)
        x += bw
    # purple drapes along the beam: a deep swag over the window and door, shallow ones at the ends
    _swag(p, POSTS[1] - 0.1, POSTS[2] + 0.1, py + 0.13, ptop + 0.05, 0.42, n=10)
    for a, b in ((POSTS[0] - 0.1, POSTS[1] + 0.1), (POSTS[2] - 0.1, POSTS[3] + 0.1)):
        _swag(p, a, b, py + 0.13, ptop + 0.05, 0.18, n=4, tails=False)
    _lantern(p, 2.75, py, 2.45, chain=0.25)
    _lantern(p, -2.5, py, 2.45, chain=0.25)
    # hexagonal sign with a cross on an iron bracket off the right corner
    bx, by, bz = -HW - 0.1, YF + 0.12, 4.55
    p.add("box", "iron", (bx - 0.6, by, bz), (1.25, 0.05, 0.05), bevel=-1)
    _bone(p, (bx, by, bz - 0.6), (bx - 0.75, by, bz), 0.04, "iron", 4)
    p.add("sphere", "iron", (bx - 1.25, by, bz), (0.09, 0.09, 0.09))
    hx, hz = bx - 0.75, bz - 0.68
    for dx in (-0.2, 0.2):
        p.add("box", "iron", (hx + dx, by, bz - 0.11), (0.025, 0.025, 0.2), bevel=-1)
    hexo = [(0.0, 0.5), (0.36, 0.28), (0.36, -0.28), (0.0, -0.5), (-0.36, -0.28), (-0.36, 0.28)]
    p.add("prism", "ut_board", (hx, by, hz), (1, 0.08, 1), profile=hexo)
    p.add("prism", "ut_trim", (hx, by, hz), (1, 0.1, 1), profile=[(px * 0.8, pz * 0.8) for px, pz in hexo])
    for dy in (0.06, -0.06):
        p.add("box", "ut_sign", (hx, by + dy, hz + 0.02), (0.07, 0.02, 0.46), bevel=-1)
        p.add("box", "ut_sign", (hx, by + dy, hz + 0.1), (0.28, 0.02, 0.07), bevel=-1)
    # coffins either side of the door: a lid with a cross (left), one bound with straps and a shovel (right)
    _coffin_upright(p, 2.68, YF + 0.3, FL, tilt=0.06)
    _coffin_upright(p, -1.65, YF + 0.3, FL, tilt=0.05, cross=False, straps=True)
    _shovel(p, -2.3, YF + 0.42, FL)
    # crates: skull on one, lantern on the other; a barrel and an old bull skull on the ground
    _crate(p, 3.05, YF + 0.95, FL, 0.5, 0.15)
    _hskull(p, 3.05, YF + 0.95, FL + 0.5, 1.0)
    _crate(p, 2.0, YF + 0.55, FL, 0.42, -0.1)
    _lantern(p, 2.0, YF + 0.55, FL + 0.42 + 0.18)
    _barrel(p, -HW - 0.45, 0.2)
    _skull(p, 3.55, YP + 0.55, 0.32, 0.75, "ut_bone")
    # back: coffin boards leaning on the wall, a crate
    for i in range(4):
        p.add("box", rnd.choice(["wood_light", "wood", "ut_deck"]), (0.6 + i * 0.27, YB - 0.22, 1.0), (0.24, 0.05, 2.0), rot=(-0.12, 0, 0), bevel=-1)
    _crate(p, 1.9, YB - 0.32, 0.0, 0.5, 0.2)
    ob = p.build()
    convert_refs.STYLE["town_undertaker2"] = {}
    convert_refs.stylize(ob, "town_undertaker2")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, IN_TOP)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 1, "vault": True,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -YP, "porch_y": FL, "ramp_in": False, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_UNDERTAKER", "center": g((SIGN[0], YF + 0.14, SIGN[1] + 0.02)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_undertaker2.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ parlour props
_kit = lambda f: asset(f, family="building_kit")


@_kit
def undertaker_casket():
    """Casket on a panelled stand, long side along X, brass handles, a purple cloth hanging over the
    front of the stand. 2.1 x 0.75 x 1.2 m; origin: floor, footprint centre; faces +Y."""
    p = Part("undertaker_casket")
    p.add("box", "wood_dark", (0, 0, 0.3), (1.9, 0.6, 0.56))
    p.add("box", "wood", (0, 0, 0.62), (2.1, 0.74, 0.08))
    p.add("box", "wood_dark", (0, 0, 0.04), (2.0, 0.68, 0.08), bevel=-1)
    for x in (-0.62, 0.62):
        p.add("box", "wood", (x, 0.305, 0.32), (0.5, 0.02, 0.36), bevel=-1)  # panels
    p.add("box", "ut_casket", (0, 0, 0.83), (1.95, 0.62, 0.34))            # casket
    p.add("box", "wood_dark", (0, 0, 0.7), (1.99, 0.66, 0.05), bevel=-1)
    p.add("box", "ut_casket_l", (0, 0, 1.04), (2.02, 0.66, 0.08))           # lid
    p.add("box", "ut_casket", (0, 0, 1.12), (1.8, 0.5, 0.08))
    for x in (-0.55, 0.55):  # brass handles
        p.add("box", "brass", (x, 0.34, 0.8), (0.34, 0.035, 0.035), bevel=-1)
        for dx in (-0.15, 0.15):
            p.add("box", "brass", (x + dx, 0.325, 0.83), (0.03, 0.04, 0.07), bevel=-1)
    p.add("box", "ut_purple", (0, 0, 0.665), (0.8, 0.76, 0.02), bevel=-1)  # cloth over the stand
    p.add("prism", "ut_purple", (0, 0.385, 0.66), (1, 0.02, 1), profile=[(-0.4, 0.0), (0.4, 0.0), (0.4, -0.4), (0.0, -0.52), (-0.4, -0.4)])
    for x in (-0.2, 0.2):
        p.add("box", "ut_purple_d", (x, 0.4, 0.45), (0.03, 0.01, 0.4), bevel=-1)
    p.build()


@_kit
def undertaker_coffin_upright():
    """Coffin standing against a wall with a cross on its lid; origin: floor, footprint centre
    (back at y = -0.17); faces +Y. 0.66 x 0.34 x 1.95 m."""
    p = Part("undertaker_coffin_upright")
    _coffin_upright(p, 0.0, 0.0, 0.0, tilt=0.04)
    p.build()


@_kit
def undertaker_skeleton():
    """Anatomy skeleton hung on a stand, 1.75 m; origin: floor, centre of the base; faces +Y."""
    p = Part("undertaker_skeleton")
    p.add("cyl", "iron", (0, -0.02, 0.03), (0.44, 0.44, 0.06), seg=8)
    p.add("cyl", "iron", (0, -0.1, 0.8), (0.04, 0.04, 1.6), seg=5)
    p.add("box", "iron", (0, -0.06, 1.58), (0.03, 0.1, 0.03), bevel=-1)
    _hskull(p, 0.0, 0.0, 1.47, 1.0)
    _bone(p, (0, -0.02, 1.0), (0, -0.02, 1.47), 0.05)               # spine
    for i in range(4):  # ribs: open rings around the spine
        z, rx = 1.36 - 0.075 * i, 0.16 - 0.012 * i
        for k in range(6):
            a0, a1 = math.pi * (-0.15 + 1.3 * k / 6), math.pi * (-0.15 + 1.3 * (k + 1) / 6)
            q0 = (rx * math.cos(a0), -0.02 + 0.11 * math.sin(a0), z)
            q1 = (rx * math.cos(a1), -0.02 + 0.11 * math.sin(a1), z - 0.01)
            _bone(p, q0, q1, 0.03, seg=4)
    p.add("box", "ut_bone", (0, 0.095, 1.25), (0.04, 0.02, 0.2), bevel=-1)  # sternum
    p.add("box", "ut_bone", (0, -0.02, 1.4), (0.38, 0.05, 0.04), bevel=-1)  # collar bones
    p.add("box", "ut_bone", (0, -0.01, 0.95), (0.26, 0.1, 0.1))           # pelvis
    for sgn in (-1, 1):
        p.add("box", "ut_bone", (sgn * 0.11, -0.01, 1.0), (0.1, 0.08, 0.12), rot=(0, sgn * 0.4, 0))
        sh, el, wr = (sgn * 0.2, -0.02, 1.39), (sgn * 0.25, 0.0, 1.1), (sgn * 0.24, 0.07, 0.84)
        _bone(p, sh, el, 0.045)
        _bone(p, el, wr, 0.035)
        p.add("box", "ut_bone", (wr[0], wr[1] + 0.01, wr[2] - 0.07), (0.06, 0.03, 0.12), bevel=-1)  # hand
        hip, kn, an = (sgn * 0.1, 0.0, 0.92), (sgn * 0.11, 0.03, 0.5), (sgn * 0.11, 0.0, 0.1)
        _bone(p, hip, kn, 0.055)
        _bone(p, kn, an, 0.045)
        p.add("sphere", "ut_bone", kn, (0.07, 0.07, 0.07))
        p.add("box", "ut_bone", (an[0], 0.05, 0.08), (0.08, 0.18, 0.04), bevel=-1)  # foot
    p.build()


@_kit
def undertaker_shelves():
    """Open shelf unit 2.0 x 0.38 x 2.1 m with jars, bottles, books, a skull and a candle; origin:
    floor, footprint centre (back at y = -0.19); faces +Y."""
    p = Part("undertaker_shelves")
    rnd = random.Random(13)
    d, w = 0.38, 2.0
    p.add("box", "wood_dark", (0, -d / 2 + 0.02, 1.05), (w, 0.04, 2.1), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "wood", (sgn * (w / 2 - 0.03), 0, 1.05), (0.06, d, 2.1), bevel=-1)
    p.add("box", "wood", (0, 0, 2.12), (w + 0.1, d + 0.04, 0.06), bevel=-1)
    p.add("box", "wood_dark", (0, 0.0, 0.3), (w - 0.06, d - 0.02, 0.56))  # closed bottom with doors
    for x in (-0.48, 0.48):
        p.add("box", "wood", (x, d / 2, 0.3), (0.86, 0.02, 0.48), bevel=-1)
        p.add("sphere", "brass", (x - 0.35 * (1 if x > 0 else -1), d / 2 + 0.02, 0.32), (0.04, 0.03, 0.04))
    shelves = (0.6, 1.1, 1.6)
    for z in shelves:
        p.add("box", "wood", (0, 0, z), (w - 0.1, d, 0.04), bevel=-1)
    for si, z in enumerate(shelves + (2.15,)):
        x = -0.88
        while x < 0.82:
            if si == 1 and abs(x - 0.25) < 0.12:
                _hskull(p, 0.25, 0.02, z + 0.02, 0.85)
                x += 0.28
                continue
            if si == 2 and abs(x + 0.5) < 0.1:
                p.add("cyl", "brass", (x, 0.02, z + 0.03), (0.12, 0.12, 0.02), seg=6)
                p.add("cyl", "ut_candle", (x, 0.02, z + 0.12), (0.06, 0.06, 0.18), seg=6)
                p.add("cone", "lamp_glow", (x, 0.02, z + 0.25), (0.05, 0.05, 0.09), seg=5)
                x += 0.2
                continue
            kind = rnd.choice(["jar", "jar", "bottle", "books", "tin"] if si < 3 else ["box", "jar"])
            if kind == "jar":
                h = rnd.uniform(0.16, 0.26)
                m = rnd.choice(["glass_amber", "sage", "cream", "glass"])
                p.add("cyl", m, (x, 0.02, z + 0.02 + h / 2), (0.15, 0.15, h), seg=7)
                p.add("cyl", "wood_dark", (x, 0.02, z + 0.03 + h), (0.13, 0.13, 0.03), seg=7)
                x += 0.19
            elif kind == "bottle":
                p.add("cyl", rnd.choice(["glass", "leather", "glass_amber"]), (x, 0.02, z + 0.14), (0.08, 0.08, 0.26), seg=6)
                p.add("cyl", "cream", (x, 0.02, z + 0.3), (0.035, 0.035, 0.07), seg=4)
                x += 0.13
            elif kind == "books":
                for k in range(rnd.randint(2, 4)):
                    h = rnd.uniform(0.2, 0.28)
                    p.add("box", rnd.choice(["ut_purple_d", "brick", "leather", "wood_dark"]), (x + k * 0.06, 0.0, z + 0.02 + h / 2), (0.055, 0.22, h), bevel=-1)
                x += 0.06 * 4 + 0.04
            elif kind == "box":
                p.add("box", rnd.choice(["wood", "wood_light"]), (x + 0.1, -0.02, z + 0.1), (0.26, 0.26, 0.18))
                x += 0.32
            else:
                p.add("cyl", "metal", (x, 0.02, z + 0.08), (0.13, 0.13, 0.14), seg=8)
                x += 0.17
    p.build()


@_kit
def undertaker_chandelier():
    """Wooden wheel chandelier, 1.0 m across, six candles, three chains to a hook 0.42 m above the wheel. Origin at the hook."""
    p = Part("undertaker_chandelier")
    R, zr = 0.5, -0.42
    for i in range(12):
        a = math.tau * i / 12
        p.add("box", "wood_dark", (R * math.cos(a), R * math.sin(a), zr), (0.09, 2 * math.pi * R / 12 + 0.03, 0.08),
              rot=(0, 0, a), bevel=-1)
    for i in range(3):
        a = math.tau * i / 3
        _bone(p, (0, 0, zr), (R * math.cos(a), R * math.sin(a), zr), 0.04, "wood_dark", 4)  # spokes
        _bone(p, (0, 0, -0.08), (R * math.cos(a), R * math.sin(a), zr + 0.04), 0.02, "iron", 4)  # chains
    p.add("cyl", "wood_dark", (0, 0, zr), (0.14, 0.14, 0.12), seg=6)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        x, y = R * math.cos(a), R * math.sin(a)
        h = 0.16 + 0.06 * (i % 3)
        p.add("cyl", "brass", (x, y, zr + 0.05), (0.1, 0.1, 0.03), seg=6)
        p.add("cyl", "ut_candle", (x, y, zr + 0.06 + h / 2), (0.06, 0.06, h), seg=6)
        p.add("cone", "lamp_glow", (x, y, zr + 0.11 + h), (0.05, 0.05, 0.1), seg=5)
    p.add("cyl", "iron", (0, 0, -0.04), (0.08, 0.08, 0.08), seg=6)
    p.build()


@_kit
def undertaker_drapes():
    """Purple curtains tied back either side of a window, under a swag; 1.9 m wide, 2.3 m drop.
    Origin at the middle of the rod; back at y = 0; faces +Y."""
    p = Part("undertaker_drapes")
    p.add("cyl", "iron", (0, 0.08, 0), (0.035, 0.035, 1.95), seg=6, rot=(0, math.pi / 2, 0))
    for sgn in (-1, 1):
        p.add("sphere", "brass", (sgn * 0.99, 0.08, 0), (0.07, 0.07, 0.07))
        prof = [(0.95, 0.0), (0.45, 0.0), (0.72, -1.2), (0.62, -2.3), (0.98, -2.3), (0.86, -1.2)]
        p.add("prism", "ut_purple", (0, 0.08, 0), (1, 0.05, 1), profile=[(sgn * x, z) for x, z in prof])
        for fx, fz in ((0.62, -0.6), (0.8, -0.6), (0.75, -1.8)):
            p.add("box", "ut_purple_d", (sgn * fx, 0.11, fz), (0.03, 0.01, 0.9), rot=(0, sgn * 0.12, 0), bevel=-1)
        p.add("box", "ut_sign", (sgn * 0.79, 0.11, -1.2), (0.2, 0.04, 0.06), bevel=-1)  # tie-back
    _swag(p, -0.95, 0.95, 0.12, 0.05, 0.28, n=8, tails=False)
    p.build()


@_kit
def undertaker_chest():
    """Chest of three drawers 0.9 x 0.45 x 0.85 m with a purple runner, a skull and two candles on
    top; origin: floor, footprint centre; faces +Y."""
    p = Part("undertaker_chest")
    p.add("box", "wood_dark", (0, 0, 0.42), (0.9, 0.45, 0.8))
    p.add("box", "wood", (0, 0, 0.83), (0.96, 0.5, 0.05))
    for i in range(3):
        z = 0.18 + i * 0.24
        p.add("box", "wood", (0, 0.225, z), (0.8, 0.02, 0.2), bevel=-1)
        p.add("sphere", "brass", (0, 0.245, z), (0.04, 0.03, 0.04))
    p.add("box", "ut_purple", (0.05, 0, 0.865), (0.55, 0.52, 0.02), bevel=-1)
    p.add("box", "ut_purple", (0.05, 0.26, 0.76), (0.55, 0.015, 0.2), bevel=-1)
    _hskull(p, -0.22, 0.02, 0.86, 0.9)
    for x, h in ((0.18, 0.2), (0.3, 0.13)):
        p.add("cyl", "brass", (x, 0.0, 0.885), (0.1, 0.1, 0.02), seg=6)
        p.add("cyl", "ut_candle", (x, 0.0, 0.89 + h / 2), (0.06, 0.06, h), seg=6)
        p.add("cone", "lamp_glow", (x, 0.0, 0.94 + h), (0.05, 0.05, 0.09), seg=5)
    p.build()


@_kit
def undertaker_candles():
    """Three church candles on a brass dish, 0.3 m across; origin at the bottom of the dish."""
    p = Part("undertaker_candles")
    p.add("cyl", "brass", (0, 0, 0.01), (0.3, 0.3, 0.02), seg=8)
    for (x, y), h in (((-0.06, 0.03), 0.3), ((0.07, 0.04), 0.2), ((0.0, -0.07), 0.13)):
        p.add("cyl", "ut_candle", (x, y, 0.02 + h / 2), (0.075, 0.075, h), seg=6)
        p.add("cyl", "ut_candle", (x + 0.03, y + 0.02, 0.02 + h * 0.7), (0.025, 0.025, h * 0.5), seg=4)  # drip
        p.add("cone", "lamp_glow", (x, y, 0.07 + h), (0.055, 0.055, 0.11), seg=5)
    p.build()


@_kit
def undertaker_table():
    """Small table 0.6 m square under a purple cloth, a book and a bottle on it; origin: floor,
    centre; faces +Y. Top at 0.75 m."""
    p = Part("undertaker_table")
    for x in (-0.24, 0.24):
        for y in (-0.24, 0.24):
            p.add("box", "wood_dark", (x, y, 0.36), (0.06, 0.06, 0.72), bevel=-1)
    p.add("box", "wood", (0, 0, 0.73), (0.62, 0.62, 0.04))
    p.add("box", "ut_purple", (0, 0, 0.76), (0.68, 0.68, 0.02), bevel=-1)
    for sgn in (-1, 1):
        p.add("prism", "ut_purple", (0, sgn * 0.34, 0.76), (1, 0.015, 1), profile=[(-0.34, 0.0), (0.34, 0.0), (0.34, -0.3), (0.0, -0.42), (-0.34, -0.3)])
        p.add("prism", "ut_purple_d", (sgn * 0.34, 0, 0.76), (1, 0.015, 1), rot=(0, 0, math.pi / 2), profile=[(-0.34, 0.0), (0.34, 0.0), (0.34, -0.3), (0.0, -0.42), (-0.34, -0.3)])
    p.add("box", "leather", (-0.12, -0.08, 0.8), (0.22, 0.3, 0.06), rot=(0, 0, 0.3))
    p.add("cyl", "glass", (0.16, 0.1, 0.9), (0.09, 0.09, 0.26), seg=6)
    p.build()


@_kit
def undertaker_cross():
    """Dark wooden wall cross 0.62 x 1.1 m with a lighter inlay; back at y = 0, origin at its centre."""
    p = Part("undertaker_cross")
    p.add("box", "wood_dark", (0, 0.04, 0), (0.14, 0.08, 1.1))
    p.add("box", "wood_dark", (0, 0.04, 0.22), (0.62, 0.08, 0.14))
    p.add("box", "wood_light", (0, 0.085, 0), (0.05, 0.02, 0.96), bevel=-1)
    p.add("box", "wood_light", (0, 0.085, 0.22), (0.5, 0.02, 0.05), bevel=-1)
    p.build()
