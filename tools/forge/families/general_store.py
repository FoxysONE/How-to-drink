"""General store (owner's concept sheet "GENERAL STORE", 2026-12-12), on the north-row general_store lot.

Barn-red plank store under a gable roof (ridge parallel to the street) hidden behind a stepped false
front with an arched crown and a flour sack on top; an arched cream sign board (Label3D key
SIGN_GENERAL_STORE), a raised porch under a red and cream striped awning with a scalloped valance,
wide front steps, six-pane windows either side of the door, a hanging OUVERT board (blank: TownSim's
OPEN/CLOSED Label3D sits on it, at door_x + 1.35, 1.55 m), lanterns on the posts, barrels, sacks, an apple crate,
crates, a coiled rope, a wagon wheel, side railings, a stone chimney over the stove and an open
woodshed with firewood on the +x side. Finished with the town style pass.
Writes assets/models/town_general_store.json. Also builds the store props (gstore_*).
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "gs_red": "8E3A28", "gs_red_d": "77301F", "gs_red_l": "A04632",
    "gs_trim": "B5875A", "gs_trim_d": "8A6340",
    "gs_roof": "5E4637", "gs_roof_l": "6E5444", "gs_sign": "D8BF8E", "gs_stone": "8A8278",
    "gs_awn_r": "B0402E", "gs_awn_c": "E8D9B8", "apple": "B83A2A",
})
REDS = ["gs_red", "gs_red", "gs_red_d", "gs_red_l"]

W, HW = 7.6, 3.8
YF, YB = 1.2, -4.2
FL = 0.45
EAVE = 3.45                     # side eaves (front and back walls top)
PITCH = 0.55                    # gable slope; ridge parallel to the street
YM = (YF + YB) / 2              # ridge line
RIDGE = EAVE + (YF - YM) * PITCH
YP = 3.0                        # porch edge (top step nosing)
STEP_D, STEPS = 0.32, 2         # two steps below the porch
DOOR = (-0.55, 0.55, 2.7)       # x0, x1, top (absolute)
# (side, along, z centre, width, height); along = x on front/back, y on the sides
WINDOWS = [("front", 2.2, 1.75, 1.5, 1.35), ("front", -2.2, 1.75, 1.5, 1.35),
           ("left", -0.25, 1.8, 0.9, 1.1), ("right", -0.6, 1.8, 0.9, 1.1),
           ("back", 1.2, 1.9, 1.0, 1.0)]
FRONT_STEPS = [(HW, 4.6), (2.8, 5.2)]   # (half width, top z) of the false front shoulders
ARCH = (2.4, 5.2, 0.55)                 # crown: half width, base z, rise
SIGN = (0.0, 4.5, 3.7, 1.2)             # x, z centre, width, height
OPEN_SIGN = (DOOR[0] + DOOR[1]) / 2 + 1.35, YF + 0.075, 1.55  # board behind TownSim's OPEN/CLOSED label
CHIMNEY = (-3.15, -3.5)                 # over Interiors._general_store's stove


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def roof_z(y):
    return EAVE + ((YF - YB) / 2 - abs(y - YM)) * PITCH


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None, top=None):
    """Horizontal planks; span(zc) clips a row (false front); top(a) cuts a sloped (gable) edge."""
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
                n = max(1, int((b - a) / 0.45))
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
    m = rnd.choice(REDS)
    if along_x:
        p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
    else:
        p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)


def _frame(p, side, a, zc, w, h):
    """Trimmed six-pane window (two mullions, one transom)."""
    if side in ("front", "back"):
        y = YF + 0.03 if side == "front" else YB - 0.03
        put = lambda u, z, sx, sz, d=0.07, m="gs_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="gs_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.08, w + 0.32, 0.16)
    put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, 0.16, "gs_trim_d")
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.22)
    for u in (-w / 6, w / 6):
        put(u, zc, 0.04, h, 0.04, "gs_trim_d")
    put(0, zc + h * 0.04, w, 0.04, 0.04, "gs_trim_d")


def _lantern(p, x, y, z):
    p.add("box", "iron", (x, y - 0.12, z + 0.42), (0.04, 0.26, 0.04), bevel=-1)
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


def _sack(p, x, y, z, s=1.0, rot=0.0):
    p.add("sphere", "sand", (x, y, z + 0.27 * s), (0.48 * s, 0.38 * s, 0.56 * s), sub=1, rot=(0, 0, rot))
    p.add("cyl", "sand", (x, y, z + 0.58 * s), (0.18 * s, 0.16 * s, 0.14 * s), seg=6, taper=0.6)
    p.add("cyl", "wood_dark", (x, y, z + 0.54 * s), (0.2 * s, 0.18 * s, 0.04 * s), seg=6)


def _apples(p, x, y, z, w=0.6, d=0.42, rnd=None):
    p.add("box", "wood_light", (x, y, z + 0.13), (w, d, 0.26))
    p.add("box", "wood_dark", (x, y + d / 2 + 0.005, z + 0.13), (w + 0.02, 0.02, 0.08), bevel=-1)
    rnd = rnd or random.Random(3)
    for i in range(3):
        for j in range(2):
            p.add("sphere", "apple", (x - w / 3 + i * w / 3 + rnd.uniform(-0.03, 0.03), y - d / 4 + j * d / 2, z + 0.28),
                  (0.15, 0.15, 0.14), sub=1)


def _coil(p, x, y, z, r=0.2, plane="xz"):
    """Coiled rope: two rings of short segments."""
    for rr, dz in ((r, 0.0), (r * 0.85, 0.03)):
        for k in range(10):
            a = k * math.tau / 10
            if plane == "xz":  # hung on a wall facing +Y
                p.add("box", "hay", (x + rr * math.cos(a), y, z + dz + rr * math.sin(a)), (0.05, 0.05, rr * 0.66), rot=(0, -a, 0), bevel=-1)


def _wheel(p, x, y, z, r=0.52):
    """Wagon wheel standing in the y-z plane (axle along x)."""
    n = 12
    for k in range(n):
        a = k * math.tau / n
        p.add("box", "wood_dark", (x, y + r * math.cos(a), z + r * math.sin(a)), (0.08, 0.07, 2 * r * math.sin(math.pi / n) + 0.03),
              rot=(a, 0, 0), bevel=-1)
        p.add("box", "wood", (x, y + r * 0.5 * math.cos(a), z + r * 0.5 * math.sin(a)), (0.04, 0.04, r), rot=(a - math.pi / 2, 0, 0), bevel=-1)
    p.add("cyl", "wood_dark", (x, y, z), (0.2, 0.2, 0.16), seg=8, rot=(0, math.pi / 2, 0))
    p.add("cyl", "iron", (x, y, z), (0.1, 0.1, 0.22), seg=6, rot=(0, math.pi / 2, 0))


def _arch_half(z):
    hw, z0, rise = ARCH
    return hw * math.sqrt(max(0.0, 1 - (z - z0) / rise))


@asset(family="town", budget=10000)
def town_general_store():
    rnd = random.Random(1879)
    p = Part("town_general_store")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    p.add("box", "gs_stone", (0, (YF + YB) / 2, 0.12), (W + 0.3, YF - YB + 0.3, 0.24))     # footing
    # false front, clipped row by row: shoulders, centre and the arched crown
    def front_span(z):
        if z < FRONT_STEPS[0][1]:
            return -HW, HW
        if z < FRONT_STEPS[1][1]:
            return -FRONT_STEPS[1][0], FRONT_STEPS[1][0]
        h = _arch_half(z)
        return -h, h
    hw_a, z_a, rise = ARCH
    _planks(p, rnd, True, YF, -HW, HW, FL - 0.3, z_a + rise, _holes("front"), 1, span=front_span)
    for half, top in FRONT_STEPS:  # cap boards along each shoulder and the false front edges
        for sgn in (-1, 1):
            inner = ARCH[0] if top == FRONT_STEPS[1][1] else FRONT_STEPS[1][0]
            p.add("box", "gs_trim", (sgn * (inner + half) / 2, YF, top + 0.06), (half - inner + 0.24, 0.3, 0.12), bevel=-1)
            p.add("box", "gs_trim", (sgn * (half + 0.04), YF - 0.02, top - 0.5), (0.14, 0.2, 1.0), bevel=-1)
    n = 10
    for i in range(n):  # crown trim following the arch
        x0 = -hw_a + 2 * hw_a * i / n
        x1 = -hw_a + 2 * hw_a * (i + 1) / n
        zz = lambda x: z_a + rise * (1 - (x / hw_a) ** 2)
        ang = math.atan2(zz(x1) - zz(x0), x1 - x0)
        p.add("box", "gs_trim", ((x0 + x1) / 2, YF, (zz(x0) + zz(x1)) / 2 + 0.06),
              (math.hypot(x1 - x0, zz(x1) - zz(x0)) + 0.04, 0.3, 0.12), rot=(0, -ang, 0), bevel=-1)
    p.add("box", "gs_trim", (0, YF + 0.04, EAVE + 0.1), (W + 0.3, 0.12, 0.14), bevel=-1)  # belt course
    # flour sack on the crown
    top = z_a + rise + 0.12
    p.add("sphere", "sand", (0, YF - 0.05, top + 0.3), (0.62, 0.44, 0.66), sub=1)
    p.add("cyl", "sand", (0, YF - 0.05, top + 0.67), (0.24, 0.2, 0.16), seg=6, taper=0.6)
    p.add("cyl", "wood_dark", (0, YF - 0.05, top + 0.62), (0.26, 0.22, 0.05), seg=6)
    p.add("box", "gs_trim_d", (0, YF + 0.18, top + 0.3), (0.16, 0.02, 0.2), bevel=-1)  # wheat stamp
    # back wall up to the eave, gable side walls
    _planks(p, rnd, True, YB, -HW, HW, FL - 0.3, EAVE, _holes("back"), -1)
    for sgn, side in ((1, "left"), (-1, "right")):
        _planks(p, rnd, False, sgn * HW, YB, YF, FL - 0.3, RIDGE, _holes(side), sgn, top=roof_z)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            p.add("box", "gs_trim", (x, y, (FL - 0.3 + EAVE) / 2), (0.18, 0.18, EAVE - FL + 0.3))
    # gable roof: boards running down each slope, barge boards, ridge cap, back fascia
    ang = math.atan(PITCH)
    for y0, y1, sgn in ((YM, YF + 0.05, -1), (YB - 0.45, YM, 1)):
        ym = (y0 + y1) / 2
        length = math.hypot(y1 - y0, (y1 - y0) * PITCH)
        x = -HW - 0.3
        while x < HW + 0.3 - 0.05:
            bw = min(rnd.uniform(0.36, 0.46), HW + 0.3 - x)
            p.add("box", rnd.choice(["gs_roof", "gs_roof", "gs_roof_l"]), (x + bw / 2, ym, roof_z(ym) + 0.1 + rnd.uniform(-0.01, 0.01)),
                  (bw - 0.02, length, 0.08), rot=(sgn * ang, 0, 0), bevel=-1)
            x += bw
        for sx in (-1, 1):
            p.add("box", "gs_trim_d", (sx * (HW + 0.3), ym, roof_z(ym) + 0.03), (0.07, length, 0.2), rot=(sgn * ang, 0, 0), bevel=-1)
            p.add("box", "gs_trim", (sx * (HW + 0.06), ym, roof_z(ym) - 0.1), (0.08, length, 0.32), rot=(sgn * ang, 0, 0), bevel=-1)  # gable trim
    p.add("box", "gs_trim_d", (0, YM, RIDGE + 0.16), (W + 0.66, 0.24, 0.1), bevel=-1)
    p.add("box", "gs_trim_d", (0, YB - 0.46, roof_z(YB - 0.46) - 0.02), (W + 0.66, 0.07, 0.2), bevel=-1)
    # stone chimney over the stove
    cx, cy = CHIMNEY
    zr = roof_z(cy)
    p.add("box", "gs_stone", (cx, cy, (zr + 5.7) / 2), (0.62, 0.62, 5.7 - zr + 0.2))
    for k, z in enumerate((zr + 0.5, zr + 1.1)):
        p.add("box", "rock", (cx + (0.05 if k else -0.06), cy, z), (0.66, 0.66, 0.16), bevel=-1)
    p.add("box", "gs_stone", (cx, cy, 5.78), (0.76, 0.76, 0.16), bevel=-1)
    p.add("box", "charcoal", (cx, cy, 5.83), (0.42, 0.42, 0.1), bevel=-1)
    # sign board with an arched top and scroll ends
    sx, sz, sw, sh = SIGN
    prof = [(-sw / 2, -sh / 2), (sw / 2, -sh / 2), (sw / 2, sh / 2 - 0.15)]
    for i in range(1, 8):
        t = i / 8
        xx = sw / 2 - sw * t
        prof.append((xx, sh / 2 - 0.15 + 0.3 * (1 - (2 * xx / sw) ** 2)))
    prof.append((-sw / 2, sh / 2 - 0.15))
    p.add("prism", "wood_dark", (sx, YF + 0.1, sz), (1.1, 0.07, 1.12), profile=prof)
    p.add("prism", "gs_sign", (sx, YF + 0.15, sz), (1.0, 0.06, 1.0), profile=prof)
    for sgn in (-1, 1):
        p.add("cyl", "gs_sign", (sx + sgn * (sw / 2 + 0.2), YF + 0.13, sz - 0.1), (0.36, 0.36, 0.08), seg=8, rot=(math.pi / 2, 0, 0))
        p.add("cyl", "wood_dark", (sx + sgn * (sw / 2 + 0.2), YF + 0.16, sz - 0.1), (0.16, 0.16, 0.06), seg=6, rot=(math.pi / 2, 0, 0))
    # door trims and window frames (the SwingDoor itself is added by Godot)
    x0, x1, dtop = DOOR
    p.add("box", "gs_trim", (0, YF + 0.03, dtop + 0.09), (x1 - x0 + 0.36, 0.09, 0.18), bevel=-1)
    for xx in (x0 - 0.09, x1 + 0.09):
        p.add("box", "gs_trim", (xx, YF + 0.03, (FL + dtop) / 2), (0.16, 0.09, dtop - FL), bevel=-1)
    for w in WINDOWS:
        _frame(p, *w)
    # raised porch: deck, skirting, steps, side railings
    pw = W + 0.4
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.16, 0.22), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "wood", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "gs_trim_d", (0, YP - 0.02, FL / 2 - 0.02), (pw, 0.06, FL - 0.04), bevel=-1)
    sw2 = 2.5
    for k in range(STEPS):
        h = FL * (k + 1) / (STEPS + 1)
        d = STEP_D * (STEPS - k)
        p.add("box", "wood_dark", (0, YP + d / 2, h / 2), (sw2, d, h), bevel=-1)
        p.add("box", "wood_light", (0, YP + d - 0.17, h - 0.025), (sw2 + 0.04, 0.34, 0.05), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "gs_trim_d", (sgn * (sw2 / 2 + 0.05), YP + STEP_D * STEPS / 2, FL / 2), (0.1, STEP_D * STEPS, FL), bevel=-1)
    for sgn in (-1, 1):  # railings at both porch ends
        rx = sgn * (pw / 2 - 0.06)
        for y in (YF + 0.6, (YF + YP) / 2 + 0.3):
            p.add("box", "gs_trim", (rx, y, FL + 0.48), (0.1, 0.1, 0.96), bevel=-1)
        for z in (FL + 0.45, FL + 0.9):
            p.add("box", "gs_trim", (rx, (YF + YP) / 2 + 0.1, z), (0.08, YP - YF - 0.2, 0.08), bevel=-1)
        for i in range(5):
            p.add("box", "gs_trim_d", (rx, YF + 0.35 + i * 0.32, FL + 0.45), (0.05, 0.05, 0.86), bevel=-1)
    # posts with knee braces, beam, striped awning with a scalloped valance
    py, ptop = YP - 0.15, 3.0
    posts = (-pw / 2 + 0.12, -sw2 / 2 - 0.1, sw2 / 2 + 0.1, pw / 2 - 0.12)
    for px in posts:
        p.add("box", "gs_trim", (px, py, (FL + ptop) / 2), (0.2, 0.2, ptop - FL))
        p.add("box", "gs_trim_d", (px, py, FL + 0.05), (0.26, 0.26, 0.1), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.3) < pw / 2:
                p.add("box", "gs_trim_d", (px + d * 0.24, py, ptop - 0.24), (0.08, 0.09, 0.6), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "gs_trim_d", (px, py - 0.22, ptop - 0.22), (0.08, 0.08, 0.62), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "gs_trim", (0, py, ptop + 0.1), (pw + 0.1, 0.22, 0.2), bevel=-1)
    az0, az1 = ptop + 0.24, 3.66            # awning height at its front edge and at the facade
    ay1 = YP + 0.3
    aang = math.atan2(az1 - az0, ay1 - YF)
    alen = math.hypot(ay1 - YF, az1 - az0)
    stripes = 17
    sw3 = (pw + 0.3) / stripes
    for i in range(stripes):
        xc = -(pw + 0.3) / 2 + sw3 * (i + 0.5)
        m = "gs_awn_r" if i % 2 == 0 else "gs_awn_c"
        p.add("box", m, (xc, (YF + ay1) / 2, (az0 + az1) / 2 + 0.06), (sw3 + 0.005, alen, 0.05), rot=(-aang, 0, 0), bevel=-1)
        p.add("box", m, (xc, ay1 + 0.02, az0 - 0.06), (sw3 + 0.005, 0.04, 0.26), bevel=-1)
        r = sw3 / 2
        scallop = [(r * math.cos(math.pi + math.pi * k / 4), r * 0.7 * math.sin(math.pi + math.pi * k / 4)) for k in range(5)]
        p.add("prism", m, (xc, ay1 + 0.02, az0 - 0.19), (1, 0.04, 1), profile=scallop)
    # OUVERT board hung on a nail (the text is TownSim's OPEN/CLOSED Label3D, just in front of it)
    ox, oy, oz = OPEN_SIGN
    p.add("box", "iron", (ox, YF + 0.05, oz + 0.42), (0.04, 0.06, 0.04), bevel=-1)
    for dx in (-0.3, 0.3):
        p.add("box", "iron", (ox + dx * 0.67, oy - 0.01, oz + 0.27), (0.015, 0.015, 0.5), rot=(0, -dx * 3.0, 0), bevel=-1)
    p.add("box", "wood_dark", (ox, oy - 0.005, oz), (0.88, 0.03, 0.3), bevel=-1)
    p.add("box", "gs_sign", (ox, oy + 0.01, oz), (0.8, 0.02, 0.22), bevel=-1)
    # dressing: lanterns, barrels, sacks, apples, crates, rope, wagon wheel
    for px in posts[1:3]:
        _lantern(p, px, py + 0.24, 2.25)
    _barrel(p, 3.0, 2.25, FL)
    _sack(p, 2.35, 2.55, FL, 1.0, 0.3)
    _sack(p, 2.1, 2.2, FL, 0.85, 1.2)
    _apples(p, 1.75, 2.6, FL, rnd=rnd)
    _crate(p, -2.4, 2.35, FL, 0.62, 0.08)
    _crate(p, -3.15, 2.3, FL, 0.6, -0.1)
    _crate(p, -2.75, 2.3, FL + 0.6, 0.5, 0.2)
    _coil(p, posts[1], py + 0.13, 1.55)
    _wheel(p, pw / 2 + 0.16, 2.1, 0.55)
    _barrel(p, -pw / 2 - 0.5, 2.5, 0.0)
    _crate(p, pw / 2 + 0.5, 0.7, 0.0, 0.6, 0.25)
    # open woodshed on the +x side: lean-to roof on two posts, firewood
    wy0, wy1, wx = -3.8, -1.2, HW + 1.3
    for y in (wy0 + 0.1, wy1 - 0.1):
        p.add("box", "gs_trim", (wx - 0.1, y, 1.25), (0.16, 0.16, 2.5))
    p.add("box", "gs_trim_d", (wx - 0.1, (wy0 + wy1) / 2, 2.45), (0.14, wy1 - wy0, 0.16), bevel=-1)
    sang = math.atan2(0.6, wx + 0.2 - HW)
    p.add("box", "gs_roof", ((HW + wx + 0.2) / 2, (wy0 + wy1) / 2, 2.85), (math.hypot(wx + 0.2 - HW, 0.6), wy1 - wy0 + 0.3, 0.08),
          rot=(0, sang, 0), bevel=-1)
    for row in range(4):
        for k in range(6):
            y = wy0 + 0.35 + k * 0.38 + (0.19 if row % 2 else 0)
            if y > wy1 - 0.3:
                continue
            p.add("cyl", rnd.choice(["wood_light", "wood_pale", "wood"]), (HW + 0.55, y, 0.12 + row * 0.2), (0.21, 0.21, 0.95), seg=6,
                  rot=(0, math.pi / 2, 0))
    # back: crates and a barrel
    _barrel(p, -1.8, YB - 0.55)
    _crate(p, 2.4, YB - 0.45, 0.0, 0.6)
    _crate(p, 2.4, YB - 0.45, 0.6, 0.45, 0.3)
    ob = p.build()
    convert_refs.STYLE["town_general_store"] = {}
    convert_refs.stylize(ob, "town_general_store")
    _layout()


def _layout():
    wall = 0.15
    lo = (-HW + wall, YB + wall, FL + 0.01)
    hi = (HW - wall, YF - wall, 3.15)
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
        "sign": {"text": "SIGN_GENERAL_STORE", "center": g((SIGN[0], YF + 0.19, SIGN[1] + 0.02)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_general_store.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ store props
_kit = lambda f: asset(f, family="building_kit")


@_kit
def gstore_jar_shelf():
    """Tall open shelving (1.6 m wide, 0.42 deep, 2.4 tall) stocked with jars, tins, folded cloth and
    boxes, as on the concept's shelf detail. Origin: floor, footprint centre; back at y = -0.21."""
    p = Part("gstore_jar_shelf")
    rnd = random.Random(23)
    Wd, D, H = 1.6, 0.42, 2.4
    p.add("box", "wood_dark", (0, -D / 2 + 0.02, H / 2), (Wd, 0.04, H))
    for x in (-Wd / 2, Wd / 2):
        p.add("box", "wood", (x, 0, H / 2), (0.07, D, H))
    p.add("box", "wood", (0, 0.0, H - 0.04), (Wd + 0.12, D + 0.06, 0.08))
    levels = (0.12, 0.6, 1.05, 1.5, 1.95)
    for i, z in enumerate(levels):
        p.add("box", "wood_light", (0, 0, z), (Wd, D, 0.04))
        x = -Wd / 2 + 0.12
        if i == 0:  # folded cloth and blankets on the bottom shelf
            while x < Wd / 2 - 0.2:
                c = rnd.choice(["cloth_red", "cream", "cloth_green", "brick"])
                for k in range(3):
                    p.add("box", c if k != 1 else rnd.choice(["cream", "cloth_red", "sand"]), (x + 0.16, 0.0, z + 0.06 + k * 0.08), (0.32, 0.3, 0.08), bevel=-1)
                x += 0.38
            continue
        while x < Wd / 2 - 0.1:
            kind = rnd.random()
            if kind < 0.65:  # jar: contents colour, glass rim, lid
                h = rnd.uniform(0.2, 0.3)
                c = rnd.choice(["ochre", "brick", "sage", "glass_amber", "cream", "hay"])
                p.add("cyl", c, (x, 0.02, z + 0.02 + h / 2), (0.15, 0.15, h), seg=6)
                p.add("cyl", rnd.choice(["wood_dark", "brass", "cloth_red"]), (x, 0.02, z + 0.035 + h), (0.16, 0.16, 0.04), seg=6)
                x += 0.19
            elif kind < 0.85:  # three tins
                c = rnd.choice(["brick", "sage", "metal", "ochre"])
                for k in range(2):
                    p.add("cyl", c, (x + k * 0.11, 0.04, z + 0.09), (0.1, 0.1, 0.14), seg=6)
                x += 0.25
            else:
                p.add("box", rnd.choice(["wood_pale", "paper", "wood_light"]), (x + 0.1, 0.0, z + 0.12), (0.22, 0.3, 0.2), bevel=-1)
                x += 0.27
    p.build()


@_kit
def gstore_counter():
    """Shop counter 3.0 m wide, 1.0 tall, 0.7 deep: plank front panels (+Y, the customers' side),
    a cream runner with red bands draped over the front. Origin: floor, footprint centre."""
    p = Part("gstore_counter")
    Wd, D, H = 3.0, 0.7, 1.0
    p.add("box", "wood_dark", (0, -0.02, H / 2 - 0.02), (Wd - 0.1, D - 0.1, H - 0.04))
    p.add("box", "wood_light", (0, 0.02, H - 0.03), (Wd + 0.08, D + 0.06, 0.06))
    for i in range(4):
        x = -Wd / 2 + 0.05 + (Wd - 0.1) * (i + 0.5) / 4
        p.add("box", "wood", (x, D / 2 - 0.03, 0.5), ((Wd - 0.1) / 4 - 0.12, 0.03, 0.68))
        for dx in (-0.12, 0.0, 0.12):
            p.add("box", "wood_light", (x + dx, D / 2 - 0.01, 0.5), (0.1, 0.02, 0.6), bevel=-1)
    for x in (-Wd / 2 + 0.05, Wd / 2 - 0.05):
        p.add("box", "wood_dark", (x, 0.0, H / 2), (0.1, D, H), bevel=-1)
    p.add("box", "wood_dark", (0, D / 2 - 0.02, 0.06), (Wd, 0.08, 0.12), bevel=-1)
    # runner: on the top, over the front edge
    rx = 0.55
    p.add("box", "cream", (rx, 0.05, H + 0.005), (0.7, D - 0.05, 0.012), bevel=-1)
    p.add("box", "cream", (rx, D / 2 + 0.04, H - 0.25), (0.7, 0.012, 0.5), bevel=-1)
    for dx in (-0.25, 0.25):
        p.add("box", "cloth_red", (rx + dx, D / 2 + 0.047, H - 0.25), (0.06, 0.006, 0.5), bevel=-1)
        p.add("box", "cloth_red", (rx + dx, 0.05, H + 0.012), (0.06, D - 0.05, 0.004), bevel=-1)
    p.add("box", "cloth_red", (rx, D / 2 + 0.047, H - 0.47), (0.7, 0.006, 0.05), bevel=-1)
    p.build()


@_kit
def gstore_scale():
    """Brass counter scale with a pan (0.4 m tall). Origin: base."""
    p = Part("gstore_scale")
    p.add("box", "wood_dark", (0, 0, 0.03), (0.3, 0.22, 0.06))
    p.add("cyl", "iron", (0, 0, 0.16), (0.12, 0.12, 0.2), seg=8, taper=0.6)
    p.add("cyl", "brass", (0, 0, 0.27), (0.05, 0.05, 0.06), seg=6)
    p.add("lathe", "brass", (0, 0, 0.3), (1, 1, 1), seg=10, profile=[(0.0, 0.0), (0.08, 0.0), (0.17, 0.07), (0.18, 0.09), (0.0, 0.09)])
    p.add("box", "cream", (0, -0.11, 0.17), (0.12, 0.012, 0.1), bevel=-1)  # dial
    p.build()


@_kit
def gstore_banner():
    """Cream cloth banner with crossed pickaxes on a rod, 1.3 m wide; back at y = 0, origin at the rod."""
    p = Part("gstore_banner")
    p.add("cyl", "wood_dark", (0, 0.04, 0), (0.04, 0.04, 1.45), seg=6, rot=(0, math.pi / 2, 0))
    prof = [(-0.62, 0), (-0.62, -0.62), (-0.2, -0.56), (0, -0.66), (0.2, -0.56), (0.62, -0.62), (0.62, 0)]
    p.add("prism", "cream", (0, 0.05, -0.02), (1, 0.02, 1), profile=prof)
    for sgn in (-1, 1):
        a = sgn * 0.75
        p.add("box", "wood", (0, 0.07, -0.33), (0.04, 0.012, 0.56), rot=(0, a, 0), bevel=-1)  # handle
        hx, hz = 0.28 * math.sin(a), -0.33 + 0.28 * math.cos(a)  # head at the upper end of the handle
        p.add("box", "charcoal", (hx, 0.075, hz), (0.3, 0.012, 0.05), rot=(0, a - sgn * math.pi / 2, 0), bevel=-1)
    p.add("box", "cloth_red", (0, 0.065, -0.06), (1.24, 0.006, 0.04), bevel=-1)
    p.build()


@_kit
def gstore_rug():
    """Red rug 2.6 x 1.7 with a cream border, ochre diamonds and a centre medallion. Origin: floor."""
    p = Part("gstore_rug")
    p.add("box", "cloth_red", (0, 0, 0.005), (2.6, 1.7, 0.01), bevel=-1)
    p.add("box", "cream", (0, 0, 0.007), (2.35, 1.45, 0.01), bevel=-1)
    p.add("box", "brick", (0, 0, 0.009), (2.2, 1.3, 0.01), bevel=-1)
    p.add("box", "ochre", (0, 0, 0.012), (0.6, 0.6, 0.01), rot=(0, 0, math.pi / 4), bevel=-1)
    p.add("box", "cloth_red", (0, 0, 0.014), (0.36, 0.36, 0.01), rot=(0, 0, math.pi / 4), bevel=-1)
    for k in range(9):
        x = -1.1 + 0.275 * k
        for y in (-0.74, 0.74):
            p.add("box", "ochre", (x, y, 0.011), (0.09, 0.09, 0.01), rot=(0, 0, math.pi / 4), bevel=-1)
    for x in (-1.3, 1.3):  # fringes
        p.add("box", "cream", (x + (0.04 if x > 0 else -0.04), 0, 0.004), (0.08, 1.6, 0.008), bevel=-1)
    p.build()


@_kit
def gstore_back_doors():
    """Back-room doorway for a wall: trimmed frame, dark room behind, two swinging half doors.
    1.5 m wide, 2.4 tall; back at y = 0 (against the wall), front +Y. Origin: floor, centre."""
    p = Part("gstore_back_doors")
    Wd, H = 1.5, 2.3
    p.add("box", "charcoal", (0, 0.02, H / 2), (Wd, 0.03, H), bevel=-1)
    p.add("box", "wood", (0, 0.06, H + 0.08), (Wd + 0.3, 0.09, 0.16), bevel=-1)
    for x in (-Wd / 2 - 0.07, Wd / 2 + 0.07):
        p.add("box", "wood", (x, 0.06, H / 2), (0.14, 0.09, H), bevel=-1)
    for sgn in (-1, 1):
        cx = sgn * Wd / 4
        p.add("box", "wood_light", (cx, 0.1, 1.05), (Wd / 2 - 0.04, 0.05, 1.1))
        p.add("box", "wood_dark", (cx, 0.13, 1.55), (Wd / 2 - 0.04, 0.03, 0.08), bevel=-1)
        p.add("box", "wood_dark", (cx, 0.13, 0.55), (Wd / 2 - 0.04, 0.03, 0.08), bevel=-1)
        for i in range(4):
            p.add("box", "wood", (cx - Wd / 4 + 0.12 + i * 0.16, 0.13, 1.05), (0.1, 0.02, 0.9), bevel=-1)
    p.build()


@_kit
def gstore_apple_crate():
    """Slatted crate of red apples (0.6 x 0.42). Origin: floor, centre."""
    p = Part("gstore_apple_crate")
    _apples(p, 0, 0, 0)
    p.build()
