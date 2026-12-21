"""Chapel (owner's concept sheet "Eglise", 2026-12-12), on the church lot at the east end of town.

Whitewashed stone nave on a grey rubble plinth, brown timber posts between four pointed stained-glass
windows a side, slate shingle roof. A taller frontispiece carries the pointed double door in a stone
arch, a rose window, two lanterns and the bell tower (open belfry, bell, pyramid roof, cross); small
lancets light the lower front wings. At the back a shallow chancel gable with a tall stained window
and a cross. Stone steps, corner buttresses. Inside the model: an open timber roof (arched trusses,
plank ceiling, plank-clad gables) - the generic flat ceiling is skipped ("vault" in the JSON).
Writes assets/models/town_church2.json. Also builds the chapel furnishings (church_* props).
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, nave centre.
"""
import json, math, os, random, sys
from core import PALETTE, EMISSIVE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

GLASS = {"sg_yellow": "F5B731", "sg_amber": "E8913A", "sg_purple": "9B72C8", "sg_red": "C8483A", "sg_lilac": "C9A0E0"}
PALETTE.update({
    "ch_wall": "F4E5C6", "ch_wall_d": "ECDAB6", "ch_wall_l": "F7EBD2",
    "ch_stone": "8C857B", "ch_stone_d": "766F66", "ch_stone_l": "A39A8E",
    "ch_timber": "8A5530", "ch_timber_d": "6A3F22", "ch_door": "5C3A21",
    "ch_slate": "5E6170", "ch_slate_d": "4F5260", "ch_slate_l": "6D707E", "ch_lead": "3A2E28",
    "ch_bronze": "B8862E", "ch_carpet": "A8322C", "ch_carpet_d": "7E2420", "ch_linen": "F2EAD8",
    "ch_candle": "F3E7C8", "ch_marble": "B9B1A2", **GLASS,
})
EMISSIVE.update({k: 0.9 for k in GLASS})
convert_refs.KEEP_LIT = tuple(convert_refs.KEEP_LIT) + tuple(GLASS)  # stained glass keeps its own glowing colour

CREAM = ["ch_wall", "ch_wall", "ch_wall_d", "ch_wall_l"]
STONE = ["ch_stone", "ch_stone_d", "ch_stone_l"]
SLATE = ["ch_slate", "ch_slate", "ch_slate_d", "ch_slate_l"]
ROW = 0.35          # masonry course height; every hole edge sits on this grid
FL = 0.7            # nave floor
PLINTH = 1.05       # grey rubble plinth top
HW, T = 4.3, 0.25   # nave half width (outer face), wall thickness
YF, YB = 2.6, -6.0  # nave front / back outer faces
EAVE, RIDGE = 5.25, 8.6
FX, YF2, FEAVE, FRIDGE = 2.5, 3.1, 5.95, 8.95     # frontispiece: half width, front face, eave, ridge
BX, YB2, BEAVE, BRIDGE = 2.3, -6.6, 5.6, 8.2      # chancel gable at the back
IN_TOP = 4.9        # interior lining height (the open roof is above it)
DOOR = (-0.8, 0.8, FL + 2.4)                       # x0, x1, top of the leaves (door_leaf is 2.4 m)
# windows: (side, along, width, sill, spring); pointed (equilateral) arch above the spring
SIDE_Y = (-4.9, -2.95, -1.0, 0.95)
WINDOWS = [(s, y, 0.9, 1.75, 3.5) for s in ("left", "right") for y in SIDE_Y] + \
          [("front", 3.4, 0.55, 2.1, 3.15), ("front", -3.4, 0.55, 2.1, 3.15), ("back", 0.0, 1.4, 2.1, 3.5)]
POSTS_Y = (YB + 0.12, -3.925, -1.975, -0.025, YF - 0.12)
ROSE = (6.65, 0.8)  # centre z, radius
TOWER = (0.0, YF - 0.5, 1.1)  # x, y centre, half side
STEPS = 3


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def snap_up(z):
    return math.ceil(z / ROW - 1e-6) * ROW


def arch_pts(cx, w, spring, n=6):
    """Equilateral pointed arch from the right springing over the apex to the left springing."""
    r = w / 2
    R = w
    ta = math.acos((R - r) / R)
    right = [(cx + r - R + R * math.cos(ta * i / n), spring + R * math.sin(ta * i / n)) for i in range(n + 1)]
    left = [(2 * cx - x, z) for x, z in reversed(right[:-1])]
    return right + left


def apex(w, spring):
    return spring + w * math.sin(math.acos(0.5))


# ------------------------------------------------------------------ wall pieces
class Wall:
    """One straight wall: `along_x` (front/back) or along y (sides), outer face at `plane`, `out` = +1/-1
    the outward direction, `depth` its thickness. Places boxes and prisms in wall coordinates (a, z)."""

    def __init__(self, p, rnd, along_x, plane, out, depth):
        self.p, self.rnd, self.along_x, self.plane, self.out, self.depth = p, rnd, along_x, plane, out, depth

    def box(self, mat, a, z, sa, sz, d, off=0.0, rot=0.0, bevel=-1):
        """Box centred at (a, z); its outer face `off` metres proud of the wall's outer face."""
        c = self.plane + self.out * (off - d / 2)
        if self.along_x:
            self.p.add("box", mat, (a, c, z), (sa, d, sz), rot=(0, rot, 0), bevel=bevel)
        else:
            self.p.add("box", mat, (c, a, z), (d, sa, sz), rot=(-rot, 0, 0), bevel=bevel)

    def prism(self, mat, pts, d, off=0.0):
        c = self.plane + self.out * (off - d / 2)
        if self.along_x:
            self.p.add("prism", mat, (0, c, 0), (1, d, 1), profile=pts)
        else:  # profile x runs along +y: rotate the prism a quarter turn about z
            self.p.add("prism", mat, (c, 0, 0), (1, d, 1), rot=(0, 0, math.pi / 2), profile=[(x, z) for x, z in pts])

    def courses(self, s0, s1, z0, z1, holes, span=None):
        """Masonry courses: cream blocks, grey rubble below PLINTH; holes are (a0, a1, z0, z1) on the grid."""
        rnd = self.rnd
        z = z0
        while z < z1 - 0.02:
            h = min(ROW, z1 - z)
            a0, a1 = span(z + h) if span else (s0, s1)
            a0, a1 = max(a0, s0), min(a1, s1)
            if span:  # sloped gable edge: triangles between the row's bottom and top width
                b0, b1 = span(z)
                b0, b1 = max(b0, s0), min(b1, s1)
                if a1 - a0 < 0.06:
                    a0 = a1 = (b0 + b1) / 2
                for lo, hi, top in ((b0, a0, a0), (a1, b1, a1)):
                    if hi - lo > 0.01:
                        tri = [(lo, z), (hi, z), (top, z + h)] if top == hi else [(lo, z), (hi, z), (lo, z + h)]
                        self.prism(rnd.choice(CREAM), tri, self.depth, 0.0)
            if a1 - a0 < 0.06:
                z += h
                continue
            segs, s = [], a0
            for h0, h1, hz0, hz1 in sorted(holes):
                if hz0 < z + h - 1e-6 and z + 1e-6 < hz1 and h1 > s and h0 < a1:
                    if h0 > s:
                        segs.append((s, h0))
                    s = max(s, h1)
            segs.append((s, a1))
            stone = z < PLINTH - 0.01
            for a, b in segs:
                x = a
                first = rnd.uniform(0.2, 0.8)
                while x < b - 0.04:
                    ln = first if x == a else rnd.uniform(0.55, 1.05) if not stone else rnd.uniform(0.5, 0.95)
                    e = min(b, x + ln)
                    if b - e < 0.2:
                        e = b
                    off = rnd.uniform(0.04, 0.08) if stone else rnd.uniform(0.0, 0.015)
                    gap = 0.03 if stone else 0.02
                    self.box(rnd.choice(STONE if stone else CREAM), (x + e) / 2, z + h / 2, e - x - gap, h - gap,
                             self.depth + off, off)
                    x = e
            z += h

    def backing(self, pts, mat="ch_wall_d"):
        """Recessed solid fill behind the courses (hides the stepped edge of gable courses)."""
        self.prism(mat, pts, self.depth - 0.04, -0.03)

    def spandrel(self, cx, w, spring, top, mat="ch_wall"):
        """Fills the rectangle above the springing round a pointed opening."""
        r = w / 2
        pts = [(cx - r, top), (cx + r, top)] + arch_pts(cx, w, spring)
        self.prism(mat, pts, self.depth, 0.005)

    def glass(self, cx, w, sill, spring, seed):
        """Stained glass: dark leading pane, coloured panels, a centre mullion and transoms."""
        rnd = random.Random(seed)
        mid = -self.depth / 2  # pane in the middle of the wall (seen from both sides)
        prof = [(cx - w / 2, sill), (cx + w / 2, sill)] + arch_pts(cx, w, spring)
        self.prism("ch_lead", prof, 0.04, mid + 0.02)
        cols = ["sg_yellow", "sg_purple", "sg_amber", "sg_red", "sg_lilac"]
        nr = max(2, round((spring - sill) / 0.45))
        nc = 2 if w > 0.6 else 1
        cw, rh = (w - 0.06) / nc, (spring - sill - 0.04) / nr
        for i in range(nr):
            for j in range(nc):
                c = cols[(i * 2 + j + seed) % len(cols)] if rnd.random() > 0.2 else rnd.choice(cols)
                self.box(c, cx - w / 2 + 0.03 + cw * (j + 0.5), sill + 0.02 + rh * (i + 0.5), cw - 0.05, rh - 0.05, 0.06, mid + 0.03)
        inner = [(x, z) for x, z in arch_pts(cx, w - 0.1, spring + 0.02)]
        self.prism("sg_purple" if seed % 2 else "sg_amber", inner, 0.06, mid + 0.03)
        top = apex(w, spring)
        self.box("sg_yellow", cx, spring + (top - spring) * 0.42, w * 0.32, w * 0.32, 0.07, mid + 0.035)
        self.box("ch_lead", cx, (sill + top) / 2, 0.035, top - sill - 0.05, 0.08, mid + 0.04)
        for k in range(1, nr):
            self.box("ch_lead", cx, sill + 0.02 + rh * k, w, 0.03, 0.08, mid + 0.04)

    def frame(self, cx, w, sill, spring, mat="ch_timber"):
        """Wooden window surround: jambs, sill board, pointed hood in short segments, keystone."""
        r = w / 2
        self.box("ch_timber_d", cx, sill - 0.06, w + 0.34, 0.12, 0.22, 0.12)
        for u in (cx - r - 0.06, cx + r + 0.06):
            self.box(mat, u, (sill + spring) / 2, 0.12, spring - sill, 0.12, 0.06)
        pts = arch_pts(cx, w + 0.12, spring, 5)
        for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
            ln = math.hypot(x1 - x0, z1 - z0)
            ang = math.atan2(z1 - z0, x1 - x0)
            self.box(mat, (x0 + x1) / 2, (z0 + z1) / 2, ln + 0.06, 0.12, 0.12, 0.06, rot=-ang)


def _side_frame(p, sgn, y, w, sill, spring):
    """Window surround on a side wall (the Wall.box rotation only works along x)."""
    x = sgn * (HW + 0.06)
    r = w / 2
    p.add("box", "ch_timber_d", (sgn * (HW + 0.1), y, sill - 0.06), (0.22, w + 0.34, 0.12), bevel=-1)
    for v in (y - r - 0.06, y + r + 0.06):
        p.add("box", "ch_timber", (x, v, (sill + spring) / 2), (0.12, 0.12, spring - sill), bevel=-1)
    pts = arch_pts(y, w + 0.12, spring, 5)
    for (a0, z0), (a1, z1) in zip(pts, pts[1:]):
        ln = math.hypot(a1 - a0, z1 - z0)
        ang = math.atan2(z1 - z0, a1 - a0)
        p.add("box", "ch_timber", (x, (a0 + a1) / 2, (z0 + z1) / 2), (0.12, ln + 0.06, 0.12), rot=(ang, 0, 0), bevel=-1)


def _holes(side):
    out = []
    for s, a, w, sill, spring in WINDOWS:
        if s == side:
            out.append((a - w / 2, a + w / 2, sill, snap_up(apex(w, spring))))
    return out


# ------------------------------------------------------------------ roofs
def _roof(p, rnd, cx, half, z_eave, z_ridge, y0, y1, ov=0.45, deck="ch_timber", sides=(-1, 1)):
    """Gable roof, ridge along y at x = cx: plank deck (seen from inside), slate shingle rows, ridge cap.
    half/z_eave: wall top line; the roof runs `ov` further down the slope past it."""
    s = math.atan2(z_ridge - z_eave, half)
    L = math.hypot(half, z_ridge - z_eave) + ov
    for sgn in sides:
        d = (-sgn * math.cos(s), 0, math.sin(s))  # eave -> ridge
        nrm = (sgn * math.sin(s), 0, math.cos(s))
        e = (cx + sgn * (half + ov * math.cos(s)), 0, z_eave - ov * math.sin(s))
        mid = L / 2
        p.add("box", deck, (e[0] + d[0] * mid + nrm[0] * 0.04, (y0 + y1) / 2, e[2] + d[2] * mid + nrm[2] * 0.04),
              (L, y1 - y0, 0.08), rot=(0, sgn * s, 0), bevel=-1)
        k = 0
        dist = 0.16
        while dist < L - 0.05:
            px, pz = e[0] + d[0] * dist + nrm[0] * 0.11, e[2] + d[2] * dist + nrm[2] * 0.11
            y = y0 - (0.12 if k % 2 else 0.0)
            while y < y1 - 0.05:
                wdt = min(rnd.uniform(0.5, 0.75), y1 - y)
                if y + wdt > y0 + 0.05:
                    a, b = max(y, y0), y + wdt
                    p.add("box", rnd.choice(SLATE), (px, (a + b) / 2, pz), (0.36, b - a - 0.03, 0.05),
                          rot=(0, sgn * (s - 0.07), 0), bevel=-1)
                y += wdt
            dist += 0.3
            k += 1
        # bargeboards along both rakes
        for yy in (y0 - 0.02, y1 + 0.02):
            p.add("box", "ch_timber", (e[0] + d[0] * mid + nrm[0] * 0.02, yy, e[2] + d[2] * mid + nrm[2] * 0.02),
                  (L, 0.1, 0.3), rot=(0, sgn * s, 0), bevel=-1)
    p.add("box", "ch_slate_d", (cx, (y0 + y1) / 2, z_ridge + 0.16), (0.3, y1 - y0 + 0.05, 0.14), bevel=-1)


def _gable_span(half, z_eave, z_ridge, cx=0.0):
    k = half / (z_ridge - z_eave)
    return lambda z: (cx - half, cx + half) if z <= z_eave else (cx - k * (z_ridge - z), cx + k * (z_ridge - z))


def _gable_pts(half, z_eave, z_ridge, z0=0.0, cx=0.0):
    return [(cx + half, z0), (cx + half, z_eave), (cx, z_ridge), (cx - half, z_eave), (cx - half, z0)][::-1]


# ------------------------------------------------------------------ dressing
def _lantern(p, x, y, z, arm=0.3):
    """Lantern hanging from a bracket that leaves a +Y facing wall at y."""
    p.add("box", "iron", (x, y + arm / 2, z + 0.42), (0.04, arm, 0.04), bevel=-1)
    p.add("box", "iron", (x, y + arm, z + 0.36), (0.02, 0.02, 0.12), bevel=-1)
    yy = y + arm
    p.add("box", "iron", (x, yy, z + 0.2), (0.24, 0.24, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, yy, z), (0.17, 0.17, 0.3), bevel=-1)
    for dx in (-0.09, 0.09):
        for dy in (-0.09, 0.09):
            p.add("box", "iron", (x + dx, yy + dy, z), (0.025, 0.025, 0.32), bevel=-1)
    p.add("cone", "iron", (x, yy, z + 0.31), (0.3, 0.3, 0.2), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, yy, z - 0.18), (0.12, 0.12, 0.06), bevel=-1)


def _cross(p, x, y, z, h, mat="ch_timber", depth=0.14):
    """Latin cross standing on z, facing +Y."""
    w = h * 0.12
    p.add("box", mat, (x, y, z + h / 2), (w, depth, h), bevel=-1)
    p.add("box", mat, (x, y, z + h * 0.7), (h * 0.6, depth, w), bevel=-1)


def _bell(p, x, y, z, s=1.0):
    """Bell hanging from z (top), mouth down."""
    prof = [(0.0, 0.0), (0.12, -0.02), (0.2, -0.12), (0.24, -0.35), (0.34, -0.55), (0.37, -0.6), (0.0, -0.6)]
    p.add("lathe", "ch_bronze", (x, y, z), (s, s, s), seg=10, profile=[(r, zz) for r, zz in prof])
    p.add("box", "ch_timber_d", (x, y, z + 0.05), (0.18, 0.5 * s, 0.12), bevel=-1)
    p.add("sphere", "iron", (x, y, z - 0.55 * s), (0.12 * s, 0.12 * s, 0.12 * s))


# ------------------------------------------------------------------ the chapel
@asset(family="town", budget=34000)
def town_church2():
    rnd = random.Random(1882)
    p = Part("town_church2")
    # floor slab and plinth core
    p.add("box", "ch_stone_d", (0, (YF + YB) / 2, FL / 2 - 0.01), (2 * HW - 0.05, YF - YB - 0.05, FL), bevel=-1)
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL - 0.02), (2 * HW - 0.3, YF - YB - 0.3, 0.06), bevel=-1)

    # --- side walls, timber posts, top plate, sill beam
    for sgn, side in ((1, "left"), (-1, "right")):
        w = Wall(p, rnd, False, sgn * HW, sgn, T)
        w.courses(YB, YF, 0.0, EAVE, _holes(side))
        for s, a, ww, sill, spring in WINDOWS:
            if s != side:
                continue
            top = snap_up(apex(ww, spring))
            w.spandrel(a, ww, spring, top)
            w.glass(a, ww, sill, spring, int(a * 10) + (3 if sgn > 0 else 0))
            _side_frame(p, sgn, a, ww, sill, spring)
        for y in POSTS_Y:
            p.add("box", "ch_timber", (sgn * (HW + 0.05), y, (PLINTH + EAVE) / 2), (0.14, 0.26, EAVE - PLINTH), bevel=-1)
        p.add("box", "ch_timber_d", (sgn * (HW + 0.07), (YF + YB) / 2, EAVE - 0.1), (0.18, YF - YB + 0.1, 0.22), bevel=-1)
        p.add("box", "ch_timber_d", (sgn * (HW + 0.09), (YF + YB) / 2, PLINTH + 0.06), (0.16, YF - YB, 0.14), bevel=-1)
        for y in (YB + 0.25, YF - 0.25):  # corner buttresses
            p.add("box", "ch_stone", (sgn * (HW + 0.3), y, 0.9), (0.6, 0.62, 1.8))
            p.add("box", "ch_stone_l", (sgn * (HW + 0.22), y, 1.88), (0.5, 0.66, 0.3), rot=(0, sgn * 0.6, 0))

    # --- nave front gable wall (behind the frontispiece; the wings show its lancets)
    span = _gable_span(HW, EAVE, RIDGE)
    door_hole = (DOOR[0], DOOR[1], FL, snap_up(apex(1.6, DOOR[2])))
    rose_hole = (-ROSE[1] - 0.05, ROSE[1] + 0.05, snap_up(ROSE[0] - ROSE[1]) - ROW, snap_up(ROSE[0] + ROSE[1]))
    fw = Wall(p, rnd, True, YF, 1, T)
    fw.courses(-HW, HW, 0.0, RIDGE, _holes("front") + [door_hole, rose_hole], span)
    for s, a, ww, sill, spring in WINDOWS:
        if s == "front":
            fw.spandrel(a, ww, spring, snap_up(apex(ww, spring)))
            fw.glass(a, ww, sill, spring, 7 if a > 0 else 8)
            fw.frame(a, ww, sill, spring)
    # --- back gable wall and chancel
    bw = Wall(p, rnd, True, YB, -1, T)
    bh = _holes("back")
    bw.courses(-HW, HW, 0.0, RIDGE, bh, span)
    cw = Wall(p, rnd, True, YB2, -1, YB - YB2 + 0.02)
    cw.courses(-BX, BX, 0.0, BRIDGE, bh, _gable_span(BX, BEAVE, BRIDGE))
    s, a, ww, sill, spring = WINDOWS[-1]
    top = snap_up(apex(ww, spring))
    for wall in (bw, cw):
        wall.spandrel(a, ww, spring, top)
    bw.glass(a, ww, sill, spring, 5)
    cw.frame(a, ww, sill, spring)
    for sgn in (-1, 1):
        p.add("box", "ch_timber", (sgn * (BX + 0.04), YB2 - 0.04, (PLINTH + BEAVE) / 2), (0.24, 0.2, BEAVE - PLINTH), bevel=-1)
        p.add("box", "ch_timber", (sgn * (BX - 0.6), YB2 - 0.04, BEAVE + 0.35), (0.16, 0.12, 0.7), bevel=-1)
    p.add("box", "ch_timber_d", (0, YB2 - 0.06, BEAVE - 0.05), (2 * BX + 0.3, 0.16, 0.2), bevel=-1)
    _cross(p, 0.0, YB2 - 0.05, BEAVE + 0.55, 1.4, "ch_timber", 0.12)
    _roof(p, rnd, 0.0, BX, BEAVE, BRIDGE, YB2 - 0.35, YB - 0.2, ov=0.35)

    # --- nave roof
    _roof(p, rnd, 0.0, HW, EAVE, RIDGE, YB - 0.4, YF + 0.35, ov=0.5)

    # --- frontispiece: thick front wall with door, rose window, timbers, steep gable
    fr = Wall(p, rnd, True, YF2, 1, YF2 - YF + 0.02)
    fspan = _gable_span(FX, FEAVE, FRIDGE)
    fr.courses(-FX, FX, 0.0, FRIDGE, [door_hole, rose_hole], fspan)
    for wall in (fr, fw):
        wall.spandrel(0.0, 1.6, DOOR[2], door_hole[3])
    for sgn in (-1, 1):  # side faces of the frontispiece
        p.add("box", rnd.choice(CREAM), (sgn * (FX - 0.01), (YF + YF2) / 2, FEAVE / 2 + 0.5), (0.04, YF2 - YF, FEAVE - 1.0), bevel=-1)
    # door: dark tympanum with planks in the pointed arch, stone voussoirs, threshold
    tym = [(-0.8, DOOR[2]), (0.8, DOOR[2])] + arch_pts(0.0, 1.6, DOOR[2])
    fr.prism("ch_door", tym, 0.1, -0.12)
    for k in range(-3, 4):
        fr.box("ch_timber_d", k * 0.22, DOOR[2] + 0.5, 0.03, 1.0, 0.03, -0.1)
    pts = arch_pts(0.0, 1.95, DOOR[2], 7)
    for i, ((x0, z0), (x1, z1)) in enumerate(zip(pts, pts[1:])):
        ln = math.hypot(x1 - x0, z1 - z0)
        fr.box(STONE[i % 3], (x0 + x1) / 2, (z0 + z1) / 2, ln + 0.05, 0.3, 0.2, 0.1, rot=-math.atan2(z1 - z0, x1 - x0))
    for sgn in (-1, 1):
        z = FL
        i = 0
        while z < DOOR[2] - 0.05:
            h = min(0.45, DOOR[2] - z)
            fr.box(STONE[(i + (sgn > 0)) % 3], sgn * (0.99 + (0.05 if i % 2 else 0.0)), z + h / 2, 0.34 + (0.1 if i % 2 else 0.0), h - 0.03, 0.2, 0.1)
            z += h
            i += 1
    fr.box("ch_stone_l", 0, FL - 0.04, 2.2, 0.1, YF2 - YF + 0.5, 0.25)
    # rose window: stone ring, coloured petals, hub
    rz, rr = ROSE
    for sgn in (-1, 1):  # wall halves round the circle
        semi = [(sgn * rr * math.sin(math.pi * i / 12), rz + rr * math.cos(math.pi * i / 12)) for i in range(13)]
        top, bot = rose_hole[3], rose_hole[2]
        half = [(0.0, top), (sgn * (rr + 0.05), top), (sgn * (rr + 0.05), bot), (0.0, bot)] + semi[::-1]
        if sgn > 0:
            half = half[::-1]
        fr.prism("ch_wall", half, fr.depth, 0.005)
        fw.prism("ch_wall_d", half, fw.depth, 0.005)
    depth_all = YF2 - YF + T
    for i in range(16):
        a0 = math.tau * i / 16
        p.add("box", STONE[i % 3], (math.sin(a0) * (rr + 0.1), YF2 + 0.05, rz + math.cos(a0) * (rr + 0.1)), (0.34, 0.2, 0.2),
              rot=(0, a0, 0), bevel=-1)
    glass_y = YF2 - depth_all / 2
    p.add("cyl", "ch_lead", (0, glass_y, rz), (2 * rr, 0.04, 2 * rr), seg=16, rot=(math.pi / 2, 0, 0))
    petals = ["sg_yellow", "sg_purple", "sg_amber", "sg_lilac"]
    for i in range(8):
        a0 = math.tau * i / 8
        p.add("box", petals[i % 4], (math.sin(a0) * rr * 0.58, glass_y, rz + math.cos(a0) * rr * 0.58), (0.34, 0.07, 0.5),
              rot=(0, a0, 0), bevel=-1)
        p.add("box", "ch_timber", (math.sin(a0) * rr * 0.5, glass_y, rz + math.cos(a0) * rr * 0.5), (0.05, 0.1, rr),
              rot=(0, a0, 0), bevel=-1)
    p.add("cyl", "sg_red", (0, glass_y, rz), (0.34, 0.09, 0.34), seg=8, rot=(math.pi / 2, 0, 0))
    # frontispiece timbers: corner posts, braces, eave beam, mid post beside the door
    for sgn in (-1, 1):
        p.add("box", "ch_timber", (sgn * (FX - 0.02), YF2 + 0.05, (PLINTH + FEAVE) / 2), (0.28, 0.16, FEAVE - PLINTH), bevel=-1)
        p.add("box", "ch_timber", (sgn * 1.55, YF2 + 0.04, (PLINTH + FEAVE) / 2), (0.2, 0.12, FEAVE - PLINTH), bevel=-1)
        p.add("box", "ch_timber_d", (sgn * 2.0, YF2 + 0.05, FEAVE - 0.6), (0.12, 0.1, 1.0), rot=(0, sgn * 0.7, 0), bevel=-1)
        _lantern(p, sgn * 1.55, YF2 + 0.1, 3.35, arm=0.35)
    p.add("box", "ch_timber_d", (0, YF2 + 0.07, FEAVE), (2 * FX + 0.2, 0.16, 0.24), bevel=-1)
    for sgn in (-1, 1):  # sill beam, stopped at the door's stone jambs
        p.add("box", "ch_timber_d", (sgn * (FX + 1.2) / 2, YF2 + 0.06, PLINTH + 0.06), (FX - 1.2, 0.14, 0.14), bevel=-1)
    _roof(p, rnd, 0.0, FX, FEAVE, FRIDGE, YF - 0.2, YF2 + 0.4, ov=0.4)

    # --- bell tower on the front ridge
    tx, ty, th = TOWER
    z0, z1, z2, z3 = 7.8, 9.25, 11.1, 13.0
    p.add("box", "ch_wall", (tx, ty, (z0 + z1) / 2), (2 * th, 2 * th, z1 - z0))
    for dx in (-th, th):
        for dy in (-th, th):
            p.add("box", "ch_timber", (tx + dx, ty + dy, (z0 + z2) / 2), (0.22, 0.22, z2 - z0), bevel=-1)
    p.add("box", "ch_timber_d", (tx, ty, z1), (2 * th + 0.3, 2 * th + 0.3, 0.2), bevel=-1)
    p.add("box", "ch_timber_d", (tx, ty, z1 - 0.5), (2 * th + 0.08, 2 * th + 0.08, 0.1), bevel=-1)
    p.add("box", "ch_timber_d", (tx, ty, (z0 + z1) / 2 - 0.25), (2 * th + 0.06, 2 * th + 0.06, 0.08), bevel=-1)
    # belfry: an open pointed arch on each face, a low rail, the bell
    ow, osp = 1.3, z1 + 0.55
    for face in range(4):
        ang = face * math.pi / 2
        c, s = math.cos(ang), math.sin(ang)
        # wall piece above and beside the arch, as a prism in the face's local frame (rotated about z)
        loc = (tx + s * th, ty + c * th, 0)
        prof = [(-th, osp), (-th, z2), (th, z2), (th, osp)] + arch_pts(0.0, ow, osp)
        p.add("prism", "ch_wall_l", loc, (1, 0.14, 1), rot=(0, 0, -ang), profile=prof)
        for side in (-1, 1):
            p.add("box", "ch_wall", (loc[0] + c * side * (th - (th - ow / 2) / 2), loc[1] - s * side * (th - (th - ow / 2) / 2), (z1 + osp) / 2),
                  (th - ow / 2, 0.14, osp - z1) if face % 2 == 0 else (0.14, th - ow / 2, osp - z1), bevel=-1)
        p.add("box", "ch_timber", (loc[0], loc[1], z1 + 0.42), (2 * th, 0.1, 0.08) if face % 2 == 0 else (0.1, 2 * th, 0.08), bevel=-1)
        pts = arch_pts(0.0, ow + 0.1, osp, 4)
        for (x0, zz0), (x1, zz1) in zip(pts, pts[1:]):
            mx = (x0 + x1) / 2
            ln = math.hypot(x1 - x0, zz1 - zz0)
            p.add("box", "ch_timber", (loc[0] + c * mx, loc[1] - s * mx, (zz0 + zz1) / 2), (ln + 0.04, 0.17, 0.09),
                  rot=(0, -math.atan2(zz1 - zz0, x1 - x0), -ang), bevel=-1)
    p.add("box", "ch_timber_d", (tx, ty, z2 + 0.05), (2 * th + 0.5, 2 * th + 0.5, 0.16), bevel=-1)
    p.add("box", "ch_timber_d", (tx, ty, z2 - 0.35), (2 * th - 0.1, 0.16, 0.16), bevel=-1)
    _bell(p, tx, ty, z2 - 0.45, 1.05)
    hs = th + 0.35
    p.add("cone", "ch_slate", (tx, ty, z2 + 0.13 + (z3 - z2) / 2), (hs * 2 * math.sqrt(2), hs * 2 * math.sqrt(2), z3 - z2),
          seg=4, rot=(0, 0, math.pi / 4))
    p.add("box", "ch_timber_d", (tx, ty, z3 - 0.05), (0.22, 0.22, 0.3), bevel=-1)
    _cross(p, tx, ty, z3 + 0.05, 1.25, "ch_timber", 0.14)

    # --- stone steps with cheek blocks
    sw = 3.4
    p.add("box", "ch_stone_l", (0, YF2 + 0.25, FL / 2), (sw, 0.5, FL))
    for i in range(STEPS):
        h = FL * (STEPS - i) / (STEPS + 1)
        y = YF2 + 0.5 + 0.35 * i + 0.175
        p.add("box", STONE[i % 3], (rnd.uniform(-0.03, 0.03), y, h / 2), (sw - 0.1 * i, 0.36, h))
    for sgn in (-1, 1):
        p.add("box", "ch_stone_d", (sgn * (sw / 2 + 0.25), YF2 + 0.8, 0.45), (0.5, 1.5, 0.9))
        p.add("box", "ch_stone", (sgn * (sw / 2 + 0.25), YF2 + 0.75, 0.95), (0.6, 1.0, 0.16))

    # --- open timber roof inside: arched trusses, plank-clad gables
    _trusses(p)
    _gable_lining(p, YF - T - 0.02, True)
    _gable_lining(p, YB + T + 0.02, False)

    ob = p.build()
    convert_refs.STYLE["town_church2"] = {}
    convert_refs.stylize(ob, "town_church2")
    _layout()


def _trusses(p):
    s = math.atan2(RIDGE - EAVE, HW)
    for y in (-5.45, -3.925, -1.975, -0.025, 1.95):
        for sgn in (-1, 1):
            # rafter under the deck
            x0, z0 = sgn * (HW - T), EAVE + 0.0
            ln = math.hypot(HW - T, RIDGE - EAVE - (T * math.tan(s)))
            p.add("box", "ch_timber_d", (sgn * (HW - T) / 2, y, (EAVE + T * math.tan(s) + RIDGE) / 2 - 0.2),
                  (ln, 0.2, 0.22), rot=(0, sgn * s, 0), bevel=-1)
            # curved brace from the wall post up to the collar: quarter arc in 5 pieces
            cxa, cza, r = sgn * 1.2, IN_TOP - 0.55, HW - T - 1.2 - 0.12
            pts = [(cxa + sgn * r * math.cos(math.pi / 2 * i / 5), cza + 2.2 * math.sin(math.pi / 2 * i / 5)) for i in range(6)]
            for (a0, b0), (a1, b1) in zip(pts, pts[1:]):
                p.add("box", "ch_timber", ((a0 + a1) / 2, y, (b0 + b1) / 2), (math.hypot(a1 - a0, b1 - b0) + 0.05, 0.16, 0.18),
                      rot=(0, -math.atan2(b1 - b0, a1 - a0), 0), bevel=-1)
            p.add("box", "ch_timber", (sgn * (HW - T - 0.1), y, IN_TOP - 0.25), (0.2, 0.18, 0.9), bevel=-1)  # wall post head
        p.add("box", "ch_timber", (0, y, IN_TOP + 1.65), (2.6, 0.18, 0.2), bevel=-1)  # collar
        p.add("box", "ch_timber_d", (0, y, (IN_TOP + 1.65 + RIDGE) / 2), (0.16, 0.16, RIDGE - IN_TOP - 1.65), bevel=-1)
    p.add("box", "ch_timber_d", (0, (YB + YF) / 2, RIDGE - 0.25), (0.22, YF - YB - 0.4, 0.24), bevel=-1)  # ridge beam
    for sgn in (-1, 1):
        for f in (0.35, 0.7):  # purlins
            p.add("box", "ch_timber_d", (sgn * (HW - T) * (1 - f), (YB + YF) / 2, EAVE + (RIDGE - EAVE) * f - 0.18),
                  (0.16, YF - YB - 0.4, 0.16), bevel=-1)


def _gable_lining(p, y, front):
    """Vertical plank cladding on the inside of a gable, above the room lining."""
    rnd = random.Random(7 if front else 9)
    k = (HW - T) / (RIDGE - EAVE)
    x = -(HW - T)
    while x < HW - T - 0.05:
        w = rnd.uniform(0.22, 0.3)
        xm = x + w / 2
        top = EAVE + (HW - T - abs(xm)) / k if abs(xm) < HW - T else EAVE
        top = min(top, RIDGE) + 0.1
        z0 = IN_TOP - 0.05
        if front and abs(xm) < ROSE[1] + 0.15:
            for a, b in ((z0, ROSE[0] - ROSE[1] - 0.1), (ROSE[0] + ROSE[1] + 0.1, top)):
                if b - a > 0.05:
                    p.add("box", rnd.choice(["ch_timber", "wood", "ch_timber_d"]), (xm, y, (a + b) / 2), (w - 0.02, 0.04, b - a), bevel=-1)
        else:
            p.add("box", rnd.choice(["ch_timber", "wood", "ch_timber"]), (xm, y, (z0 + top) / 2), (w - 0.02, 0.04, top - z0), bevel=-1)
        x += w


def _layout():
    lo = (-HW + T + 0.05, YB + T + 0.05, FL)
    hi = (HW - T - 0.05, YF - T - 0.05, IN_TOP)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (1, 0, 0), "right": (-1, 0, 0)}
    wins = []
    for side, a, w, sill, spring in WINDOWS:
        top = apex(w, spring)
        zc = (sill + top) / 2
        c = {"front": (a, YF, zc), "back": (a, YB, zc), "left": (HW, a, zc), "right": (-HW, a, zc)}[side]
        wins.append({"center": g(c), "size": [w, top - sill], "normal": g(normals[side]), "glass": False})
    info = {
        "floor": FL, "floors": 1, "vault": True,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF2},
        "porch_z": -(YF2 + 0.5 + 0.35 * STEPS), "porch_y": FL, "ramp_in": True, "top_step_z": -(YF2 + 0.5),
        "windows": wins,
    }
    with open(os.path.join(OUT, "town_church2.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ chapel furnishings
_kit = lambda f: asset(f, family="building_kit")


@_kit
def church_pew():
    """Pew 2.7 m, seat facing +Y: plank seat and back, tall end boards with a rounded cap."""
    p = Part("church_pew")
    L = 2.7
    p.add("box", "wood", (0, 0.02, 0.46), (L - 0.1, 0.44, 0.07))
    p.add("box", "wood_light", (0, 0.22, 0.42), (L - 0.1, 0.05, 0.1), bevel=-1)
    p.add("box", "wood", (0, -0.2, 0.8), (L - 0.1, 0.06, 0.55), rot=(-0.12, 0, 0))
    p.add("box", "wood_light", (0, -0.24, 1.08), (L - 0.06, 0.09, 0.07), bevel=-1)
    p.add("box", "wood_dark", (0, -0.12, 0.1), (L - 0.1, 0.05, 0.08), bevel=-1)  # kneeler rail
    for sgn in (-1, 1):
        x = sgn * (L / 2 - 0.05)
        p.add("box", "wood_dark", (x, -0.02, 0.52), (0.09, 0.58, 1.04))
        p.add("cyl", "wood_dark", (x, -0.07, 1.04), (0.48, 0.09, 0.48), seg=10, rot=(0, math.pi / 2, 0))
        p.add("box", "wood", (x + sgn * 0.035, 0.0, 0.5), (0.03, 0.4, 0.62), bevel=-1)
    p.add("box", "wood_dark", (0, 0.24, 0.62), (L - 0.12, 0.05, 0.04), bevel=-1)  # hymn shelf lip of the next row
    p.build()


@_kit
def church_altar():
    """Altar 1.9 x 0.8 m on a low dais: linen cloth with a gold cross, candlesticks, an open book."""
    p = Part("church_altar")
    p.add("box", "ch_marble", (0, 0, 0.06), (2.5, 1.3, 0.12))
    p.add("box", "wood_dark", (0, 0, 0.58), (1.9, 0.8, 0.92))
    for sgn in (-1, 1):
        p.add("box", "wood", (sgn * 0.88, 0.41, 0.58), (0.14, 0.04, 0.92), bevel=-1)
    p.add("box", "ch_linen", (0, 0.0, 1.055), (2.0, 0.9, 0.03), bevel=-1)
    p.add("box", "ch_linen", (0, 0.44, 0.78), (1.5, 0.02, 0.55), bevel=-1)
    p.add("box", "gold", (0, 0.456, 0.62), (0.4, 0.01, 0.04), bevel=-1)
    p.add("box", "gold", (0, 0.456, 0.82), (0.09, 0.01, 0.36), bevel=-1)
    p.add("box", "gold", (0, 0.456, 0.88), (0.26, 0.01, 0.07), bevel=-1)
    p.add("box", "gold", (0, 0.456, 0.53), (1.5, 0.012, 0.04), bevel=-1)
    for sgn in (-1, 1):  # open book on a stand
        p.add("box", "ch_linen", (sgn * 0.13, 0.05, 1.11), (0.25, 0.34, 0.03), rot=(0.2, sgn * 0.12, 0), bevel=-1)
    p.add("box", "cloth_red", (0, 0.03, 1.09), (0.54, 0.38, 0.02), rot=(0.2, 0, 0), bevel=-1)
    for x in (-0.8, -0.6, 0.6, 0.8):
        h = 0.32 if abs(x) > 0.7 else 0.22
        p.add("cyl", "gold", (x, -0.15, 1.08), (0.1, 0.1, 0.03), seg=6)
        p.add("cyl", "ch_candle", (x, -0.15, 1.07 + h / 2), (0.05, 0.05, h), seg=6)
        p.add("cone", "lamp_glow", (x, -0.15, 1.1 + h), (0.04, 0.04, 0.08), seg=5)
    p.build()


@_kit
def church_cross():
    """Large wooden cross 1.3 x 2.4 m with a gold heart, back at y = 0 (stands behind the altar)."""
    p = Part("church_cross")
    p.add("box", "ch_timber", (0, 0.08, 1.2), (0.22, 0.14, 2.4))
    p.add("box", "ch_timber", (0, 0.08, 1.7), (1.3, 0.14, 0.22))
    p.add("box", "ch_timber_d", (0, 0.16, 1.7), (0.3, 0.04, 0.3), rot=(0, math.pi / 4, 0), bevel=-1)
    p.add("box", "ch_timber_d", (0, 0.08, 0.06), (0.5, 0.3, 0.12), bevel=-1)
    p.build()


@_kit
def church_pulpit():
    """Wooden pulpit with a slanted book desk; faces +Y."""
    p = Part("church_pulpit")
    p.add("box", "wood_dark", (0, 0, 0.05), (0.8, 0.7, 0.1))
    p.add("prism", "wood", (0, 0, 0), (1, 0.55, 1), profile=[(-0.3, 0.1), (0.3, 0.1), (0.36, 1.0), (-0.36, 1.0)])
    for x in (-0.18, 0.0, 0.18):
        p.add("box", "wood_dark", (x, 0.285, 0.6), (0.08, 0.02, 0.7), bevel=-1)
    p.add("box", "wood_light", (0, 0.05, 1.07), (0.85, 0.7, 0.06), rot=(-0.3, 0, 0))
    p.add("box", "gold", (0, 0.29, 0.86), (0.08, 0.02, 0.22), bevel=-1)
    p.add("box", "gold", (0, 0.29, 0.9), (0.18, 0.02, 0.06), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "ch_linen", (sgn * 0.13, 0.08, 1.13), (0.24, 0.32, 0.03), rot=(-0.3, sgn * 0.1, 0), bevel=-1)
    p.build()


@_kit
def church_statue():
    """Hooded saint in stone, hands joined, on a pedestal (1.9 m); faces +Y."""
    p = Part("church_statue")
    p.add("box", "ch_stone_d", (0, 0, 0.25), (0.62, 0.62, 0.5))
    p.add("box", "ch_stone", (0, 0, 0.53), (0.7, 0.7, 0.08), bevel=-1)
    p.loft("ch_stone_l", [((0, 0, 0.57), 0.27, 0.22), ((0, 0, 1.0), 0.22, 0.18), ((0, 0, 1.45), 0.2, 0.15),
                          ((0, 0, 1.6), 0.17, 0.14)], seg=7)
    p.loft("ch_stone_l", [((0, -0.02, 1.58), 0.15, 0.15), ((0, -0.01, 1.78), 0.14, 0.15), ((0, -0.03, 1.93), 0.0, 0.0)], seg=7)
    p.add("box", "ch_stone_d", (0, 0.08, 1.77), (0.15, 0.04, 0.17), bevel=-1)          # face in the hood shadow
    p.add("box", "ch_stone_l", (0, 0.2, 1.2), (0.14, 0.12, 0.22), rot=(0.25, 0, 0))     # joined hands
    for sgn in (-1, 1):
        p.add("box", "ch_stone", (sgn * 0.11, 0.12, 1.24), (0.09, 0.22, 0.1), rot=(0, 0, -sgn * 0.5))
    p.build()


@_kit
def church_chandelier():
    """Iron ring chandelier, 1.6 m across, eight candles, three chains to a hook. Origin at the hook."""
    p = Part("church_chandelier")
    R, zr = 0.8, -1.4
    for i in range(16):
        a = math.tau * i / 16
        p.add("box", "iron", (R * math.cos(a), R * math.sin(a), zr), (0.06, 2 * math.pi * R / 16 + 0.02, 0.07),
              rot=(0, 0, a), bevel=-1)
    for i in range(8):
        a = math.tau * i / 8
        x, y = R * math.cos(a), R * math.sin(a)
        p.add("cyl", "iron", (x, y, zr + 0.06), (0.12, 0.12, 0.04), seg=6)
        p.add("cyl", "ch_candle", (x, y, zr + 0.17), (0.06, 0.06, 0.2), seg=6)
        p.add("cone", "lamp_glow", (x, y, zr + 0.32), (0.05, 0.05, 0.1), seg=5)
    for i in range(3):  # chains as straight iron rods from the hook to the ring
        a = math.tau * i / 3
        x, y = R * math.cos(a), R * math.sin(a)
        ln = math.hypot(R, zr)
        tilt = -math.atan2(R, -zr)
        p.add("box", "iron", (x / 2, y / 2, zr / 2), (0.03, 0.03, ln), rot=(0, tilt, a), bevel=-1)
    p.add("cyl", "iron", (0, 0, -0.05), (0.14, 0.14, 0.1), seg=6)
    p.add("box", "iron", (0, 0, 0.25), (0.035, 0.035, 0.5), bevel=-1)
    p.build()


@_kit
def church_candelabra():
    """Floor candelabra 1.45 m with three candles; faces +Y."""
    p = Part("church_candelabra")
    for i in range(3):
        a = math.tau * i / 3
        p.add("box", "iron", (0.14 * math.cos(a), 0.14 * math.sin(a), 0.05), (0.3, 0.05, 0.05), rot=(0, 0, a), bevel=-1)
    p.add("cyl", "ch_bronze", (0, 0, 0.62), (0.05, 0.05, 1.15), seg=6)
    p.add("cyl", "ch_bronze", (0, 0, 0.35), (0.1, 0.1, 0.08), seg=6)
    p.add("box", "ch_bronze", (0, 0, 1.2), (0.62, 0.05, 0.04), bevel=-1)
    for x, h in ((-0.29, 0.2), (0.0, 0.28), (0.29, 0.2)):
        z = 1.2 if x else 1.22
        if x:
            p.add("box", "ch_bronze", (x, 0, 1.26), (0.04, 0.04, 0.12), bevel=-1)
        p.add("cyl", "ch_bronze", (x, 0, 1.32), (0.11, 0.11, 0.03), seg=6)
        p.add("cyl", "ch_candle", (x, 0, 1.33 + h / 2), (0.055, 0.055, h), seg=6)
        p.add("cone", "lamp_glow", (x, 0, 1.36 + h), (0.045, 0.045, 0.09), seg=5)
    p.build()


@_kit
def church_banner():
    """Red banner with a gold cross on an iron rod, 0.8 x 1.9 m, pointed hem; back at y = 0, origin at the rod."""
    p = Part("church_banner")
    p.add("cyl", "iron", (0, 0.06, 0), (0.04, 0.04, 1.0), seg=6, rot=(0, math.pi / 2, 0))
    for sgn in (-1, 1):
        p.add("sphere", "gold", (sgn * 0.5, 0.06, 0), (0.07, 0.07, 0.07))
    p.add("prism", "cloth_red", (0, 0.05, 0), (1, 0.03, 1), profile=[(-0.4, -1.7), (0.0, -1.95), (0.4, -1.7), (0.4, -0.04), (-0.4, -0.04)])
    p.add("prism", "gold", (0, 0.065, 0), (1, 0.01, 1), profile=[(-0.33, -1.62), (0.0, -1.84), (0.33, -1.62), (0.33, -1.58), (0.0, -1.79), (-0.33, -1.58)])
    p.add("box", "gold", (0, 0.07, -0.8), (0.08, 0.01, 0.75), bevel=-1)
    p.add("box", "gold", (0, 0.07, -0.65), (0.42, 0.01, 0.08), bevel=-1)
    for x in (-0.4, 0.4):
        p.add("box", "gold", (x, 0.065, -0.85), (0.03, 0.01, 1.62), bevel=-1)
    p.build()


@_kit
def church_confessional():
    """Confessional booth 1.5 x 0.9 x 2.5 m: carved door, red curtain side, a cross on the pediment; faces +Y."""
    p = Part("church_confessional")
    W, D, H = 1.5, 0.9, 2.3
    p.add("box", "wood_dark", (0, 0, 0.05), (W + 0.1, D + 0.1, 0.1))
    p.add("box", "wood", (0, -D / 2 + 0.04, H / 2), (W, 0.08, H))
    for sgn in (-1, 1):
        p.add("box", "wood", (sgn * (W / 2 - 0.04), 0, H / 2), (0.08, D, H))
    p.add("box", "wood_dark", (0, 0, H + 0.04), (W + 0.12, D + 0.12, 0.1), bevel=-1)
    p.add("prism", "wood_dark", (0, 0, H + 0.08), (1, D + 0.12, 1), profile=[(-W / 2 - 0.06, 0), (W / 2 + 0.06, 0), (0, 0.42)])
    p.add("box", "wood", (0, D / 2 - 0.03, 1.2), (0.12, 0.06, 2.1), bevel=-1)  # centre post
    p.add("box", "wood_light", (W / 4, D / 2 - 0.04, 1.08), (W / 2 - 0.16, 0.05, 1.9))  # door
    p.add("prism", "wood_dark", (W / 4, D / 2 - 0.01, 1.4), (1, 0.03, 1), profile=[(-0.22, 0), (0.22, 0), (0.22, 0.4), (0, 0.6), (-0.22, 0.4)])
    p.add("sphere", "brass", (W / 4 - 0.22, D / 2, 1.05), (0.06, 0.05, 0.06))
    p.add("box", "ch_carpet", (-W / 4, D / 2 - 0.05, 1.1), (W / 2 - 0.16, 0.05, 1.85))
    for k in range(4):
        p.add("box", "ch_carpet_d", (-W / 4 - 0.22 + k * 0.15, D / 2 - 0.02, 1.1), (0.03, 0.02, 1.85), bevel=-1)
    p.add("box", "iron", (-W / 4, D / 2 - 0.02, 2.05), (W / 2 - 0.1, 0.03, 0.03), bevel=-1)
    _cross(p, 0.0, 0.0, H + 0.45, 0.5, "gold", 0.06)
    p.build()


@_kit
def church_gallery():
    """Organ gallery over the entrance: deck 7.9 x 0.95 m at 2.6 m on two posts, turned rail, organ pipes
    against the front wall. Origin: floor, middle of the wall; the gallery extends towards -Y."""
    p = Part("church_gallery")
    W, D, Z = 7.9, 0.95, 2.6
    p.add("box", "wood_dark", (0, -D / 2, Z - 0.1), (W, D, 0.2))
    p.add("box", "wood", (0, -D + 0.05, Z - 0.22), (W, 0.12, 0.26), bevel=-1)
    for x in (-2.9, 2.9):
        p.add("box", "wood_dark", (x, -D + 0.1, Z / 2 - 0.1), (0.2, 0.2, Z - 0.2))
        p.add("box", "wood", (x + 0.3 * (1 if x < 0 else -1) * -1, -D + 0.1, Z - 0.45), (0.08, 0.1, 0.7), rot=(0, 0.7 if x > 0 else -0.7, 0), bevel=-1)
    p.add("box", "wood", (0, -D + 0.05, Z + 0.9), (W, 0.1, 0.08), bevel=-1)
    p.add("box", "wood_dark", (0, -D + 0.05, Z + 0.05), (W, 0.1, 0.08), bevel=-1)
    n = 34
    for i in range(n + 1):
        x = -W / 2 + 0.1 + (W - 0.2) * i / n
        p.add("cyl", "wood_light", (x, -D + 0.05, Z + 0.48), (0.06, 0.06, 0.8), seg=5)
    # organ case and pipes
    p.add("box", "wood_dark", (0, -0.25, Z + 0.4), (2.6, 0.5, 0.8))
    p.add("box", "ch_linen", (0, -0.52, Z + 0.72), (1.2, 0.08, 0.06), bevel=-1)
    for i in range(11):
        x = -1.1 + 0.22 * i
        h = 1.1 + 0.6 * (1 - abs(i - 5) / 5)
        p.add("cyl", "ch_bronze", (x, -0.18, Z + 0.8 + h / 2), (0.15, 0.15, h), seg=8)
        p.add("cone", "ch_bronze", (x, -0.18, Z + 0.86), (0.15, 0.15, 0.12), seg=8, rot=(math.pi, 0, 0))
    for i in range(6):
        x = -2.0 + i * 0.16 if i < 3 else 1.68 + (i - 3) * 0.16
        h = 0.9 - 0.1 * abs(i - 2.5)
        p.add("cyl", "ch_bronze", (x, -0.15, Z + 0.4 + h / 2), (0.12, 0.12, h), seg=8)
    p.build()


@_kit
def church_carpet():
    """Red aisle runner 1.4 x 6.0 m with gold borders and dark diamonds; 2 cm thick."""
    p = Part("church_carpet")
    p.add("box", "ch_carpet", (0, 0, 0.01), (1.4, 6.0, 0.02), bevel=-1)
    for sgn in (-1, 1):
        p.add("box", "gold", (sgn * 0.56, 0, 0.022), (0.06, 5.9, 0.01), bevel=-1)
        p.add("box", "ch_carpet_d", (sgn * 0.64, 0, 0.022), (0.06, 5.9, 0.01), bevel=-1)
    for k in range(7):
        p.add("box", "ch_carpet_d", (0, -2.7 + k * 0.9, 0.022), (0.2, 0.2, 0.01), rot=(0, 0, math.pi / 4), bevel=-1)
    p.build()


@_kit
def church_pillar():
    """Interior timber post 0.24 m square, 4.3 m high, on a stone base; against a wall (back at y = 0)."""
    p = Part("church_pillar")
    p.add("box", "ch_stone", (0, 0.15, 0.15), (0.36, 0.3, 0.3))
    p.add("box", "ch_timber", (0, 0.13, 2.2), (0.24, 0.24, 4.2))
    p.add("box", "ch_timber_d", (0, 0.13, 1.05), (0.28, 0.28, 0.06), bevel=-1)
    p.build()
