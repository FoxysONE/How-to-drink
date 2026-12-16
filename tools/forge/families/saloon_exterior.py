"""The saloon's exterior (owner's concept sheet "SALOON HOW TO DRINK", 2026-12-11).

Replaces the old saloon_facade. Placed by SaloonWorld at the origin turned by PI, like the facade:
Blender +Y is the street, the hall's walls stand on y in [-16, 0], x in [-6, 6] (Godot x = -Blender x).
The ground-floor walls stay the code-built ones (collision, windows, door); this model clads them,
adds the upper storey with its windows, the gable roof, the arched false front with a bull skull and
the SALOON / HOW TO DRINK boards (Label3D drawn by Godot, see SIGN_* below), the balcony over the porch
on braced posts, red and cream bunting, lanterns, barrels, a bench, crates, a firewood stack and the
brick chimney. Finished with the town style pass (flat palette, per-face AO).
"""
import math, os, random, sys
from core import PALETTE, Part, asset

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "sl_wood": "8E5634", "sl_wood_d": "7A4529", "sl_wood_l": "9E633D",
    "sl_trim": "B6824E", "sl_trim_d": "8F6038", "sl_roof": "5C3E2C", "sl_roof_l": "6C4A34",
    "sl_sign": "D9BE88", "sl_red": "B2432F", "sl_cream": "EDE0C2", "sl_glass": "3A3430",
    "sl_curtain": "9C3A2A",
})
WOODS = ["sl_wood", "sl_wood", "sl_wood_d", "sl_wood_l"]

HW, YF, YB = 6.12, 0.12, -16.12   # outer faces of the code-built walls
TOP1 = 4.1                         # top of the ground floor walls
EAVE, RIDGE = 7.4, 9.0
YP = 2.75                          # porch / balcony front edge
WIN = (1.4, 1.6, 1.75)             # ground floor window w, h, centre height (SaloonWorld.WIN_SIZE / WIN_Y)
# ground-floor openings, Blender x (= -Godot x) for front/back, y for the sides (SaloonWorld.SALOON_WINDOWS)
G_FRONT, G_BACK = [4.0, -4.0], [3.4]
G_LEFT, G_RIGHT = [-1.8, -13.6], [-2.2, -6.6, -13.6]   # Blender +x side = Godot left (the bar wall)
BACK_DOOR = (-1.3, -0.2, -0.1, 2.42)  # x0, x1, z0, z1 (SaloonWorld.BACK_DOOR_X / BACK_DOOR_SIZE)
UP_WIN = (1.0, 1.3, 5.75)          # upper windows w, h, centre height
U_FRONT, U_BACK = [4.3, -4.3], [3.4, -3.4]
U_SIDE = [-2.5, -7.0, -11.5]
SIGN_MAIN = (0.0, 8.75, 4.4, 1.45)     # x, z, w, h (front of the arch)
SIGN_SMALL = (0.0, 7.55, 3.7, 0.62)
SIGN_Y = YF + 0.42                     # plane of the boards


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None, mats=WOODS, depth=0.07):
    z = z0
    while z < z1 - 0.03:
        h = min(rnd.uniform(0.24, 0.3), z1 - z)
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
            d = depth + rnd.uniform(-0.012, 0.01)
            c = fixed + out * d / 2
            m = rnd.choice(mats)
            if along_x:
                p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
            else:
                p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)
        z += h


def _holes(centres, w, h, zc, door=None):
    hs = [(c - w / 2, c + w / 2, zc - h / 2, zc + h / 2) for c in centres]
    if door:
        hs.append(door)
    return hs


def _frame(p, along_x, fixed, out, a, zc, w, h, glass=False, curtain=False):
    def put(u, z, su, sz, d=0.08, m="sl_trim"):
        c = fixed + out * (0.08 + d / 2)
        if along_x:
            p.add("box", m, (a + u, c, z), (su, d, sz), bevel=-1)
        else:
            p.add("box", m, (c, a + u, z), (d, su, sz), bevel=-1)
    put(0, zc + h / 2 + 0.08, w + 0.34, 0.16)
    put(0, zc - h / 2 - 0.06, w + 0.4, 0.12, 0.14, "sl_trim_d")
    for u in (-w / 2 - 0.07, w / 2 + 0.07):
        put(u, zc, 0.14, h + 0.26)
    if glass:  # upper floor: real opening (Godot adds the pane and the inside frame), sash bars, curtains
        def bar(u, z, su, sz, at, d, m):
            c = fixed + out * at
            if along_x:
                p.add("box", m, (a + u, c, z), (su, d, sz), bevel=-1)
            else:
                p.add("box", m, (c, a + u, z), (d, su, sz), bevel=-1)
        # sash bars in the glass plane (SaloonUpstairs puts the pane 4 cm inside the cladding face)
        bar(0, zc, 0.05, h, -0.04, 0.03, "sl_trim_d")
        bar(0, zc + h * 0.1, w, 0.05, -0.04, 0.03, "sl_trim_d")
        if curtain:  # drawn to the sides behind the glass: the same from the street and from the room
            for s in (-1, 1):
                bar(s * (w / 2 - 0.12), zc + 0.03, 0.2, h - 0.1, -0.1, 0.02, "sl_curtain")


def _lantern(p, x, y, z):
    p.add("box", "iron", (x, y - 0.12, z + 0.24), (0.05, 0.26, 0.05), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.22, 0.22, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.15, 0.15, 0.24), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.31), (0.26, 0.26, 0.16), seg=4, rot=(0, 0, 0.785))


def _barrel(p, x, y, z=0.0):
    p.add("cyl", "wood_light", (x, y, z + 0.45), (0.6, 0.6, 0.9), seg=10, taper=0.9)
    for dz in (0.12, 0.45, 0.78):
        p.add("cyl", "iron", (x, y, z + dz), (0.62, 0.62, 0.05), seg=10)


def _bunting(p, x0, x1, y, z, sag=0.35, n=10):
    """Draped swag hung from two rosettes (x0 and x1 at height z), front facing +Y: a fabric band of
    red / cream / red stripes whose top edge sags a little and whose bottom edge sags deep, so the wall
    stays visible above it (the old half-fan was a solid stepped block that hid the wallpaper).
    Each stripe is a run of thin curved panels with alternating pleat depth; back face at y."""
    edges = [0.12, 0.42, 0.66, 1.0]          # stripe edges, share of the full sag (top edge sags 12 %)
    drop = 0.07 + sag * 0.18                 # depth of the band below the attach line at the ends
    mats = ("sl_red", "sl_cream", "sl_red")
    for k in range(n):
        t0, t1 = k / n, (k + 1) / n
        xa, xb = x0 + (x1 - x0) * t0, x0 + (x1 - x0) * t1
        pleat = 0.012 if k % 2 else 0.0
        for s, m in enumerate(mats):
            def zc(t, e):  # height of stripe edge e at t (0..1 along the swag): a catenary-like sine sag
                return z - 0.03 - drop * e - math.sin(math.pi * t) * sag * edges[e]
            prof = [(xa, zc(t0, s + 1)), (xb, zc(t1, s + 1)), (xb, zc(t1, s)), (xa, zc(t0, s))]
            p.add("prism", m, (0, y + 0.012 + pleat + s * 0.003, 0), (1, 0.016, 1), profile=prof)
    for xr in (x0, x1):  # rosettes over the attach points
        p.add("cyl", "sl_cream", (xr, y + 0.035, z - 0.06), (0.16, 0.16, 0.03), rot=(math.pi / 2, 0, 0), seg=8)
        p.add("cyl", "sl_red", (xr, y + 0.05, z - 0.06), (0.08, 0.08, 0.02), rot=(math.pi / 2, 0, 0), seg=6)
        for side in (-1, 1):  # two short tails
            p.add("box", "sl_red", (xr + side * 0.03, y + 0.03, z - 0.2), (0.05, 0.012, 0.2), rot=(0, side * 0.18, 0), bevel=-1)


def _skull(p, x, y, z, s=1.0):
    p.add("box", "bone", (x, y, z), (0.5 * s, 0.24 * s, 0.42 * s))
    p.add("box", "bone", (x, y + 0.04 * s, z - 0.36 * s), (0.28 * s, 0.2 * s, 0.42 * s), rot=(0.12, 0, 0))
    for sg in (-1, 1):
        p.add("box", "charcoal", (x + sg * 0.13 * s, y + 0.13 * s, z + 0.02 * s), (0.1 * s, 0.02, 0.1 * s), bevel=-1)
        p.add("cone", "bone", (x + sg * 0.45 * s, y, z + 0.12 * s), (0.14 * s, 0.14 * s, 0.5 * s), seg=5, rot=(0, sg * 1.3, 0))
        p.add("cone", "bone", (x + sg * 0.74 * s, y, z + 0.3 * s), (0.08 * s, 0.08 * s, 0.26 * s), seg=5, rot=(0, sg * 0.3, 0))


@asset(family="town", budget=16000)
def saloon_exterior():
    rnd = random.Random(1879)
    p = Part("saloon_exterior")
    door = (-1.0, 1.0, -0.1, 2.9)
    gw, gh, gz = WIN
    # ground floor cladding over the code walls (front, back, sides) with their holes
    _planks(p, rnd, True, YF, -HW, HW, 0.0, TOP1, _holes(G_FRONT, gw, gh, gz, door), 1)
    _planks(p, rnd, True, YB, -HW, HW, 0.0, TOP1, _holes(G_BACK, gw, gh, gz, BACK_DOOR), -1)
    _planks(p, rnd, False, HW, YB, YF, 0.0, TOP1, _holes(G_LEFT, gw, gh, gz), 1)
    _planks(p, rnd, False, -HW, YB, YF, 0.0, TOP1, _holes(G_RIGHT, gw, gh, gz), -1)
    for c in G_FRONT:
        _frame(p, True, YF, 1, c, gz, gw, gh)
    for c in G_BACK:
        _frame(p, True, YB, -1, c, gz, gw, gh)
    for c in G_LEFT:
        _frame(p, False, HW, 1, c, gz, gw, gh)
    for c in G_RIGHT:
        _frame(p, False, -HW, -1, c, gz, gw, gh)
    # door trim: posts, lintel and a transom board
    for x in (-1.12, 1.12):
        p.add("box", "sl_trim", (x, YF + 0.12, 1.45), (0.18, 0.12, 2.95))
    p.add("box", "sl_trim", (0, YF + 0.12, 3.0), (2.6, 0.12, 0.22))
    # back door trim: posts and lintel
    bx0, bx1, _, btop = BACK_DOOR
    for x in (bx0 - 0.07, bx1 + 0.07):
        p.add("box", "sl_trim", (x, YB - 0.12, (btop + 0.06) / 2), (0.14, 0.1, btop + 0.06), bevel=-1)
    p.add("box", "sl_trim", ((bx0 + bx1) / 2, YB - 0.12, btop + 0.12), (bx1 - bx0 + 0.42, 0.12, 0.18), bevel=-1)
    # upper storey (walls from the ground floor top to the eaves), its windows, the gables
    uw, uh, uz = UP_WIN
    up_door = (-0.6, 0.6, TOP1 + 0.05, TOP1 + 2.3)
    _planks(p, rnd, True, YF, -HW, HW, TOP1, EAVE, _holes(U_FRONT, uw, uh, uz, up_door), 1)
    _planks(p, rnd, True, YB, -HW, HW, TOP1, EAVE, _holes(U_BACK, uw, uh, uz), -1)
    gable = lambda z: (-HW * max(0.0, (RIDGE - z) / (RIDGE - EAVE)), HW * max(0.0, (RIDGE - z) / (RIDGE - EAVE)))
    _planks(p, rnd, True, YB, -HW, HW, EAVE, RIDGE - 0.1, [], -1, span=gable)
    for sg in (1, -1):
        _planks(p, rnd, False, sg * HW, YB, YF, TOP1, EAVE, _holes(U_SIDE, uw, uh, uz), sg)
        for c in U_SIDE:
            _frame(p, False, sg * HW, sg, c, uz, uw, uh, True, True)
        p.add("box", "sl_trim_d", (sg * (HW + 0.06), (YF + YB) / 2, TOP1 + 0.05), (0.14, YF - YB + 0.2, 0.18), bevel=-1)
    for c in U_FRONT:
        _frame(p, True, YF, 1, c, uz, uw, uh, True, True)
    for c in U_BACK:
        _frame(p, True, YB, -1, c, uz, uw, uh, True, True)
    p.add("box", "sl_trim_d", (0, YB - 0.06, TOP1 + 0.05), (2 * HW + 0.2, 0.14, 0.18), bevel=-1)
    # balcony doorway: open, Godot hangs a swinging panel door in it (SaloonUpstairs); trims only here
    for x in (-0.68, 0.68):
        p.add("box", "sl_trim", (x, YF + 0.12, TOP1 + 1.2), (0.14, 0.12, 2.45))
    p.add("box", "sl_trim", (0, YF + 0.12, TOP1 + 2.45), (1.55, 0.12, 0.18))
    for x in (-HW - 0.05, HW + 0.05):  # corner boards
        for y in (YF + 0.05, YB - 0.05):
            p.add("box", "sl_trim", (x, y, EAVE / 2), (0.2, 0.2, EAVE))
    # gable roof (ridge front to back), fascia, ridge cap
    ang = math.atan2(RIDGE - EAVE, HW)
    ov = 0.45
    slope = math.hypot(HW + ov, (RIDGE - EAVE) * (HW + ov) / HW)
    for sg in (-1, 1):
        y = YB - 0.45
        while y < YF - 0.05:
            bw = min(rnd.uniform(0.34, 0.44), YF - y)
            xm = sg * (HW + ov) / 2
            zm = RIDGE - (RIDGE - EAVE) * abs(xm) / HW + 0.17 + rnd.uniform(-0.01, 0.01)
            p.add("box", rnd.choice(["sl_roof", "sl_roof", "sl_roof_l"]), (xm, y + bw / 2, zm), (slope, bw - 0.02, 0.08),
                  rot=(0, sg * ang, 0), bevel=-1)
            y += bw
        p.add("box", "sl_trim_d", (sg * (HW + ov) / 2, YB - 0.47, RIDGE - (RIDGE - EAVE) * (HW + ov) / 2 / HW + 0.1),
              (slope, 0.07, 0.24), rot=(0, sg * ang, 0), bevel=-1)
        # boarded underlay: the planks above keep their seams, but no daylight leaks into the attic between them
        p.add("box", "sl_wood_d", (sg * (HW + ov) / 2, (YB - 0.45 + YF) / 2, RIDGE - (RIDGE - EAVE) * (HW + ov) / 2 / HW + 0.11),
              (slope, YF - YB + 0.45, 0.04), rot=(0, sg * ang, 0), bevel=-1)
    p.add("box", "sl_trim_d", (0, (YF + YB) / 2 - 0.2, RIDGE + 0.25), (0.3, YF - YB + 0.5, 0.12), bevel=-1)
    # chimney: brick stack on the left (bar) side, toward the back
    cx, cy = 3.6, -11.5
    zr = RIDGE - (RIDGE - EAVE) * cx / HW
    under = lambda x: RIDGE - (RIDGE - EAVE) * x / HW + 0.09  # underside of the roof boards
    # the stack starts at the roof boards, cut along the slope (it used to hang 1.2 m into the attic)
    p.add("prism", "brick", (0, cy, 0), (1, 0.8, 1),
          profile=[(cx - 0.4, under(cx - 0.4)), (cx + 0.4, under(cx + 0.4)), (cx + 0.4, zr + 2.0), (cx - 0.4, zr + 2.0)])
    p.add("box", "brick", (cx, cy, zr + 2.05), (1.0, 1.0, 0.18), bevel=-1)
    p.add("box", "charcoal", (cx, cy, zr + 2.15), (0.5, 0.5, 0.06), bevel=-1)
    # false front: parapet across the front, raised arched centre with the boards and a skull
    fy = YF + 0.15
    _planks(p, rnd, True, fy, -HW - 0.1, HW + 0.1, EAVE, EAVE + 0.75, [], 1)
    p.add("box", "sl_trim", (0, fy + 0.12, EAVE + 0.8), (2 * HW + 0.5, 0.26, 0.16), bevel=-1)
    for x in (-HW - 0.05, -2.75, 2.75, HW + 0.05):
        p.add("box", "sl_trim", (x, fy + 0.1, (EAVE + EAVE + 0.8) / 2 if abs(x) > 3 else 8.8), (0.28, 0.22, 0.8 if abs(x) > 3 else 2.8))
    for x in (-HW, HW):  # side finials
        p.add("box", "sl_trim_d", (x, fy + 0.1, EAVE + 1.0), (0.4, 0.3, 0.3), bevel=-1)
    arch = lambda z: (-2.75 * min(1.0, math.sqrt(max(0.0, 1 - ((z - 9.6) / 1.2) ** 2))) if z > 9.6 else -2.75,
                      2.75 * min(1.0, math.sqrt(max(0.0, 1 - ((z - 9.6) / 1.2) ** 2))) if z > 9.6 else 2.75)
    _planks(p, rnd, True, fy + 0.02, -2.75, 2.75, EAVE + 0.75, 10.75, [], 1, span=arch)
    for k in range(13):  # arched cap
        a = math.pi * k / 12
        p.add("box", "sl_trim", (-2.85 * math.cos(a), fy + 0.2, 9.6 + 1.25 * math.sin(a)), (0.72, 0.24, 0.2),
              rot=(0, -(math.atan2(1.25 * math.cos(a), 2.85 * math.sin(a) + 1e-6)), 0), bevel=-1)
    sx, sz, sw, sh = SIGN_MAIN
    p.add("box", "sl_sign", (sx, SIGN_Y - 0.03, sz), (sw, 0.07, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "wood_dark", (sx, SIGN_Y, sz + dz), (sw + 0.18, 0.08, 0.11), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "wood_dark", (sx + dx, SIGN_Y, sz), (0.11, 0.08, sh + 0.18), bevel=-1)
    tx, tz, tw, th = SIGN_SMALL
    p.add("box", "sl_sign", (tx, SIGN_Y - 0.03, tz), (tw, 0.07, th), bevel=-1)
    for dz in (-th / 2, th / 2):
        p.add("box", "wood_dark", (tx, SIGN_Y, tz + dz), (tw + 0.14, 0.08, 0.08), bevel=-1)
    for dx in (-tw / 2, tw / 2):
        p.add("box", "wood_dark", (tx + dx, SIGN_Y, tz), (0.08, 0.08, th + 0.14), bevel=-1)
    for dx in (-1.2, 1.2):  # chains from the main board
        p.add("box", "iron", (dx, SIGN_Y - 0.02, (tz + th / 2 + sz - sh / 2) / 2), (0.04, 0.04, sz - sh / 2 - tz - th / 2 + 0.05), bevel=-1)
    _skull(p, 0.0, fy + 0.35, 10.05, 0.9)
    # balcony over the porch: deck on beams, braced posts from the ground, turned railing, bunting
    pw = 2 * HW + 0.5
    posts = (-5.9, -2.0, 2.0, 5.9)
    for x in posts:
        p.add("box", "sl_trim", (x, YP - 0.25, TOP1 / 2), (0.24, 0.24, TOP1))
        p.add("box", "sl_trim_d", (x, YP - 0.25, 0.08), (0.32, 0.32, 0.16), bevel=-1)
        for d in (-1, 1):
            if abs(x + d * 0.4) < pw / 2:
                p.add("box", "sl_trim_d", (x + d * 0.3, YP - 0.25, TOP1 - 0.42), (0.09, 0.1, 0.8), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "sl_trim_d", (x, YP - 0.55, TOP1 - 0.4), (0.09, 0.09, 0.85), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "sl_trim", (0, YP - 0.25, TOP1 - 0.1), (pw + 0.1, 0.26, 0.24), bevel=-1)
    for x in posts:
        p.add("box", "sl_trim_d", (x, (YF + YP) / 2, TOP1 - 0.08), (0.18, YP - YF, 0.2), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.18, 0.24), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + 0.05, TOP1 + 0.06),
              (bw - 0.015, YP - YF + 0.1, 0.08), bevel=-1)
        x += bw
    ry = YP - 0.08
    p.add("box", "sl_trim", (0, ry, TOP1 + 1.05), (pw, 0.14, 0.12), bevel=-1)
    p.add("box", "sl_trim_d", (0, ry, TOP1 + 0.2), (pw, 0.1, 0.08), bevel=-1)
    for sg in (-1, 1):
        p.add("box", "sl_trim", (sg * (pw / 2 - 0.05), (YF + ry) / 2, TOP1 + 1.05), (0.12, ry - YF, 0.12), bevel=-1)
        p.add("box", "sl_trim_d", (sg * (pw / 2 - 0.05), (YF + ry) / 2, TOP1 + 0.2), (0.08, ry - YF, 0.08), bevel=-1)
    k = 0
    x = -pw / 2 + 0.1
    while x < pw / 2 - 0.05:
        p.add("box", "sl_trim" if k % 2 else "sl_trim_d", (x, ry, TOP1 + 0.62), (0.07, 0.07, 0.82), bevel=-1)
        x += 0.24
        k += 1
    for x in posts:
        p.add("box", "sl_trim", (x, ry, TOP1 + 0.7), (0.16, 0.16, 1.3), bevel=-1)
    for a, b in ((-5.9, -2.0), (2.0, 5.9)):
        _bunting(p, a + 0.15, b - 0.15, YP - 0.08, TOP1 - 0.25, 0.55)
        _bunting(p, a + 0.2, b - 0.2, ry + 0.08, TOP1 + 1.0, 0.4)
    # porch deck (flush, as before) with plank seams
    x = -pw / 2 + 0.05
    while x < pw / 2 - 0.1:
        bw = min(rnd.uniform(0.2, 0.26), pw / 2 - 0.05 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light"]), (x + bw / 2, (YF + YP) / 2 + 0.05, 0.04),
              (bw - 0.015, YP - YF + 0.1, 0.08), bevel=-1)
        x += bw
    # lanterns by the door and on the corner posts
    for lx in (-1.55, 1.55):
        _lantern(p, lx, YF + 0.28, 2.35)
    for lx in (-5.9, 5.9):
        _lantern(p, lx, YP - 0.45, 2.6)
    # hitching rails in front of the porch (same place as the old facade's)
    for x in (-4.5, -1.8, 1.8, 4.5):
        p.add("box", "wood_dark", (x, 3.9, 0.45), (0.12, 0.12, 0.9))
    for x in (-3.15, 3.15):
        p.add("cyl", "wood", (x, 3.9, 0.82), (0.09, 0.09, 2.8), rot=(0, math.pi / 2, 0), seg=6)
    # dressing: barrels, a bench, crates on the porch; firewood stack against the left side, between its windows
    _barrel(p, 4.9, 1.0, 0.08)
    _barrel(p, -5.3, 0.75, 0.08)
    p.add("box", "wood_light", (3.0, 0.62, 0.52), (1.6, 0.4, 0.06))
    p.add("box", "wood", (3.0, 0.44, 0.84), (1.6, 0.05, 0.32), bevel=-1)
    for dx in (-0.65, 0.65):
        p.add("box", "wood_dark", (3.0 + dx, 0.62, 0.3), (0.07, 0.36, 0.44), bevel=-1)
    p.add("box", "wood_light", (-4.2, 0.8, 0.43), (0.7, 0.7, 0.7), rot=(0, 0, 0.15))
    p.add("box", "wood", (-4.25, 0.8, 1.0), (0.5, 0.5, 0.45), rot=(0, 0, -0.2))
    fx = HW + 0.5
    for row in range(5):
        for i in range(7 - (row % 2)):
            y = -6.2 - i * 0.34 - (0.17 if row % 2 else 0)  # between the side windows (it hid one)
            p.add("cyl", rnd.choice(["wood", "wood_light", "wood_dark"]), (fx, y, 0.18 + row * 0.3), (0.3, 0.3, 0.9), seg=6,
                  rot=(0, math.pi / 2, 0))
    p.add("box", "sl_roof", (fx + 0.1, -7.25, 1.75), (1.3, 2.8, 0.06), rot=(0, -0.35, 0), bevel=-1)
    for y in (-6.0, -8.5):
        p.add("box", "sl_trim_d", (fx + 0.4, y, 0.85), (0.12, 0.12, 1.7))
    ob = p.build()
    convert_refs.STYLE["saloon_exterior"] = {}
    convert_refs.stylize(ob, "saloon_exterior")


# Godot (facade-local) sign placement, read by SaloonWorld: centre [x, y, z] in the model's glTF space.
def sign_local(sign):
    return [round(sign[0], 3), round(sign[1], 3), round(-SIGN_Y - 0.01, 3)]


@asset(family="decor", budget=600)
def bunting_swag():
    """Red and cream bunting swag for an inside wall: 1.8 m wide, hung from its top edge at z = 0,
    back at y = 0, front +Y. Godot: SaloonWorld hangs it over the bar and the windows."""
    p = Part("bunting_swag")
    _bunting(p, -0.9, 0.9, 0.0, 0.0, 0.42)
    ob = p.build()
    convert_refs.STYLE["bunting_swag"] = {}
    convert_refs.stylize(ob, "bunting_swag")
