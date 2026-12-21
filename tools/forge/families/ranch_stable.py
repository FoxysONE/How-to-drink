"""The ranch stables (owner's concept sheet "RANCH ECURIES", 2026-12-11), by the meadow west of town.

A plank barn with a tall central nave (gable roof, ridge front to back) and a lower lean-to wing on each
side: the front gable carries the sign board (Label3D keys SIGN_RANCH_STABLES / _SMALL) under a bull
skull; a wide aisle doorway framed by posts, a tie beam and knee braces, its two X-braced leaves swung
open against the wall; a box opening with a half door in each wing; a closed X-braced double door at the
back; a window in each side wall, a chimney, lanterns, a barrel, hay bales and a ranch fence on both
sides with a saddle on the right one. Finished with the town style pass. Writes
assets/models/town_ranch_stables.json. Front = Blender +Y (Godot -Z); from the front the viewer's left
is +x (no mirror). Origin: ground, middle of the body. Also builds the interior props bull_skull,
tool_rack and wall_shelf.
"""
import json, math, os, random, sys
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "rs_wood": "855433", "rs_wood_d": "6E4329", "rs_wood_l": "96613C",   # plank walls
    "rs_trim": "A97B4D", "rs_trim_d": "8A5F3A",                          # posts, beams, frames
    "rs_roof": "74503A", "rs_roof_l": "84603F", "rs_sign": "C9A06A", "rs_bone": "E6DAC2", "rs_chim": "8A5444",
})
WOODS = ["rs_wood", "rs_wood", "rs_wood_d", "rs_wood_l"]

W, HW, NH = 10.0, 5.0, 2.5   # width, half width, half width of the nave
YF, YB = 4.0, -4.0
FL = 0.1
WE, WR = 3.2, 4.15           # wing eave (side walls), wing roof top against the nave
NE, RIDGE = 4.3, 6.4         # nave eave, ridge
DOOR = (-1.5, 1.5, 3.0)      # aisle doorway x0, x1, top
# openings: (side, along, z centre, width, height, glass)
OPENINGS = [("front", 3.75, 1.8, 1.4, 1.0, False), ("front", -3.75, 1.8, 1.4, 1.0, False),
            ("left", -0.2, 2.0, 0.8, 0.7, True), ("right", -2.5, 2.0, 0.8, 0.7, True)]
SIGN = (0.0, 4.7, 2.8, 1.15)  # x, z centre, width, height


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _span(z):
    """Half width of the front/back wall at height z: full under the wings, then the wing roofs, then the nave gable."""
    if z <= WE:
        return HW
    if z <= WR:
        return HW - (z - WE) / (WR - WE) * (HW - NH)
    return NH * min(1.0, max(0.0, (RIDGE - z) / (RIDGE - NE)))


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h, _ in OPENINGS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, gable=False):
    z = z0
    while z < z1 - 0.03:
        h = min(rnd.uniform(0.24, 0.3), z1 - z)
        hw = _span(z + h / 2) if gable else None
        a0, a1 = (-hw, hw) if gable else (s0, s1)
        if a1 - a0 < 0.05:
            break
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
            m = rnd.choice(WOODS)
            if along_x:
                p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
            else:
                p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)
        z += h


def _frame(p, side, a, zc, w, h):
    if side in ("front", "back"):
        y = YF + 0.03 if side == "front" else YB - 0.03
        put = lambda u, z, sx, sz, d=0.07, m="rs_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="rs_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.06, w + 0.28, 0.12)
    put(0, zc - h / 2 - 0.05, w + 0.3, 0.1, 0.12, "rs_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.2)
    if side in ("left", "right"):  # window cross bars
        put(0, zc, 0.05, h, 0.04, "rs_trim_d")
        put(0, zc, w, 0.05, 0.04, "rs_trim_d")


def _x_leaf(p, x0, x1, y, z0, z1, d=0.06):
    """A plank door leaf with a frame and an X brace, in the plane y (facing +-Y)."""
    w, h = x1 - x0, z1 - z0
    n = max(3, int(w / 0.3))
    for i in range(n):
        p.add("box", "rs_trim" if i % 2 else "rs_wood_l", (x0 + w * (i + 0.5) / n, y, (z0 + z1) / 2), (w / n - 0.015, d, h), bevel=-1)
    yo = y + math.copysign(d / 2 + 0.02, y)
    for z in (z0 + 0.08, z1 - 0.08):
        p.add("box", "rs_trim_d", ((x0 + x1) / 2, yo, z), (w, 0.05, 0.14), bevel=-1)
    for x in (x0 + 0.07, x1 - 0.07):
        p.add("box", "rs_trim_d", (x, yo, (z0 + z1) / 2), (0.14, 0.05, h), bevel=-1)
    diag = math.hypot(w - 0.14, h - 0.16)
    a = math.atan2(h - 0.16, w - 0.14)
    for sgn in (-1, 1):
        p.add("box", "rs_trim_d", ((x0 + x1) / 2, yo, (z0 + z1) / 2), (diag, 0.045, 0.12), rot=(0, sgn * a, 0), bevel=-1)


def _lantern(p, x, y, z, out=1):
    p.add("box", "iron", (x, y - out * 0.1, z + 0.22), (0.05, 0.2, 0.05), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.22), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))


def _bale(p, x, y, z, rot=0.0):
    p.add("box", "hay", (x, y, z + 0.23), (1.0, 0.5, 0.46), rot=(0, 0, rot))
    c, s = math.cos(rot), math.sin(rot)
    for dx in (-0.25, 0.25):
        p.add("box", "dry", (x + c * dx, y + s * dx, z + 0.23), (0.03, 0.52, 0.48), rot=(0, 0, rot), bevel=-1)


def _skull(p, x, y, z, s=1.0, mat="rs_bone"):
    """Bull skull facing +Y: cranium, tapering snout, eye holes, horns curling up."""
    p.add("box", mat, (x, y, z + 0.1 * s), (0.34 * s, 0.14 * s, 0.26 * s))
    p.add("box", mat, (x, y, z - 0.14 * s), (0.22 * s, 0.12 * s, 0.3 * s), bevel=-1)
    p.add("box", mat, (x, y, z - 0.31 * s), (0.17 * s, 0.11 * s, 0.1 * s), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "charcoal", (x + sgn * 0.08 * s, y + 0.07 * s, z + 0.05 * s), (0.07 * s, 0.02, 0.07 * s), bevel=-1)
        p.add("box", "charcoal", (x + sgn * 0.04 * s, y + 0.06 * s, z - 0.32 * s), (0.03 * s, 0.02, 0.04 * s), bevel=-1)
        p.add("box", mat, (x + sgn * 0.3 * s, y, z + 0.16 * s), (0.3 * s, 0.09 * s, 0.09 * s), rot=(0, -sgn * 0.25, 0), bevel=-1)
        p.add("box", mat, (x + sgn * 0.5 * s, y, z + 0.27 * s), (0.18 * s, 0.07 * s, 0.07 * s), rot=(0, -sgn * 0.9, 0), bevel=-1)
        p.add("cone", mat, (x + sgn * 0.56 * s, y, z + 0.41 * s), (0.07 * s, 0.07 * s, 0.16 * s), seg=4, rot=(0, sgn * 0.3, 0))


def _fence(p, x0, y0, x1, y1, posts):
    for k in range(posts):
        t = k / (posts - 1)
        p.add("box", "rs_trim", (x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, 0.6), (0.14, 0.14, 1.2))
    ln = math.hypot(x1 - x0, y1 - y0)
    a = math.atan2(y1 - y0, x1 - x0)
    for z in (0.5, 0.98):
        p.add("box", "rs_trim_d", ((x0 + x1) / 2, (y0 + y1) / 2, z), (ln + 0.1, 0.07, 0.13), rot=(0, 0, a), bevel=-1)


def _saddle(p, x, y, z):
    """Saddle thrown over a fence rail running along y."""
    p.add("box", "leather", (x, y, z + 0.05), (0.5, 0.62, 0.1))
    for sgn in (-1, 1):
        p.add("box", "leather", (x + sgn * 0.26, y, z - 0.22), (0.06, 0.55, 0.5), rot=(0, sgn * 0.15, 0), bevel=-1)
    p.add("box", "leather", (x, y + 0.26, z + 0.17), (0.26, 0.12, 0.18), bevel=-1)
    p.add("cyl", "leather", (x, y + 0.32, z + 0.3), (0.07, 0.07, 0.14), seg=6)
    p.add("box", "brick", (x, y - 0.05, z + 0.11), (0.42, 0.4, 0.03), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "iron", (x + sgn * 0.3, y, z - 0.52), (0.04, 0.14, 0.08), bevel=-1)


def _roof_strips(p, rnd, x_in, x_out, z_in, z_out, y0, y1, mats):
    """Board strips running down a slope from (x_in, z_in) to (x_out, z_out), laid along y."""
    sgn = 1 if x_out > x_in else -1
    ln = math.hypot(x_out - x_in, z_out - z_in)
    ang = math.atan2(z_in - z_out, abs(x_out - x_in))
    y = y0
    while y < y1 - 0.05:
        bw = min(rnd.uniform(0.32, 0.42), y1 - y)
        p.add("box", rnd.choice(mats), ((x_in + x_out) / 2, y + bw / 2, (z_in + z_out) / 2 + 0.17 + rnd.uniform(-0.01, 0.01)),
              (ln, bw - 0.02, 0.08), rot=(0, sgn * ang, 0), bevel=-1)
        y += bw


@asset(family="town", budget=12000)
def town_ranch_stables():
    rnd = random.Random(1878)
    p = Part("town_ranch_stables")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    # walls: front and back follow the nave + wings outline, sides stop at the wing eaves
    _planks(p, rnd, True, YF, -HW, HW, 0.0, RIDGE - 0.12, _holes("front"), 1, gable=True)
    _planks(p, rnd, True, YB, -HW, HW, 0.0, RIDGE - 0.12, _holes("back"), -1, gable=True)
    _planks(p, rnd, False, HW, YB, YF, 0.0, WE, _holes("left"), 1)
    _planks(p, rnd, False, -HW, YB, YF, 0.0, WE, _holes("right"), -1)
    for sgn in (-1, 1):  # nave clerestory strip where the wing roofs meet the nave
        p.add("box", "rs_wood_d", (sgn * NH, 0, (WR + NE) / 2 + 0.1), (0.12, YF - YB, NE - WR + 0.3), bevel=-1)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "rs_trim", (x, y, WE / 2), (0.2, 0.2, WE))
    for y in (YF + 0.05, YB - 0.05):
        p.add("box", "rs_trim_d", (0, y, WE - 0.05), (W + 0.2, 0.14, 0.16), bevel=-1)
    # roofs: nave (ridge along y) and the two lean-to wings
    ov_y = 0.45
    for sgn in (-1, 1):
        _roof_strips(p, rnd, 0.0, sgn * (NH + 0.4), RIDGE, NE - 0.4 * (RIDGE - NE) / NH, YB - ov_y, YF + ov_y, ["rs_roof", "rs_roof", "rs_roof_l"])
        _roof_strips(p, rnd, sgn * (NH - 0.05), sgn * (HW + 0.45), WR - 0.06, WE - 0.45 * (WR - WE) / (HW - NH), YB - 0.3, YF + 0.3,
                     ["rs_roof_l", "rs_roof", "rs_roof_l"])
        # bargeboards along the nave gable and the wing slopes, front and back
        nang = math.atan2(RIDGE - NE, NH)
        nl = math.hypot(NH + 0.4, (RIDGE - NE) * (NH + 0.4) / NH)
        wang = math.atan2(WR - WE, HW - NH)
        wl = math.hypot(HW - NH + 0.5, (WR - WE) * (HW - NH + 0.5) / (HW - NH))
        for y in (YF + ov_y + 0.02, YB - ov_y - 0.02):
            p.add("box", "rs_trim_d", (sgn * (NH + 0.4) / 2, y, RIDGE - (RIDGE - NE) * (NH + 0.4) / 2 / NH + 0.1),
                  (nl, 0.08, 0.26), rot=(0, sgn * nang, 0), bevel=-1)
        for y in (YF + 0.32, YB - 0.32):
            xm = sgn * (NH + (HW - NH + 0.45) / 2)
            p.add("box", "rs_trim_d", (xm, y, WR - (WR - WE) * (abs(xm) - NH) / (HW - NH) + 0.1),
                  (wl, 0.07, 0.22), rot=(0, sgn * wang, 0), bevel=-1)
    p.add("box", "rs_trim_d", (0, 0, RIDGE + 0.26), (0.3, YF - YB + 2 * ov_y + 0.1, 0.12), bevel=-1)
    cx, cy = 1.0, -2.2  # chimney on the nave roof
    zr = RIDGE - (RIDGE - NE) * cx / NH
    p.add("box", "rs_chim", (cx, cy, zr + 0.45), (0.55, 0.55, 1.3))
    p.add("box", "rs_trim_d", (cx, cy, zr + 1.12), (0.7, 0.7, 0.1), bevel=-1)
    # aisle doorway: posts, tie beam, knee braces, the two leaves swung open against the wall
    x0, x1, top = DOOR
    for x in (x0 - 0.12, x1 + 0.12):
        p.add("box", "rs_trim", (x, YF + 0.1, top / 2 + 0.15), (0.24, 0.24, top + 0.3))
        p.add("box", "rs_trim_d", (x, YF + 0.1, 0.06), (0.32, 0.32, 0.12), bevel=-1)
    p.add("box", "rs_trim", (0, YF + 0.12, top + 0.32), (x1 - x0 + 2.6, 0.26, 0.26))
    for x in (x0 - 0.12, x1 + 0.12):
        d = -1 if x < 0 else 1
        p.add("box", "rs_trim_d", (x - d * 0.32, YF + 0.16, top - 0.08), (0.1, 0.1, 0.85), rot=(0, -d * 0.785, 0), bevel=-1)
        p.add("box", "rs_trim_d", (x + d * 0.32, YF + 0.16, top - 0.08), (0.1, 0.1, 0.85), rot=(0, d * 0.785, 0), bevel=-1)
    for sgn in (-1, 1):
        _x_leaf(p, min(sgn * 1.66, sgn * 2.92), max(sgn * 1.66, sgn * 2.92), YF + 0.09, FL + 0.02, top - 0.08)
    # box openings: frames and lower half doors with an X brace
    for s, a, z, w, h, glass in OPENINGS:
        _frame(p, s, a, z, w, h)
        if s == "front":
            _x_leaf(p, a - w / 2, a + w / 2, YF + 0.02, FL, z - h / 2 - 0.02, d=0.05)
    # closed X-braced double door at the back, in a frame
    for sgn in (-1, 1):
        _x_leaf(p, min(0, sgn * 1.5), max(0, sgn * 1.5), YB - 0.06, FL, 3.0)
    p.add("box", "rs_trim", (0, YB - 0.1, 3.08), (3.3, 0.1, 0.16), bevel=-1)
    for x in (-1.58, 1.58):
        p.add("box", "rs_trim", (x, YB - 0.1, 1.55), (0.16, 0.1, 3.1), bevel=-1)
    p.add("box", "iron", (0.12, YB - 0.16, 1.5), (0.06, 0.04, 0.3), bevel=-1)
    p.add("box", "iron", (-0.12, YB - 0.16, 1.5), (0.06, 0.04, 0.3), bevel=-1)
    # sign board under the bull skull, horseshoe hung on the board
    sx, sz, sw, sh = SIGN
    sy = YF + 0.2
    p.add("box", "rs_sign", (sx, sy, sz), (sw, 0.08, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "wood_dark", (sx, sy + 0.04, sz + dz), (sw + 0.16, 0.09, 0.11), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "wood_dark", (sx + dx, sy + 0.04, sz), (0.11, 0.09, sh + 0.16), bevel=-1)
    _skull(p, 0.0, YF + 0.16, sz + sh / 2 + 0.5, 1.1)
    # lanterns at the front corners, barrel, hay, fences with the saddle
    _lantern(p, HW - 0.3, YF + 0.16, 2.45)
    _lantern(p, -HW + 0.3, YF + 0.16, 2.45)
    p.add("cyl", "wood_light", (4.55, YF + 0.75, 0.45), (0.58, 0.58, 0.9), seg=10, taper=0.92)
    for dz in (0.12, 0.78):
        p.add("cyl", "iron", (4.55, YF + 0.75, dz), (0.6, 0.6, 0.05), seg=10)
    _bale(p, 3.3, YF + 0.6, 0.0, 0.03)
    _bale(p, 3.5, YF + 0.95, 0.0, -0.05)
    _bale(p, 3.35, YF + 0.75, 0.46, 0.1)
    _bale(p, -2.3, YF + 0.55, 0.0, 0.0)
    _bale(p, -2.25, YF + 0.55, 0.46, -0.06)
    for sgn in (-1, 1):
        _fence(p, sgn * (HW + 0.15), YF - 0.25, sgn * (HW + 2.6), YF - 0.25, 3)
        _fence(p, sgn * (HW + 2.6), YF - 0.25, sgn * (HW + 2.6), YF - 4.6, 3)
    _saddle(p, -(HW + 2.6), YF - 1.4, 1.05)
    for k in range(10):  # lasso coiled on the left fence post
        a = k * math.tau / 10
        p.add("box", "hay", (HW + 1.38 + 0.2 * math.cos(a), YF - 0.34, 0.75 + 0.2 * math.sin(a)), (0.045, 0.045, 0.13),
              rot=(0, -a, 0), bevel=-1)
    ob = p.build()
    convert_refs.STYLE["town_ranch_stables"] = {}
    convert_refs.stylize(ob, "town_ranch_stables")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, 3.1)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, z, w, h, glass in OPENINGS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (HW, a, z), "right": (-HW, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side]), "glass": glass})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -YF, "porch_y": FL, "ramp_in": False, "top_step_z": -YF, "windows": wins,
        "sign": {"text": "SIGN_RANCH_STABLES", "small": "SIGN_RANCH_STABLES_SMALL", "small_pos": [0.0, 0.33], "text_y": -0.13,
                 "center": g((SIGN[0], YF + 0.25, SIGN[1])), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_ranch_stables.json"), "w") as f:
        json.dump(info, f, indent=1)


# ---------------------------------------------------------------- interior props
@asset(family="props", budget=600)
def bull_skull():
    """Bull skull trophy for a wall: back face at y = 0, origin at the bottom of the snout."""
    p = Part("bull_skull")
    _skull(p, 0.0, 0.09, 0.36, 1.0, "cream")
    p.build()


@asset(family="props", budget=900)
def tool_rack():
    """Plank board for a wall (back at y = 0, 1.4 m wide, bottom at z = 0) with hanging tools:
    hammer, saw, tongs, horseshoes, a coil of rope."""
    p = Part("tool_rack")
    for i in range(5):
        p.add("box", "wood" if i % 2 else "wood_light", (-0.56 + i * 0.28, 0.02, 0.45), (0.27, 0.04, 0.9), bevel=-1)
    for z in (0.12, 0.8):
        p.add("box", "wood_dark", (0, 0.05, z), (1.42, 0.03, 0.08), bevel=-1)
    p.add("box", "wood_light", (-0.45, 0.09, 0.42), (0.05, 0.03, 0.42), bevel=-1)   # hammer
    p.add("box", "iron", (-0.45, 0.1, 0.64), (0.2, 0.05, 0.07), bevel=-1)
    p.add("box", "metal", (-0.12, 0.08, 0.42), (0.2, 0.02, 0.5), rot=(0, 0.05, 0), bevel=-1)  # saw
    p.add("box", "wood_dark", (-0.12, 0.09, 0.71), (0.14, 0.04, 0.1), bevel=-1)
    for sgn in (-1, 1):  # tongs
        p.add("box", "iron", (0.16 + sgn * 0.03, 0.09, 0.42), (0.025, 0.025, 0.46), rot=(0, sgn * 0.08, 0), bevel=-1)
    for k, x in enumerate((0.38, 0.55)):  # horseshoes
        for j in range(7):
            a = math.pi * (0.1 + 0.8 * j / 6) + math.pi
            p.add("box", "iron", (x + 0.07 * math.cos(a), 0.08, 0.58 - 0.07 * math.sin(a)), (0.045, 0.03, 0.03), rot=(0, a + math.pi / 2, 0), bevel=-1)
    for j in range(10):  # rope coil
        a = j * math.tau / 10
        p.add("box", "hay", (0.46 + 0.13 * math.cos(a), 0.09, 0.3 + 0.13 * math.sin(a)), (0.04, 0.04, 0.09), rot=(0, -a, 0), bevel=-1)
    p.build()


@asset(family="props", budget=900)
def wall_shelf():
    """Two plank shelves on brackets (back at y = 0, 1.4 m wide, bottom shelf at 1.2 m) with tins,
    bottles and a toolbox."""
    p = Part("wall_shelf")
    rnd = random.Random(7)
    for z in (1.2, 1.65):
        p.add("box", "wood_light", (0, 0.17, z), (1.4, 0.32, 0.04), bevel=-1)
        for x in (-0.55, 0.55):
            p.add("box", "wood_dark", (x, 0.1, z - 0.12), (0.04, 0.2, 0.2), bevel=-1)
    for z in (1.22, 1.67):
        x = -0.6
        while x < 0.5:
            kind = rnd.choice(["tin", "bottle", "jar"])
            if kind == "bottle":
                p.add("cyl", rnd.choice(["leather", "sage"]), (x, 0.17, z + 0.12), (0.08, 0.08, 0.24), seg=6)
            elif kind == "jar":
                p.add("cyl", "cream", (x, 0.17, z + 0.08), (0.12, 0.12, 0.16), seg=6)
            else:
                p.add("cyl", "metal", (x, 0.17, z + 0.06), (0.13, 0.13, 0.12), seg=8)
            x += rnd.uniform(0.15, 0.24)
    p.add("box", "brick", (0.45, 0.17, 1.33), (0.34, 0.2, 0.18))  # toolbox
    p.add("box", "iron", (0.45, 0.17, 1.45), (0.2, 0.03, 0.04), bevel=-1)
    p.build()
