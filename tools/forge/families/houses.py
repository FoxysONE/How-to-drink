"""Houses pack (owner's concept sheet "PACK HABITATIONS (x6)", assets/concepts/ville/habitations.png).

Six modular settler houses for the free-play town growth (scripts/world/town_growth.gd), exterior only
with closed doors, plus their yard accessories:
    house_pioneer   1 pioneer cabin: one room, small porch, stone chimney on the side
    house_family    2 family house: red, covered porch across the front, front gable, brick chimney
    house_baywindow 3 bay-window house: larger, ochre, bow window under a front gable, side porch
    house_duplex    4 duplex: two units under one roof, olive, two doors, split porch, shared chimney
    house_rancher   5 rancher's house: sturdy dark wood, lean-to woodshed, big stone chimney, wagon wheel
    house_stilts    6 stilt house: raised on braced piles, deck and side stair
    house_outhouse, house_woodshed, house_laundry, house_gate, house_logpile, house_pergola (accessories;
    the sheet's fence, barrels and wagon wheel reuse fence, barrel, barrel_small and wagon_wheel).

Every house fits the growth yard: footprint <= 6.0 m (x) by 5.0 m (y) with porch, steps and roof
overhang; origin on the ground at the centre of that footprint; front = Blender +Y (Godot -Z).
Slightly crooked on purpose (leaning walls, sagging ridge), low poly, flat matte palette colours.

Recolouring: walls, trim, roof, doors, glass and stone use the generic keys house_wall, house_wall_d,
house_trim, house_roof, house_roof_d, house_door, house_glass, house_stone, house_stone_d. Each house
exports its own default colours under those names, so Godot can repaint any house with
Visuals.tint(root, {"house_wall": Color(...), ...}) (TownGrowth does it per site). Decks, steps and
accessories use the wood keys, which Godot paints with the plank textures (Visuals.texture).
"""
import math, random
import bmesh, bpy
from core import PALETTE, Part, asset, lin

PALETTE.update({
    "house_wall": "9C6B3F", "house_wall_d": "8A5C34", "house_trim": "C9A27A", "house_roof": "8A4A32",
    "house_roof_d": "733C28", "house_door": "5A3520", "house_glass": "3B4148", "house_stone": "A89580",
    "house_stone_d": "8C7A66", "house_cloth_blue": "4A6FA5",
})

# Default colours per house (concept sheet): wall, wall_d, trim, roof, roof_d, door
TONES = {
    "house_pioneer": ("9C6B3F", "87592F", "C49A6C", "8A4A32", "763D29", "5A3520"),
    "house_family": ("9E3D2B", "873223", "E3D2B0", "7E4A34", "6A3C2A", "6B4226"),
    "house_baywindow": ("C99245", "B58038", "EDE0C4", "8A4A32", "733C28", "6B4226"),
    "house_duplex": ("8C9363", "7A8253", "E3D6B6", "7A4A36", "663C2C", "6B4226"),
    "house_rancher": ("7C4C2E", "6A3F25", "A47A50", "6B3A2A", "5A3022", "4A2C1A"),
    "house_stilts": ("C2A27A", "AC8C66", "8A6A4A", "7A3F2A", "673424", "5A3520"),
}
T = 0.08  # wall plank thickness


def _tone(name):
    """Sets the house_* palette materials to this house's default colours (materials outlive exports)."""
    keys = ("house_wall", "house_wall_d", "house_trim", "house_roof", "house_roof_d", "house_door")
    for k, h in zip(keys, TONES[name]):
        PALETTE[k] = h
        m = bpy.data.materials.get(k)
        if m is None:
            continue
        col = (*lin(h), 1.0)
        m.diffuse_color = col
        b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if m.node_tree else None
        if b:
            b.inputs["Base Color"].default_value = col


def _log(p, loc, length, r, axis="y", end="wood_pale", seg=6, both=False):
    rot = (math.pi / 2, 0, 0) if axis == "y" else (0, math.pi / 2, 0)
    p.add("cyl", "wood", loc, (2 * r, 2 * r, length), seg=seg, rot=rot)
    ends = (1, -1) if both else (1,)
    for s in ends:
        d = (0, s * length / 2, 0) if axis == "y" else (s * length / 2, 0, 0)
        p.add("cyl", end, (loc[0] + d[0], loc[1] + d[1], loc[2] + d[2]), (2 * r * 0.86, 2 * r * 0.86, 0.02), seg=seg, rot=rot)


def _barrel(p, x, y, z=0.0, r=0.26, h=0.62):
    p.add("lathe", "wood_light", (x, y, z), profile=[(r * 0.86, 0), (r, h * 0.5), (r * 0.86, h)], seg=8)
    for dz in (0.1, h - 0.1):
        p.add("cyl", "iron", (x, y, z + dz), (2 * r * 0.95, 2 * r * 0.95, 0.04), seg=8)


def _wheel(p, x, y, z, r=0.5, plane="x"):
    """Wagon wheel standing in the y-z plane (plane='x') or the x-z plane (plane='y')."""
    for k in range(10):
        a = k * math.tau / 10
        c, s = r * math.cos(a), r * math.sin(a)
        if plane == "x":
            p.add("box", "wood", (x, y + c, z + s), (0.08, 0.34, 0.09), rot=(a + math.pi / 2, 0, 0), bevel=-1)
        else:
            p.add("box", "wood", (x + c, y, z + s), (0.34, 0.08, 0.09), rot=(0, -a - math.pi / 2, 0), bevel=-1)
    for k in range(5):
        a = k * math.pi / 5
        if plane == "x":
            p.add("box", "wood_light", (x, y, z), (0.05, 0.05, 2 * r - 0.06), rot=(a, 0, 0), bevel=-1)
        else:
            p.add("box", "wood_light", (x, y, z), (0.05, 0.05, 2 * r - 0.06), rot=(0, a, 0), bevel=-1)
    p.add("cyl", "iron", (x, y, z), (0.18, 0.18, 0.16), seg=6, rot=(0, math.pi / 2, 0) if plane == "x" else (math.pi / 2, 0, 0))


class House:
    """Body: box x0..x1, y0..y1, floor at fl, eaves at h, gable roof with its ridge along x (rh above h).
    Faces: front (+y), back (-y), xn (-x), xp (+x). Openings must be added before walls()."""

    def __init__(self, name, x0, x1, y0, y1, fl, h, rh, ov=0.3):
        _tone(name)
        self.name, self.p, self.rnd = name, Part(name), random.Random(name)
        self.x0, self.x1, self.y0, self.y1 = x0, x1, y0, y1
        self.fl, self.h, self.rh, self.rz, self.ov = fl, h, rh, h + rh, ov
        self.xc, self.yc = (x0 + x1) / 2, (y0 + y1) / 2
        self.ang = math.atan2(rh, (y1 - y0) / 2)
        self.holes = {"front": [], "back": [], "xn": [], "xp": []}

    def face(self, f):
        return {"front": (True, self.y1, 1), "back": (True, self.y0, -1),
                "xn": (False, self.x0, -1), "xp": (False, self.x1, 1)}[f]

    def put(self, f, m, u, off, z, su, t, sz, spin=0.0, bevel=-1):
        along_x, plane, out = self.face(f)
        if along_x:
            self.p.add("box", m, (u, plane + out * off, z), (su, t, sz), rot=(0, spin, 0), bevel=bevel)
        else:
            self.p.add("box", m, (plane + out * off, u, z), (t, su, sz), rot=(spin, 0, 0), bevel=bevel)

    def roof_z(self, y):
        return self.rz - math.tan(self.ang) * abs(y - self.yc)

    # ---------------------------------------------------------------- openings
    def door(self, f, u, w=0.95, h=2.0):
        z0 = self.fl
        self.holes[f].append((u - w / 2, u + w / 2, z0 - 0.05, z0 + h))
        for i in range(3):
            self.put(f, "house_door", u - w / 3 + i * w / 3, -0.03, z0 + h / 2, w / 3 - 0.015, 0.05, h)
        for dz in (0.3, h - 0.3):
            self.put(f, "house_door", u, 0.0, z0 + dz, w - 0.1, 0.04, 0.12)
        self.put(f, "house_door", u, 0.0, z0 + h / 2, math.hypot(w - 0.12, h - 0.6) - 0.06, 0.035, 0.1,
                 spin=math.atan2(h - 0.6, w - 0.12))
        for s in (-1, 1):
            self.put(f, "house_trim", u + s * (w / 2 + 0.06), 0.03, z0 + h / 2 + 0.05, 0.12, 0.07, h + 0.1)
        self.put(f, "house_trim", u, 0.03, z0 + h + 0.1, w + 0.34, 0.08, 0.14)
        self.put(f, "brass", u + w / 2 - 0.15, 0.04, z0 + 1.0, 0.06, 0.06, 0.06)

    def window(self, f, u, w=0.8, h=0.9, zc=None, shutters=False):
        zc = zc if zc is not None else self.fl + 1.35
        self.holes[f].append((u - w / 2, u + w / 2, zc - h / 2, zc + h / 2))
        self.put(f, "house_glass", u, -0.04, zc, w, 0.03, h)
        self.put(f, "house_trim", u, -0.01, zc, 0.05, 0.04, h)
        self.put(f, "house_trim", u, -0.01, zc, w, 0.04, 0.05)
        self.put(f, "house_trim", u, 0.03, zc + h / 2 + 0.06, w + 0.26, 0.07, 0.12)
        self.put(f, "house_trim", u, 0.05, zc - h / 2 - 0.05, w + 0.3, 0.12, 0.08)
        for s in (-1, 1):
            self.put(f, "house_trim", u + s * (w / 2 + 0.05), 0.03, zc, 0.1, 0.07, h + 0.05)
            if shutters:
                self.put(f, "house_door", u + s * (w * 0.75 + 0.12), 0.03, zc, w / 2, 0.05, h + 0.04,
                         spin=self.rnd.uniform(-0.04, 0.04))

    def bay(self, u, w=1.7, d=0.55):
        """Bow window on the front: a three-sided glazed bay with a low base and a sloped cap."""
        f, yf, fl = "front", self.y1, self.fl
        self.holes[f].append((u - w / 2, u + w / 2, fl, fl + 2.1))
        fw = w - 2 * d
        plan = [(u - w / 2, yf), (u + w / 2, yf), (u + fw / 2, yf + d), (u - fw / 2, yf + d)]

        def slab(z0, z1, m, grow=0.0):
            pl = [(x + (0 if abs(y - yf) < 1e-6 else (grow if x > u else -grow)), y + (grow if y > yf + 1e-6 else 0))
                  for x, y in plan]
            self.p.add("prism", m, (0, 0, (z0 + z1) / 2), (1, z1 - z0, 1), rot=(-math.pi / 2, 0, 0),
                       profile=[(x, -y) for x, y in pl])
        slab(0.0, fl + 0.75, "house_wall")
        slab(fl + 0.72, fl + 0.8, "house_trim", 0.04)
        slab(fl + 1.9, fl + 2.15, "house_wall")
        slab(fl + 2.15, fl + 2.27, "house_roof", 0.08)
        slab(fl + 2.27, fl + 2.35, "house_roof_d", -0.05)
        gz, gh = fl + 1.35, 1.1
        self.p.add("box", "house_glass", (u, yf + d - 0.02, gz), (fw, 0.04, gh), bevel=-1)
        self.p.add("box", "house_trim", (u, yf + d, gz), (0.05, 0.05, gh), bevel=-1)
        for s in (-1, 1):
            cx, cy = u + s * (fw / 2 + d / 2), yf + d / 2
            self.p.add("box", "house_glass", (cx - s * 0.01, cy - 0.01, gz), (d * math.sqrt(2), 0.04, gh),
                       rot=(0, 0, -s * math.pi / 4), bevel=-1)
            for (px, py) in ((u + s * fw / 2, yf + d), (u + s * w / 2, yf)):
                self.p.add("box", "house_trim", (px, py + 0.02, gz), (0.1, 0.1, gh + 0.1), bevel=-1)

    def dormer(self, u, w=2.2, dh=1.0):
        """Front gable over the eave: a triangle of wall with a small window and its own little roof."""
        yf, h = self.y1, self.h
        self.p.add("prism", "house_wall", (0, yf - 0.06, 0), (1, 0.14, 1),
                   profile=[(u - w / 2, h - 0.05), (u + w / 2, h - 0.05), (u, h + dh)])
        self.window("front", u, 0.5, 0.45, h + dh * 0.38)
        self.holes["front"].pop()  # the window sits on the gable, not on the planks
        b = math.atan2(dh, w / 2)
        ov = 0.22
        ym = self.yc + (self.rz - h - dh) / math.tan(self.ang)
        y_front = yf + 0.28
        ln = y_front - ym
        sl = (w / 2 + ov) / math.cos(b)
        for s in (-1, 1):
            cx = u + s * (w / 2 + ov) / 2
            cz = h + dh - math.tan(b) * (w / 2 + ov) / 2 + 0.1
            half = ln / 2
            self.p.add("box", "house_roof", (cx, ym + half * 0.5, cz), (sl, half, 0.08), rot=(0, s * b, 0), bevel=-1)
            self.p.add("box", "house_roof_d", (cx, ym + half * 1.5, cz + 0.005), (sl, half, 0.08), rot=(0, s * b, 0), bevel=-1)
            self.p.add("box", "house_trim", (cx, y_front + 0.03, cz - 0.05), (sl, 0.07, 0.2), rot=(0, s * b, 0), bevel=-1)
        self.p.add("box", "house_roof_d", (u, (ym + y_front) / 2, h + dh + 0.17), (0.18, ln, 0.08), bevel=-1)

    # ---------------------------------------------------------------- shell
    def _planks(self, along_x, fixed, a0, a1, z0, z1, holes, out, span=None):
        rnd, z = self.rnd, z0
        while z < z1 - 0.03:
            hh = min(rnd.uniform(0.28, 0.34), z1 - z)
            if z1 - (z + hh) < 0.12:
                hh = z1 - z
            s0, s1 = span(z + hh / 2) if span else (a0, a1)
            segs, s = [], s0
            for h0, h1, hz0, hz1 in sorted(holes):
                if hz0 < z + hh - 0.02 and z + 0.02 < hz1:
                    if h0 > s:
                        segs.append((s, min(h0, s1)))
                    s = max(s, h1)
            segs.append((s, s1))
            for a, b in segs:
                if b - a < 0.06:
                    continue
                m = rnd.choice(("house_wall", "house_wall", "house_wall", "house_wall_d"))
                c, tilt = fixed - out * T / 2, 0.07 * out
                if along_x:
                    self.p.add("box", m, ((a + b) / 2, c, z + hh / 2), (b - a, T, hh + 0.02), rot=(tilt, 0, 0), bevel=-1)
                else:
                    self.p.add("box", m, (c, (a + b) / 2, z + hh / 2), (T, b - a, hh + 0.02), rot=(0, -tilt, 0), bevel=-1)
            z += hh

    def walls(self, gables=True, stone=True):
        x0, x1, y0, y1, fl, h = self.x0, self.x1, self.y0, self.y1, self.fl, self.h
        hd = (y1 - y0) / 2
        self._planks(True, y1, x0, x1, fl, h, self.holes["front"], 1)
        self._planks(True, y0, x0, x1, fl, h, self.holes["back"], -1)
        self._planks(False, x0, y0, y1, fl, h, self.holes["xn"], -1)
        self._planks(False, x1, y0, y1, fl, h, self.holes["xp"], 1)
        if gables:
            span = lambda z: (self.yc - hd * (1 - (z - h) / self.rh), self.yc + hd * (1 - (z - h) / self.rh))
            for x, out in ((x0, -1), (x1, 1)):
                self._planks(False, x, y0, y1, h, self.rz - 0.12, [], out, span=span)
        for x, sx in ((x0, -1), (x1, 1)):
            for y, sy in ((y0, -1), (y1, 1)):
                self.p.add("box", "house_trim", (x + sx * 0.03, y + sy * 0.03, (fl + h) / 2), (0.17, 0.17, h - fl + 0.04))
        for y, sy in ((y0, -1), (y1, 1)):  # frieze under the eaves
            self.p.add("box", "house_trim", (self.xc, y + sy * 0.03, h - 0.06), (x1 - x0 + 0.1, 0.07, 0.26), bevel=-1)
        if stone and fl > 0.05:
            self.p.add("box", "house_stone", (self.xc, self.yc, fl / 2 - 0.02), (x1 - x0 + 0.08, y1 - y0 + 0.08, fl + 0.04))
            for k in range(5):  # a few proud stones on the visible sill
                x = x0 + (k + 0.5) * (x1 - x0) / 5 + self.rnd.uniform(-0.2, 0.2)
                self.p.add("box", "house_stone_d", (x, y0 - 0.05, fl / 2), (self.rnd.uniform(0.3, 0.5), 0.06, fl * 0.6), bevel=-1)

    def roof(self, cut=None):
        """Gable roof: boards down each slope, bargeboards, eave fascia and a ridge cap."""
        rnd, ang, ov = self.rnd, self.ang, self.ov
        xa, xb = self.x0 - ov, self.x1 + ov
        hd = (self.y1 - self.y0) / 2 + ov
        ln = hd / math.cos(ang)
        for sg in (-1, 1):
            x = xa
            while x < xb - 0.05:
                bw = min(rnd.uniform(0.38, 0.52), xb - x)
                if xb - (x + bw) < 0.2:
                    bw = xb - x
                zc = self.rz - math.tan(ang) * hd / 2 + 0.11 + rnd.uniform(-0.012, 0.012)
                m = rnd.choice(("house_roof", "house_roof", "house_roof_d"))
                self.p.add("box", m, (x + bw / 2, self.yc + sg * hd / 2, zc), (bw + 0.01, ln + rnd.uniform(-0.04, 0.04), 0.07),
                           rot=(-sg * ang, 0, rnd.uniform(-0.012, 0.012)), bevel=-1)
                x += bw
            for x in (xa - 0.03, xb + 0.03):
                self.p.add("box", "house_trim", (x, self.yc + sg * hd / 2, self.rz - math.tan(ang) * hd / 2 + 0.06),
                           (0.07, ln + 0.06, 0.22), rot=(-sg * ang, 0, 0), bevel=-1)
            self.p.add("box", "house_trim", (self.xc, self.yc + sg * (hd + 0.02), self.rz - math.tan(ang) * hd + 0.07),
                       (xb - xa + 0.1, 0.06, 0.14), bevel=-1)
        self.p.add("box", "house_roof_d", (self.xc, self.yc, self.rz + 0.15), (xb - xa + 0.12, 0.26, 0.1), bevel=-1)

    def porch(self, xa, xb, yb, posts, gaps=(), zf=None, rails=True, side_rails=(True, True), y_wall=None):
        """Deck at floor height in front of the body (y_wall..yb), posts, rails with step gaps, shed roof."""
        fl, rnd = self.fl, self.rnd
        ya = self.y1 if y_wall is None else y_wall
        zw = self.h - 0.08
        zf = zf if zf is not None else zw - 0.45
        z0 = max(0.0, fl - 0.4)  # skirt under the deck (a beam only when the deck is high)
        self.p.add("box", "wood_dark", ((xa + xb) / 2, (ya + yb) / 2, (z0 + fl - 0.05) / 2), (xb - xa, yb - ya, fl - 0.05 - z0), bevel=-1)
        n = max(2, round((yb - ya) / 0.3))
        for i in range(n):
            y = ya + (i + 0.5) * (yb - ya) / n
            self.p.add("box", rnd.choice(("wood_light", "wood_light", "wood")), ((xa + xb) / 2 + rnd.uniform(-0.02, 0.02), y, fl - 0.02),
                       (xb - xa + rnd.uniform(0.0, 0.06), (yb - ya) / n - 0.02, 0.05), bevel=-1)
        py = yb - 0.1
        for x in posts:
            self.p.add("box", "house_trim", (x, py, (fl + zf) / 2), (0.15, 0.15, zf - fl))
            self.p.add("box", "house_trim", (x, py - 0.2, zf - 0.22), (0.06, 0.06, 0.5), rot=(-0.785, 0, 0), bevel=-1)
        self.p.add("box", "house_trim", ((xa + xb) / 2, py, zf + 0.04), (xb - xa + 0.1, 0.16, 0.16), bevel=-1)
        if rails:
            pts = sorted(posts)
            for a, b in zip(pts, pts[1:]):
                if any(g0 < (a + b) / 2 < g1 for g0, g1 in gaps):
                    continue
                self._rail_x(a + 0.07, b - 0.07, py)
            for x, on in zip((xa + 0.07, xb - 0.07), side_rails):
                if on:
                    self._rail_y(x, ya + 0.05, py - 0.07)
        for g0, g1 in gaps:  # steps down from the deck
            ns = max(1, math.ceil(fl / 0.2) - 1)
            for k in range(1, ns + 1):
                top = fl * (1 - k / (ns + 1))
                self.p.add("box", "wood", ((g0 + g1) / 2, yb + 0.15 + (k - 1) * 0.28, top / 2), (g1 - g0, 0.3, top))
        self.shed(xa - 0.12, xb + 0.12, ya, zw, yb + 0.22, zf - 0.05)

    def _rail_x(self, a, b, y):
        fl = self.fl
        for z in (fl + 0.86, fl + 0.14):
            self.p.add("box", "house_trim", ((a + b) / 2, y, z), (b - a, 0.08 if z > fl + 0.5 else 0.06, 0.08), bevel=-1)
        n = max(1, round((b - a) / 0.3))
        for i in range(1, n):
            self.p.add("box", "house_trim", (a + i * (b - a) / n, y, fl + 0.5), (0.05, 0.05, 0.72), bevel=-1)

    def _rail_y(self, x, a, b):
        fl = self.fl
        for z in (fl + 0.86, fl + 0.14):
            self.p.add("box", "house_trim", (x, (a + b) / 2, z), (0.08, b - a, 0.08), bevel=-1)
        n = max(1, round((b - a) / 0.3))
        for i in range(1, n):
            self.p.add("box", "house_trim", (x, a + i * (b - a) / n, fl + 0.5), (0.05, 0.05, 0.72), bevel=-1)

    def shed(self, xa, xb, yw, zw, yf, zf):
        """Lean-to roof sloping toward +y: boards across x, fascia at the low edge."""
        rnd = self.rnd
        ang = math.atan2(zw - zf, yf - yw)
        ln = math.hypot(yf - yw, zw - zf)
        x = xa
        while x < xb - 0.05:
            bw = min(rnd.uniform(0.36, 0.5), xb - x)
            if xb - (x + bw) < 0.2:
                bw = xb - x
            self.p.add("box", rnd.choice(("house_roof", "house_roof", "house_roof_d")),
                       (x + bw / 2, (yw + yf) / 2, (zw + zf) / 2 + 0.06 + rnd.uniform(-0.01, 0.01)), (bw + 0.01, ln, 0.06),
                       rot=(-ang, 0, rnd.uniform(-0.015, 0.015)), bevel=-1)
            x += bw
        self.p.add("box", "house_trim", ((xa + xb) / 2, yf + 0.02, zf + 0.04), (xb - xa, 0.06, 0.14), bevel=-1)

    def shed_x(self, ya, yb, xw, zw, xo, zo):
        """Lean-to roof sloping toward xo (left or right): boards across y."""
        rnd = self.rnd
        s = 1 if xo > xw else -1
        ang = math.atan2(zw - zo, abs(xo - xw))
        ln = math.hypot(xo - xw, zw - zo)
        y = ya
        while y < yb - 0.05:
            bw = min(rnd.uniform(0.36, 0.5), yb - y)
            if yb - (y + bw) < 0.2:
                bw = yb - y
            self.p.add("box", rnd.choice(("house_roof", "house_roof_d")), ((xw + xo) / 2, y + bw / 2, (zw + zo) / 2 + 0.06),
                       (ln, bw + 0.01, 0.06), rot=(0, s * ang, 0), bevel=-1)
            y += bw
        self.p.add("box", "house_trim", (xo + s * 0.02, (ya + yb) / 2, zo + 0.04), (0.06, yb - ya, 0.14), bevel=-1)

    # ---------------------------------------------------------------- chimneys
    def stone_chimney(self, side, u):
        """Fieldstone chimney against a gable end (side 'xn' or 'xp'), tapering to a flue above the ridge."""
        s = -1 if side == "xn" else 1
        x = (self.x0 if s < 0 else self.x1) + s * 0.26
        top = self.rz + 0.65
        rnd = self.rnd
        z = 0.0
        for i, (dz, w, d) in enumerate(((0.55, 1.05, 0.52), (0.6, 0.98, 0.5), (0.6, 0.94, 0.48), (self.h - 1.75, 0.9, 0.46))):
            self.p.add("box", "house_stone" if i % 2 == 0 else "house_stone_d", (x + rnd.uniform(-0.02, 0.02), u + rnd.uniform(-0.03, 0.03), z + dz / 2),
                       (d, w, dz + 0.02), rot=(0, 0, rnd.uniform(-0.03, 0.03)))
            z += dz
        self.p.add("box", "house_stone", (x, u, z + 0.25), (0.42, 0.7, 0.5), rot=(0, 0, 0.02))
        z += 0.5
        while z < top - 0.05:
            dz = min(0.5, top - z)
            self.p.add("box", rnd.choice(("house_stone", "house_stone_d")), (x + rnd.uniform(-0.02, 0.02), u, z + dz / 2), (0.4, 0.5, dz + 0.02),
                       rot=(0, 0, rnd.uniform(-0.04, 0.04)))
            z += dz
        self.p.add("box", "house_stone_d", (x, u, top + 0.05), (0.5, 0.6, 0.1), bevel=-1)
        for k in range(6):  # proud stones on the face
            self.p.add("box", "house_stone_d", (x + s * 0.24, u + rnd.uniform(-0.35, 0.35), rnd.uniform(0.2, self.h - 0.3)),
                       (0.06, rnd.uniform(0.18, 0.3), rnd.uniform(0.12, 0.2)), bevel=-1)

    def brick_chimney(self, x, y, above=0.6, w=0.55, d=0.5, double=False):
        z0 = self.roof_z(y) - 0.3
        top = max(self.roof_z(y) + 0.9, self.rz + above)
        self.p.add("box", "brick", (x, y, (z0 + top) / 2), (w, d, top - z0), rot=(0, 0, self.rnd.uniform(-0.04, 0.04)))
        self.p.add("box", "charcoal", (x, y, top + 0.06), (w + 0.12, d + 0.12, 0.12), bevel=-1)
        self.p.add("box", "brick", (x, y, top - 0.35), (w + 0.06, d + 0.06, 0.08), bevel=-1)
        for dx in ((-w / 4, w / 4) if double else (0,)):
            self.p.add("box", "charcoal", (x + dx, y, top + 0.18), (0.18, 0.18, 0.16), bevel=-1)

    def stovepipe(self, x, y, above=0.7):
        z0 = self.roof_z(y) - 0.1
        top = self.rz + above
        self.p.add("cyl", "iron", (x, y, (z0 + top) / 2), (0.2, 0.2, top - z0), seg=8)
        self.p.add("cone", "iron", (x, y, top + 0.12), (0.4, 0.4, 0.2), seg=8)
        self.p.add("cyl", "iron", (x, y, z0 + 0.12), (0.3, 0.3, 0.06), seg=8)

    # ---------------------------------------------------------------- finish
    def finish(self, lean=0.007, sag=0.08, mirror=True):
        """Crooks the house a little (lean growing with height, sagging ridge), centres the footprint, builds.
        mirror: the builders place things in Blender x; mirrored, the concept's "left" (seen from the street)
        lands on the viewer's left in game (Godot's viewer facing the front has -x on the right)."""
        rnd = random.Random(self.name + "crook")
        lx, ly = rnd.choice((-1, 1)) * lean, rnd.uniform(-0.5, 0.5) * lean
        hw = (self.x1 - self.x0) / 2 + self.ov
        for v in self.p.bm.verts:
            z = max(0.0, v.co.z)
            v.co.x += lx * z * z * 0.5
            v.co.y += ly * z * z * 0.5
            if z > self.h:
                k = max(0.0, 1.0 - ((v.co.x - self.xc) / hw) ** 2)
                v.co.z -= sag * k * min(1.0, (z - self.h) / self.rh)
        if mirror:
            for v in self.p.bm.verts:
                v.co.x = -v.co.x
            bmesh.ops.reverse_faces(self.p.bm, faces=list(self.p.bm.faces))
        xs = [v.co.x for v in self.p.bm.verts]
        ys = [v.co.y for v in self.p.bm.verts]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        for v in self.p.bm.verts:
            v.co.x -= cx
            v.co.y -= cy
        print("FOOTPRINT %s %.2f x %.2f, door offset x %.2f" % (self.name, max(xs) - min(xs), max(ys) - min(ys), -cx))
        self.p.build()


# ==================================================================== the six houses
@asset(family="town", budget=4000)
def house_pioneer():
    """1 Pioneer cabin: one room, small porch with rails, stone chimney on the -x gable, barrel."""
    H = House("house_pioneer", -2.0, 2.0, -2.15, 0.75, 0.3, 2.55, 1.2)
    H.door("front", 0.15)
    H.window("front", -1.2)
    H.window("front", 1.35, 0.7, 0.8)
    H.window("xp", -0.7, 0.7, 0.8)
    H.window("back", 0.8, 0.7, 0.8)
    H.walls()
    H.roof()
    H.porch(-2.0, 2.0, 1.95, (-1.93, -0.45, 0.75, 1.93), gaps=((-0.45, 0.75),))
    H.stone_chimney("xn", -0.75)
    _barrel(H.p, 1.5, 1.45, H.fl - 0.02)
    _log(H.p, (-1.3, 1.45, H.fl + 0.12), 0.9, 0.11, axis="x", both=True)
    _log(H.p, (-1.3, 1.25, H.fl + 0.12), 0.9, 0.11, axis="x", both=True)
    H.finish()


@asset(family="town", budget=4000)
def house_family():
    """2 Family house: red, covered porch across the front, front gable with an attic window, brick chimney."""
    H = House("house_family", -2.6, 2.6, -2.2, 0.95, 0.35, 2.8, 1.3, ov=0.28)
    H.door("front", 0.1)
    H.window("front", -1.6, shutters=True)
    H.window("front", 1.7, shutters=True)
    H.window("xn", -0.6)
    H.window("xp", -0.6)
    H.window("back", -1.2)
    H.window("back", 1.2)
    H.walls()
    H.roof()
    H.dormer(-1.3, 2.2, 1.0)
    H.porch(-2.6, 2.6, 2.1, (-2.53, -0.5, 0.7, 2.53), gaps=((-0.5, 0.7),))
    H.brick_chimney(1.7, H.yc - 0.55)
    _barrel(H.p, -2.1, 1.65, H.fl - 0.02)
    for dx in (-0.4, 0.4):  # porch bench
        H.p.add("box", "wood", (1.6 + dx, 1.25, H.fl + 0.2), (0.07, 0.3, 0.4), bevel=-1)
    H.p.add("box", "wood_light", (1.6, 1.25, H.fl + 0.42), (1.0, 0.34, 0.06), bevel=-1)
    H.finish()


@asset(family="town", budget=4000)
def house_baywindow():
    """3 Bay-window house: larger, ochre, bow window under a front gable, porch on the +x half."""
    H = House("house_baywindow", -2.5, 2.5, -2.05, 1.15, 0.35, 2.85, 1.5, ov=0.28)
    H.bay(-1.15)
    H.door("front", 0.62)
    H.window("front", 1.8)
    H.window("xn", -0.5, shutters=True)
    H.window("xp", -0.5)
    H.window("back", -1.2)
    H.window("back", 1.2)
    H.walls()
    H.roof()
    H.dormer(-1.15, 2.1, 1.05)
    H.porch(-0.02, 2.5, 2.2, (0.05, 1.15, 2.43), gaps=((0.05, 1.15),), side_rails=(False, True))
    H.brick_chimney(-1.95, H.yc - 0.6)
    H.finish()


@asset(family="town", budget=4000)
def house_duplex():
    """4 Duplex: two units under one long roof, olive, two doors, porch split by a screen, shared chimney."""
    H = House("house_duplex", -2.6, 2.6, -2.15, 0.95, 0.35, 2.75, 1.25, ov=0.26)
    for s in (-1, 1):
        H.door("front", s * 0.72)
        H.window("front", s * 1.85, 0.8, 0.85)
        H.window("back", s * 1.4, 0.7, 0.8)
    H.window("xn", -0.6)
    H.window("xp", -0.6)
    H.walls()
    H.roof()
    H.porch(-2.6, 2.6, 2.08, (-2.53, -1.18, 0.0, 1.18, 2.53), gaps=((-1.18, 0.0), (0.0, 1.18)))
    # the porch is split: a privacy screen between the units, and short rails beside each step
    H.p.add("box", "house_wall", (0.0, 1.5, H.fl + 0.6), (0.06, 1.05, 1.2), bevel=-1)
    H.p.add("box", "house_trim", (0.0, 1.5, H.fl + 1.24), (0.1, 1.1, 0.08), bevel=-1)
    H.brick_chimney(0.0, H.yc, w=0.7, d=0.45, double=True)
    H.finish()


@asset(family="town", budget=4000)
def house_rancher():
    """5 Rancher's house: sturdy dark planks, porch, lean-to woodshed on -x, big stone chimney on +x, wagon wheel."""
    H = House("house_rancher", -1.55, 2.3, -2.15, 0.95, 0.4, 2.85, 1.3, ov=0.28)
    H.door("front", 0.35)
    H.window("front", -0.85, 0.75, 0.9, shutters=True)
    H.window("front", 1.55, 0.75, 0.9, shutters=True)
    H.window("xn", -0.4, 0.55, 0.55, zc=H.fl + 1.6)
    H.window("back", 0.4)
    H.walls()
    H.roof()
    H.porch(-1.55, 2.3, 2.02, (-1.48, -0.2, 0.9, 2.23), gaps=((-0.2, 0.9),))
    H.stone_chimney("xp", -0.6)
    # lean-to on -x: two posts, a back board wall, a shed roof, split logs and a crate under it
    xo = -2.88
    for y in (-1.95, 0.75):
        H.p.add("box", "house_trim", (xo + 0.12, y, 1.0), (0.16, 0.16, 2.0))
    for z in (0.35, 0.75, 1.15, 1.55):
        H.p.add("box", "wood", ((xo + H.x0) / 2 + 0.05, -2.02, z), (H.x0 - xo - 0.1, 0.05, 0.38), bevel=-1)
    H.shed_x(-2.25, 0.95, H.x0, H.h - 0.15, xo, 2.0)
    for row, n in enumerate((4, 3, 2)):
        for i in range(n):
            _log(H.p, (xo + 0.5 + i * 0.25 + row * 0.12, -1.15, 0.12 + row * 0.21), 1.4, 0.11)
    H.p.add("box", "wood_light", (xo + 0.6, 0.25, 0.3), (0.55, 0.55, 0.6), rot=(0, 0, 0.2))
    _wheel(H.p, 2.45, 1.55, 0.55, 0.48, plane="x")
    _barrel(H.p, -1.05, 1.55, H.fl - 0.02)
    H.finish()


@asset(family="town", budget=4000)
def house_stilts():
    """6 Stilt house: small cabin raised on braced piles, covered deck, stair down the -x side, barrels underneath."""
    fl = 1.7
    H = House("house_stilts", -1.1, 2.45, -2.15, 0.55, fl, fl + 2.25, 1.1, ov=0.28)
    H.door("front", 0.25)
    H.window("front", 1.55, 0.7, 0.8)
    H.window("xn", -0.8, 0.6, 0.7)
    H.window("xp", -0.8, 0.6, 0.7)
    H.window("back", 0.6, 0.7, 0.8)
    H.walls(stone=False)
    H.roof()
    yb = 1.62
    H.p.add("box", "wood_dark", (H.xc, H.yc, fl - 0.1), (H.x1 - H.x0 + 0.1, H.y1 - H.y0 + 0.1, 0.2), bevel=-1)  # floor
    H.porch(H.x0, H.x1, yb, (H.x0 + 0.07, H.xc, H.x1 - 0.07), side_rails=(False, True))
    H.p.add("box", "wood_dark", (H.xc, (H.y1 + yb) / 2, fl - 0.2), (H.x1 - H.x0, yb - H.y1, 0.2), bevel=-1)  # deck beam
    # piles with feet and cross braces
    rnd = H.rnd
    px = (H.x0 + 0.05, H.xc, H.x1 - 0.05)
    py = (H.y0 + 0.05, H.y1 - 0.05, yb - 0.1)
    for x in px:
        for y in py:
            H.p.add("box", "wood", (x, y, fl / 2 - 0.1), (0.18, 0.18, fl - 0.2), rot=(rnd.uniform(-0.03, 0.03), rnd.uniform(-0.03, 0.03), 0))
            H.p.add("box", "house_stone", (x, y, 0.06), (0.34, 0.34, 0.12), bevel=-1)
    d = math.hypot(px[1] - px[0], fl - 0.4)
    for y in (py[0], py[2]):  # X braces under the front deck and the back wall
        for a, b in zip(px, px[1:]):
            for s in (-1, 1):
                H.p.add("box", "wood_dark", ((a + b) / 2, y, fl / 2 - 0.1), (d, 0.06, 0.1), rot=(0, s * math.atan2(fl - 0.4, b - a), 0), bevel=-1)
    dy = math.hypot(py[1] - py[0], fl - 0.4)
    for x in (px[0], px[2]):  # one brace down each side
        H.p.add("box", "wood_dark", (x, (py[0] + py[1]) / 2, fl / 2 - 0.1), (0.06, dy, 0.1),
                rot=(math.atan2(fl - 0.4, py[1] - py[0]), 0, 0), bevel=-1)
    # stair down the -x side of the deck
    yc_s, sw = (H.y1 + yb) / 2 + 0.02, 0.85
    n = 8
    x_top, x_bot = H.x0, -2.88
    run = (x_top - x_bot) / (n + 1)
    for k in range(1, n + 1):
        H.p.add("box", "wood_light", (x_top - k * run + run / 2, yc_s, fl - k * fl / (n + 1)), (run + 0.06, sw, 0.05), bevel=-1)
    sang = math.atan2(fl, x_top - x_bot)
    sl = math.hypot(fl, x_top - x_bot)
    for s in (-1, 1):
        H.p.add("box", "wood_dark", ((x_top + x_bot) / 2, yc_s + s * (sw / 2 + 0.03), fl / 2 - 0.05), (sl, 0.06, 0.2), rot=(0, -sang, 0), bevel=-1)
    yr = yc_s + sw / 2 + 0.08
    H.p.add("box", "house_trim", (x_bot + 0.1, yr, 0.45), (0.1, 0.1, 0.9))
    H.p.add("box", "house_trim", ((x_top + x_bot) / 2 + 0.05, yr, fl / 2 + 0.85), (sl, 0.07, 0.08), rot=(0, -sang, 0), bevel=-1)
    _barrel(H.p, 0.2, -1.2)
    _barrel(H.p, 0.75, -0.9, r=0.22, h=0.55)
    H.p.add("box", "wood_light", (1.7, -1.4, 0.3), (0.6, 0.6, 0.6), rot=(0, 0, 0.35))
    H.finish(lean=0.005)


# ==================================================================== accessories
@asset(family="town", budget=1500)
def house_outhouse():
    """Outhouse 1.1 x 1.1 m, board-and-batten walls, crescent moon on the door, shed roof sloping back."""
    p = Part("house_outhouse")
    rnd = random.Random("outhouse")
    w, zf, zb = 1.1, 2.15, 1.95
    for i in range(4):  # vertical boards: front (door gap) and back, then the two sides following the roof slope
        u = -w / 2 + (i + 0.5) * w / 4
        if abs(u) > 0.3:
            p.add("box", rnd.choice(("wood_pale", "wood_pale", "wood_light")), (u, w / 2, zf / 2), (w / 4 - 0.01, 0.05, zf), bevel=-1)
        p.add("box", rnd.choice(("wood_pale", "wood_pale", "wood_light")), (u, -w / 2, zb / 2), (w / 4 - 0.01, 0.05, zb), bevel=-1)
        hh = zb + (zf - zb) * (u + w / 2) / w
        for x in (-w / 2, w / 2):
            p.add("box", rnd.choice(("wood_pale", "wood_pale", "wood_light")), (x, u, hh / 2), (0.05, w / 4 - 0.01, hh), bevel=-1)
    for y in (w / 2 + 0.03, -w / 2 - 0.03):
        for z in (0.3, 1.7):
            p.add("box", "wood", (0, y, z), (w + 0.04, 0.04, 0.1), bevel=-1)
    # door with Z brace and crescent moon
    p.add("box", "wood_light", (0, w / 2 + 0.01, 0.95), (0.58, 0.05, 1.85), bevel=-1)
    for z in (0.35, 1.55):
        p.add("box", "wood", (0, w / 2 + 0.05, z), (0.56, 0.04, 0.1), bevel=-1)
    p.add("box", "wood", (0, w / 2 + 0.05, 0.95), (0.06, 0.04, 1.3), rot=(0, 0.35, 0), bevel=-1)
    for k in range(5):
        a = math.pi * (0.25 + 0.5 * k / 4) + math.pi / 2
        p.add("box", "charcoal", (0.05 * math.cos(a) + 0.02, w / 2 + 0.05, 1.68 + 0.1 * math.sin(a)), (0.05, 0.02, 0.06),
              rot=(0, -a, 0), bevel=-1)
    p.add("box", "iron", (0.22, w / 2 + 0.06, 0.95), (0.05, 0.04, 0.05), bevel=-1)
    ang = math.atan2(zf - zb, w)
    p.add("box", "wood_dark", (0, 0.05, (zf + zb) / 2 + 0.05), (w + 0.3, w + 0.45, 0.07), rot=(ang, 0, 0))
    p.add("box", "wood_dark", (0, 0, 0.04), (w + 0.12, w + 0.12, 0.08), bevel=-1)
    p.build()


@asset(family="town", budget=1500)
def house_woodshed():
    """Open woodshed 2.4 x 1.3 m: four posts, back boards, shed roof, split logs stacked inside."""
    p = Part("house_woodshed")
    rnd = random.Random("woodshed")
    w, d, zf, zb = 2.4, 1.3, 1.9, 1.6
    for x in (-w / 2 + 0.08, w / 2 - 0.08):
        for y, z in ((d / 2 - 0.08, zf), (-d / 2 + 0.08, zb)):
            p.add("box", "wood", (x, y, z / 2), (0.13, 0.13, z), rot=(rnd.uniform(-0.03, 0.03), 0, 0))
    for z in (0.3, 0.65, 1.0, 1.35):
        p.add("box", rnd.choice(("wood_pale", "wood_light")), (0, -d / 2 + 0.03, z), (w - 0.1, 0.04, 0.32), rot=(0, rnd.uniform(-0.02, 0.02), 0), bevel=-1)
    for x in (-w / 2 + 0.03, w / 2 - 0.03):
        for z in (0.4, 0.9):
            p.add("box", "wood_pale", (x, 0, z), (0.04, d - 0.1, 0.25), bevel=-1)
    ang = math.atan2(zf - zb, d)
    ln = math.hypot(d + 0.4, zf - zb)
    x = -w / 2 - 0.15
    while x < w / 2 + 0.1:
        bw = 0.4
        p.add("box", rnd.choice(("wood_dark", "wood")), (x + bw / 2, 0, (zf + zb) / 2 + 0.06), (bw - 0.02, ln, 0.05), rot=(ang, 0, rnd.uniform(-0.02, 0.02)), bevel=-1)
        x += bw
    for row, n in enumerate((7, 6, 6, 5)):
        for i in range(n):
            _log(p, (-w / 2 + 0.3 + i * 0.29 + (row % 2) * 0.14, 0.0, 0.12 + row * 0.21), d - 0.35, 0.115)
    p.build()


@asset(family="town", budget=1500)
def house_laundry():
    """Laundry line 3 m: two T posts, a sagging line, sheets, shirt and trousers, a basket."""
    p = Part("house_laundry")
    for x in (-1.5, 1.5):
        p.add("box", "wood", (x, 0, 0.95), (0.1, 0.1, 1.9), rot=(0, x * 0.012, 0))
        p.add("box", "wood", (x, 0, 1.85), (0.08, 0.6, 0.08), bevel=-1)
    for y in (-0.22, 0.22):
        pts = [(-1.5, 1.85), (-0.5, 1.75), (0.5, 1.75), (1.5, 1.85)]
        for (a, za), (b, zb) in zip(pts, pts[1:]):
            p.add("box", "cream", ((a + b) / 2, y, (za + zb) / 2), (math.hypot(b - a, zb - za), 0.015, 0.015),
                  rot=(0, -math.atan2(zb - za, b - a), 0), bevel=-1)
    items = [(-1.05, 0.22, "white", 0.7, 0.85, 0.05), (-0.25, 0.22, "cloth_red", 0.55, 0.6, -0.06),
             (0.55, 0.22, "house_cloth_blue", 0.6, 0.7, 0.04), (1.1, 0.22, "white", 0.4, 0.45, 0.0),
             (-0.6, -0.22, "cream", 0.9, 0.95, -0.03), (0.6, -0.22, "ochre", 0.45, 0.5, 0.08)]
    for x, y, m, cw, ch, tilt in items:
        p.add("box", m, (x, y, 1.77 - ch / 2), (cw, 0.03, ch), rot=(0, tilt, 0), bevel=-1)
        p.add("box", "wood_light", (x - cw / 2 + 0.06, y, 1.78), (0.03, 0.05, 0.08), bevel=-1)
        p.add("box", "wood_light", (x + cw / 2 - 0.06, y, 1.78), (0.03, 0.05, 0.08), bevel=-1)
    for s in (-1, 1):  # trousers
        p.add("box", "pants", (1.15 + s * 0.11, -0.22, 1.36), (0.17, 0.03, 0.72), rot=(0, s * 0.06, 0), bevel=-1)
    p.add("box", "pants", (1.15, -0.22, 1.68), (0.38, 0.03, 0.16), bevel=-1)
    p.add("lathe", "dry", (-0.9, -0.7, 0), profile=[(0.22, 0), (0.3, 0.3)], seg=8)
    p.add("box", "white", (-0.9, -0.7, 0.3), (0.4, 0.3, 0.08), rot=(0.1, 0, 0.3), bevel=-1)
    p.build()


@asset(family="town", budget=1500)
def house_gate():
    """Yard gate leaf 1.2 x 1.1 m, hinged at the origin and running along +x: stiles, rails, X brace."""
    p = Part("house_gate")
    w, h = 1.2, 1.1
    for x in (0.05, w - 0.05):
        p.add("box", "wood_dark", (x, 0, h / 2 + 0.08), (0.09, 0.08, h))
    for z in (0.25, 0.65, 1.05):
        p.add("box", "wood", (w / 2, 0, z), (w - 0.06, 0.06, 0.11), bevel=-1)
    a = math.atan2(0.8, w - 0.15)
    for s in (-1, 1):
        p.add("box", "wood_light", (w / 2, 0.04, 0.65), (math.hypot(w - 0.15, 0.8), 0.04, 0.09), rot=(0, s * a, 0), bevel=-1)
    for z in (0.3, 1.0):
        p.add("box", "iron", (0.02, 0, z), (0.16, 0.1, 0.05), bevel=-1)
    p.add("box", "iron", (w - 0.03, 0.06, 0.75), (0.1, 0.03, 0.06), bevel=-1)
    p.build()


@asset(family="town", budget=1500)
def house_logpile():
    """Log pile 1.6 m (rows of 4-3-2) with a chopping block and an axe stuck in it."""
    p = Part("house_logpile")
    rnd = random.Random("logpile")
    r = 0.13
    for row, n in enumerate((4, 3, 2)):
        for i in range(n):
            x = -0.45 + (i + row * 0.5) * 2 * r * 1.05
            _log(p, (x, rnd.uniform(-0.06, 0.06), r + row * r * 1.75), 1.6 + rnd.uniform(-0.15, 0.1), r, both=True)
    for y in (-0.55, 0.55):
        for x in (-0.68, 0.48):
            p.add("box", "wood_dark", (x, y, 0.3), (0.08, 0.08, 0.6))
    p.add("cyl", "wood", (0.95, 0.35, 0.22), (0.5, 0.5, 0.44), seg=8)
    p.add("cyl", "wood_pale", (0.95, 0.35, 0.445), (0.44, 0.44, 0.02), seg=8)
    p.add("box", "wood_light", (0.95, 0.42, 0.75), (0.05, 0.05, 0.7), rot=(-0.5, 0, 0), bevel=-1)
    p.add("box", "iron", (0.95, 0.3, 0.5), (0.05, 0.2, 0.12), rot=(-0.5, 0, 0), bevel=-1)
    for k in range(3):  # split chips
        p.add("box", "wood_pale", (0.7 + k * 0.2, 0.75 - k * 0.1, 0.03), (0.14, 0.06, 0.05), rot=(0, 0, k * 1.1), bevel=-1)
    p.build()


@asset(family="town", budget=1500)
def house_pergola():
    """Pergola 2.4 x 2.0 m: four posts with braces, two beams along x, rafters and a few shade boards."""
    p = Part("house_pergola")
    rnd = random.Random("pergola")
    w, d, h = 2.4, 2.0, 2.3
    for x in (-w / 2 + 0.1, w / 2 - 0.1):
        for y in (-d / 2 + 0.1, d / 2 - 0.1):
            p.add("box", "wood", (x, y, h / 2), (0.14, 0.14, h), rot=(rnd.uniform(-0.02, 0.02), rnd.uniform(-0.02, 0.02), 0))
            for s in (-1, 1):
                if abs(x + s * 0.3) < w / 2:
                    p.add("box", "wood_dark", (x + s * 0.2, y, h - 0.25), (0.06, 0.06, 0.5), rot=(0, s * 0.785, 0), bevel=-1)
        p.add("box", "wood_dark", (x, 0, h + 0.08), (0.12, d + 0.4, 0.18), bevel=-1)
    for i in range(7):
        y = -d / 2 - 0.1 + i * (d + 0.2) / 6
        p.add("box", "wood_light", (0, y, h + 0.24), (w + 0.5, 0.08, 0.14), rot=(0, rnd.uniform(-0.02, 0.02), 0), bevel=-1)
    for i in range(4):
        p.add("box", "wood_pale", (-0.6 + i * 0.4 + rnd.uniform(-0.05, 0.05), 0, h + 0.34), (0.3, d + 0.3, 0.04), bevel=-1)
    p.build()
