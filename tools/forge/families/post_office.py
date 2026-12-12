"""Post office (owner's concept sheet "POST OFFICE", 2026-12-12), on the north-row post office lot.

Red plank office under a shed roof falling to the back, a stepped false front crowned by an arch with
an envelope and its wax seal between two scrolls, the big POST OFFICE board (Label3D key
SIGN_POST_OFFICE), a plank porch roof on braced posts, a big twelve-pane window showing parcels left
of the double doors, a red MAIL box, the hanging TELEGRAPH board (both lettered in Godot from the
JSON "labels"), two wall lanterns and a post lantern, a bench, crates, mail sacks, notices and a brick
chimney. Finished with the town style pass. Writes assets/models/town_post_office2.json. Also builds
the office props (post_telegraph, post_mail_sack).
Front = Blender +Y (Godot -Z); from the street the viewer's left is +x. Origin: ground, body centre.
"""
import json, math, os, random, sys
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402

PALETTE.update({
    "po_red": "8E3A28", "po_red_d": "78301F", "po_red_l": "A04532",
    "po_trim": "B9895A", "po_trim_d": "7A5234", "po_deck": "9A6A44",
    "po_roof": "6A4A36", "po_roof_l": "7A5640", "po_sign": "E2CFA4", "po_stone": "8C8478",
    "po_mail": "B23A2A", "po_mail_d": "8E2C20", "po_sack": "D9BC8C", "po_seal": "A8322A",
})
REDS = ["po_red", "po_red", "po_red_d", "po_red_l"]

W, HW = 8.0, 4.0
YF, YB = 1.2, -4.1           # front and back wall outer faces
FL = 0.4                     # floor and porch deck
EAVE_F, EAVE_B = 3.85, 3.3   # shed roof falls to the back
YP = 3.2                     # porch deck front edge
DOOR = (-2.25, -0.75, 2.75)  # x0, x1, top: double doors right of the big window
# (side, along, z centre, width, height, (cols, rows))
WINDOWS = [("front", 1.0, 1.75, 1.9, 1.5, (4, 3)),
           ("left", -0.6, 1.9, 0.9, 1.0, (2, 2)), ("right", -0.6, 1.9, 0.9, 1.0, (2, 2)),
           ("back", 2.3, 2.0, 0.9, 0.9, (2, 2)), ("back", -2.3, 2.0, 0.9, 0.9, (2, 2))]
SHOULDER, CENTRE = 4.6, 5.35         # false front: outer shoulders, central panel top
CENTRE_HW = 2.9                      # central panel half width
ARCH = (2.4, 1.05)                   # arch half width, height (above CENTRE)
SIGN = (0.0, 4.82, 5.15, 1.05)        # x, z centre, width, height
TELEGRAPH = (-3.0, 2.2, 0.98, 0.72)  # x, z centre, width, height of the hanging board
MAILBOX = (2.85, YF + 0.42)          # x, y
CHIMNEY = (3.2, -2.0)                # x, y (over Interiors._post_office's stove)


def g(v):
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h, _ in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, span=None, top=None):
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
    m = rnd.choice(REDS)
    if along_x:
        p.add("box", m, ((a + b) / 2, c, z + h / 2), (b - a, d, h - 0.014), bevel=-1)
    else:
        p.add("box", m, (c, (a + b) / 2, z + h / 2), (d, b - a, h - 0.014), bevel=-1)


def _frame(p, side, a, zc, w, h, panes):
    if side in ("front", "back"):
        y = YF + 0.03 if side == "front" else YB - 0.03
        put = lambda u, z, sx, sz, d=0.07, m="po_trim": p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        x = (HW + 0.03) * (1 if side == "left" else -1)
        put = lambda u, z, sx, sz, d=0.07, m="po_trim": p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.09, w + 0.36, 0.18)
    put(0, zc - h / 2 - 0.05, w + 0.4, 0.1, 0.18, "po_trim_d")   # sill
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.22)
    cols, rows = panes
    for i in range(1, cols):
        put(-w / 2 + w * i / cols, zc, 0.045, h, 0.05, "po_trim_d")
    for j in range(1, rows):
        put(0, zc - h / 2 + h * j / rows, w, 0.045, 0.05, "po_trim_d")


def _lantern(p, x, y, z, bracket=0.0):
    """Lantern; with a bracket it hangs from an iron arm reaching back (-y) to the wall or post."""
    if bracket:
        p.add("box", "iron", (x, y - bracket / 2, z + 0.42), (0.04, bracket, 0.04), bevel=-1)
        p.add("box", "iron", (x, y, z + 0.36), (0.02, 0.02, 0.12), bevel=-1)
        p.add("box", "wood_dark", (x, y - bracket, z + 0.3), (0.12, 0.04, 0.34), bevel=-1)
    p.add("box", "iron", (x, y, z + 0.2), (0.22, 0.22, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.15, 0.15, 0.26), bevel=-1)
    for dx in (-0.085, 0.085):
        for dy in (-0.085, 0.085):
            p.add("box", "iron", (x + dx, y + dy, z), (0.025, 0.025, 0.28), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.26, 0.26, 0.16), seg=4, rot=(0, 0, 0.785))
    p.add("box", "iron", (x, y, z - 0.15), (0.12, 0.12, 0.05), bevel=-1)


def _crate(p, x, y, z, s, rot=0.0):
    p.add("box", "wood_light", (x, y, z + s / 2), (s, s, s), rot=(0, 0, rot))
    p.add("box", "wood_dark", (x, y, z + s / 2), (s + 0.02, s * 0.18, s + 0.02), rot=(0, 0, rot), bevel=-1)
    p.add("box", "wood_dark", (x, y, z + s / 2), (s * 0.18, s + 0.02, s + 0.02), rot=(0, 0, rot), bevel=-1)


def _sack(p, x, y, z, s=1.0, rot=0.0, print_mark=True):
    """Lumpy canvas mail sack, tied at the neck, an envelope printed on its front (+Y)."""
    c, sn = math.cos(rot), math.sin(rot)
    loc = lambda dx, dy, dz: (x + dx * c - dy * sn, y + dx * sn + dy * c, z + dz)
    def lump(v):  # lumpy canvas, flat where it sits
        k = 1.0 + 0.07 * math.sin(v.x * 23 + v.z * 17) + 0.05 * math.cos(v.y * 19)
        v.x, v.y, v.z = x + (v.x - x) * k, y + (v.y - y) * k, max(v.z, z + 0.01)
        return v
    p.add("sphere", "po_sack", loc(0, 0, 0.3 * s), (0.56 * s, 0.46 * s, 0.6 * s), rot=(0, 0, rot), sub=1, deform=lump)
    p.add("cone", "po_sack", loc(0, 0, 0.62 * s), (0.3 * s, 0.26 * s, 0.16 * s), seg=6, rot=(0, 0, rot))
    p.add("cyl", "leather", loc(0, 0, 0.66 * s), (0.12 * s, 0.11 * s, 0.05 * s), seg=6, rot=(0, 0, rot))
    p.add("cone", "po_sack", loc(0, 0, 0.75 * s), (0.2 * s, 0.17 * s, 0.14 * s), seg=6, rot=(math.pi, 0, rot))
    if print_mark:
        p.add("box", "cream", loc(0, 0.19 * s, 0.3 * s), (0.22 * s, 0.02, 0.15 * s), rot=(0, 0, rot), bevel=-1)
        for sg in (-1, 1):
            p.add("box", "charcoal", loc(sg * 0.055 * s, 0.2 * s, 0.33 * s), (0.13 * s, 0.01, 0.012), rot=(0, sg * 0.55, rot), bevel=-1)


def _bench(p, x, y, z, length=1.7):
    p.add("box", "wood_light", (x, y, z + 0.44), (length, 0.42, 0.07))
    for dz in (0.62, 0.84):
        p.add("box", "wood", (x, y - 0.19, z + dz), (length, 0.05, 0.14), bevel=-1)
    for dx in (-length / 2 + 0.15, length / 2 - 0.15):
        p.add("box", "wood_dark", (x + dx, y, z + 0.22), (0.07, 0.38, 0.44), bevel=-1)
        p.add("box", "wood_dark", (x + dx, y - 0.2, z + 0.5), (0.07, 0.05, 1.0), bevel=-1)


def _scroll(p, x, y, z, r, flip):
    """Flat C-scroll ornament: an open ring of small boards curling into a smaller one."""
    for ring, (rr, cx, start) in enumerate(((r, 0.0, 0.6), (r * 0.45, flip * r * 0.55, 3.4))):
        n = 9 if ring == 0 else 6
        for k in range(n):
            a = start + k * (2 * math.pi * 0.8) / n * flip
            px, pz = x + cx + rr * math.cos(a), z + rr * math.sin(a)
            p.add("box", "po_trim_d", (px, y, pz), (rr * 0.75, 0.05, 0.05), rot=(0, -a - math.pi / 2, 0), bevel=-1)
    p.add("box", "po_trim_d", (x - flip * r * 0.9, y, z - r * 0.85), (r * 1.2, 0.05, 0.05), rot=(0, flip * 0.25, 0), bevel=-1)


def _arch_profile(hw, h, base, n=14):
    pts = [(hw, base)]
    for i in range(1, n):
        a = math.pi * i / n
        pts.append((hw * math.cos(a), base + h * math.sin(a)))
    pts.append((-hw, base))
    return pts


@asset(family="town", budget=11000)
def town_post_office2():
    rnd = random.Random(1869)
    p = Part("town_post_office2")
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)  # floor
    p.add("box", "po_stone", (0, (YF + YB) / 2, 0.1), (W + 0.3, YF - YB + 0.3, 0.2))        # footing
    slope = lambda y: EAVE_B + (EAVE_F - EAVE_B) * (y - YB) / (YF - YB)
    # false front: shoulders, central panel, arch with the envelope between two scrolls
    span = lambda z: (-HW, HW) if z < SHOULDER else (-CENTRE_HW, CENTRE_HW) if z < CENTRE else (0, 0)
    _planks(p, rnd, True, YF, -HW, HW, FL - 0.3, CENTRE, _holes("front"), 1, span=span)
    for half, top in ((HW, SHOULDER), (CENTRE_HW, CENTRE)):
        p.add("box", "po_trim", (0, YF - 0.02, top + 0.06), (2 * half + 0.24, 0.3, 0.12), bevel=-1)
        for sg in (-1, 1):
            p.add("box", "po_trim", (sg * (half + 0.04), YF - 0.02, top - 0.4), (0.14, 0.2, 0.8), bevel=-1)
    ahw, ah = ARCH
    p.add("prism", "po_trim", (0, YF - 0.04, 0), (1, 0.26, 1), profile=_arch_profile(ahw + 0.2, ah + 0.18, CENTRE + 0.1))
    p.add("prism", "po_red", (0, YF - 0.02, 0), (1, 0.3, 1), profile=_arch_profile(ahw, ah, CENTRE + 0.1))
    for zz in (CENTRE + 0.38, CENTRE + 0.64, CENTRE + 0.88):  # plank seams across the arch
        hx = ahw * math.sqrt(max(0.0, 1 - ((zz - CENTRE - 0.1) / ah) ** 2)) - 0.08
        p.add("box", "po_red_d", (0, YF + 0.135, zz), (2 * hx, 0.02, 0.025), bevel=-1)
    ez = CENTRE + 0.52
    p.add("box", "paper", (0, YF + 0.17, ez), (0.92, 0.06, 0.58), bevel=-1)  # envelope
    p.add("prism", "cream", (0, YF + 0.21, 0), (1, 0.03, 1), profile=[(-0.44, ez + 0.27), (0.0, ez - 0.06), (0.44, ez + 0.27)])
    for sg in (-1, 1):
        p.add("box", "po_trim_d", (sg * 0.23, YF + 0.21, ez - 0.16), (0.5, 0.02, 0.02), rot=(0, sg * 0.62, 0), bevel=-1)
    p.add("cyl", "po_seal", (0, YF + 0.24, ez - 0.04), (0.24, 0.24, 0.05), seg=10, rot=(math.pi / 2, 0, 0))
    p.add("cyl", "po_mail_d", (0, YF + 0.27, ez - 0.04), (0.13, 0.13, 0.02), seg=8, rot=(math.pi / 2, 0, 0))
    for sg in (-1, 1):
        _scroll(p, sg * 1.3, YF + 0.16, CENTRE + 0.44, 0.25, sg)
    # side and back walls under the shed roof
    _planks(p, rnd, True, YB, -HW, HW, FL - 0.3, EAVE_B, _holes("back"), -1)
    for sg, side in ((1, "left"), (-1, "right")):
        _planks(p, rnd, False, sg * HW, YB, YF, FL - 0.3, EAVE_F, _holes(side), sg, top=slope)
    for x in (-HW - 0.04, HW + 0.04):
        for y in (YF + 0.04, YB - 0.04):
            top = SHOULDER if y > 0 else slope(y)
            p.add("box", "po_trim", (x, y, (FL - 0.3 + top) / 2), (0.18, 0.18, top - FL + 0.3))
    p.add("box", "po_trim_d", (0, YB - 0.05, EAVE_B), (W + 0.2, 0.14, 0.16), bevel=-1)
    # shed roof: boards running front to back, fascia at the back and sides
    ang = math.atan2(EAVE_F - EAVE_B, YF - YB)
    length = math.hypot(YF - YB + 0.55, EAVE_F - EAVE_B)
    ym = (YF + YB - 0.55) / 2
    x = -HW - 0.3
    while x < HW + 0.3 - 0.05:
        bw = min(rnd.uniform(0.36, 0.46), HW + 0.3 - x)
        p.add("box", rnd.choice(["po_roof", "po_roof", "po_roof_l"]), (x + bw / 2, ym, slope(ym) + 0.1 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, length, 0.08), rot=(ang, 0, 0), bevel=-1)
        x += bw
    for sg in (-1, 1):
        p.add("box", "po_trim_d", (sg * (HW + 0.3), ym, slope(ym) + 0.03), (0.07, length, 0.2), rot=(ang, 0, 0), bevel=-1)
    p.add("box", "po_trim_d", (0, YB - 0.56, EAVE_B - 0.04), (W + 0.66, 0.07, 0.2), bevel=-1)
    # brick chimney (stove below it inside), stepped cap
    cx, cy = CHIMNEY
    base, ctop = slope(cy) - 0.3, 6.5
    p.add("box", "brick", (cx, cy, (base + ctop) / 2), (0.62, 0.62, ctop - base))
    for k, zz in enumerate(range(int((ctop - slope(cy)) / 0.26))):  # brick courses: offset bands
        z = slope(cy) + 0.2 + zz * 0.26
        p.add("box", "po_red_d" if k % 2 else "brick", (cx, cy, z), (0.65, 0.65, 0.06), bevel=-1)
    p.add("box", "po_red_d", (cx, cy, ctop + 0.06), (0.78, 0.78, 0.12), bevel=-1)
    p.add("box", "brick", (cx, cy, ctop + 0.2), (0.66, 0.66, 0.16), bevel=-1)
    p.add("box", "charcoal", (cx, cy, ctop + 0.27), (0.4, 0.4, 0.04), bevel=-1)
    # sign board on the central panel: cream board, dark frame, round bolts
    sx, sz, sw, sh = SIGN
    p.add("box", "po_sign", (sx, YF + 0.1, sz), (sw, 0.07, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "po_trim_d", (sx, YF + 0.15, sz + dz), (sw + 0.18, 0.09, 0.12), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "po_trim_d", (sx + dx, YF + 0.15, sz), (0.12, 0.09, sh + 0.18), bevel=-1)
        p.add("cyl", "po_trim_d", (sx + dx * 0.95, YF + 0.15, sz - 0.05), (0.1, 0.1, 0.03), seg=8, rot=(math.pi / 2, 0, 0))
    # double door frame: posts, header, a transom board
    x0, x1, top = DOOR
    p.add("box", "po_trim", ((x0 + x1) / 2, YF + 0.03, top + 0.1), (x1 - x0 + 0.4, 0.1, 0.2), bevel=-1)
    p.add("box", "po_trim_d", ((x0 + x1) / 2, YF + 0.06, top + 0.3), (x1 - x0 + 0.5, 0.14, 0.08), bevel=-1)
    for xx in (x0 - 0.1, x1 + 0.1):
        p.add("box", "po_trim", (xx, YF + 0.03, (FL + top) / 2), (0.18, 0.1, top - FL), bevel=-1)
    p.add("box", "po_trim_d", ((x0 + x1) / 2, YF + 0.02, FL + 0.02), (x1 - x0 + 0.3, 0.2, 0.04), bevel=-1)  # threshold
    for w in WINDOWS:
        _frame(p, *w)
    # raised porch: deck, skirting, posts with braces, beam and plank roof
    pw = W + 0.8
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.17, 0.23), pw / 2 - x)
        p.add("box", rnd.choice(["wood_light", "po_deck", "wood_light", "wood_pale"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    p.add("box", "po_trim_d", (0, YP - 0.02, FL / 2 - 0.02), (pw, 0.06, FL - 0.04), bevel=-1)
    for sg in (-1, 1):
        p.add("box", "po_trim_d", (sg * (pw / 2 - 0.02), (YF + YP) / 2, FL / 2 - 0.02), (0.06, YP - YF, FL - 0.04), bevel=-1)
    py, ptop = YP - 0.16, 3.1
    posts = (pw / 2 - 0.14, -0.45, -pw / 2 + 0.14)
    for px in posts:
        p.add("box", "po_trim", (px, py, (FL + ptop) / 2), (0.22, 0.22, ptop - FL))
        p.add("box", "po_trim_d", (px, py, FL + 0.05), (0.28, 0.28, 0.1), bevel=-1)
        for d in (-1, 1):
            if abs(px + d * 0.3) < pw / 2:
                p.add("box", "po_trim_d", (px + d * 0.3, py, ptop - 0.3), (0.09, 0.1, 0.78), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "po_trim_d", (px, py - 0.26, ptop - 0.26), (0.09, 0.09, 0.72), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "po_trim", (0, py, ptop + 0.11), (pw + 0.2, 0.24, 0.22), bevel=-1)
    p.add("box", "po_trim_d", (0, YF + 0.08, 3.55), (pw + 0.2, 0.16, 0.16), bevel=-1)   # ledger on the facade
    pz0, pz1 = ptop + 0.26, 3.7   # roof height at the porch edge and at the facade
    pang = math.atan2(pz1 - pz0, YP + 0.35 - YF)
    x = -pw / 2 - 0.2
    while x < pw / 2 + 0.2 - 0.05:
        bw = min(rnd.uniform(0.3, 0.38), pw / 2 + 0.2 - x)
        p.add("box", rnd.choice(["po_roof", "po_roof_l", "po_deck"]), (x + bw / 2, (YF + YP + 0.35) / 2, (pz0 + pz1) / 2 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, math.hypot(YP + 0.35 - YF, pz1 - pz0), 0.07), rot=(-pang, 0, 0), bevel=-1)
        x += bw
    p.add("box", "po_trim_d", (0, YP + 0.36, pz0 - 0.05), (pw + 0.42, 0.06, 0.16), rot=(-pang, 0, 0), bevel=-1)  # fascia
    # lanterns: on the far-left post, beside the mailbox, right of the telegraph board
    _lantern(p, posts[0], py + 0.4, 2.55, bracket=0.28)
    _lantern(p, 3.62, YF + 0.36, 2.35, bracket=0.32)
    _lantern(p, -3.7, YF + 0.36, 2.35, bracket=0.32)
    # red MAIL box (the word is a Label3D from the JSON)
    mx, my = MAILBOX
    p.add("box", "po_mail", (mx, my, FL + 0.6), (0.62, 0.5, 0.9))
    p.add("cyl", "po_mail", (mx, my, FL + 1.05), (0.62, 0.5, 0.62), seg=12, rot=(0, math.pi / 2, 0))
    p.add("box", "po_mail_d", (mx, my, FL + 0.13), (0.68, 0.56, 0.12), bevel=-1)
    p.add("box", "charcoal", (mx, my + 0.255, FL + 1.05), (0.34, 0.02, 0.05), bevel=-1)   # slot
    p.add("box", "po_mail_d", (mx, my + 0.26, FL + 1.12), (0.42, 0.03, 0.06), bevel=-1)  # slot hood
    p.add("box", "po_mail_d", (mx, my + 0.255, FL + 0.45), (0.46, 0.02, 0.42), bevel=-1)  # door
    p.add("box", "cream", (mx, my + 0.27, FL + 0.45), (0.2, 0.01, 0.13), bevel=-1)        # envelope mark
    p.add("box", "brass", (mx + 0.18, my + 0.275, FL + 0.45), (0.04, 0.02, 0.06), bevel=-1)
    # telegraph board hanging from a nail by a cord, lightning bolt (TELEGRAPH lettered in Godot)
    tx, tz, tw, th = TELEGRAPH
    p.add("box", "po_sign", (tx, YF + 0.06, tz), (tw, 0.05, th), bevel=-1)
    for dz in (-th / 2, th / 2):
        p.add("box", "po_trim_d", (tx, YF + 0.09, tz + dz), (tw + 0.1, 0.06, 0.07), bevel=-1)
    for dx in (-tw / 2, tw / 2):
        p.add("box", "po_trim_d", (tx + dx, YF + 0.09, tz), (0.07, 0.06, th + 0.1), bevel=-1)
    for sg in (-1, 1):
        p.add("box", "charcoal", (tx + sg * tw / 4, YF + 0.07, tz + th / 2 + 0.17), (0.02, 0.02, 0.46), rot=(0, sg * 0.98, 0), bevel=-1)
    p.add("box", "iron", (tx, YF + 0.08, tz + th / 2 + 0.33), (0.04, 0.06, 0.04), bevel=-1)
    bolt = [(0.05, 0.16), (-0.08, -0.02), (0.0, -0.02), (-0.065, -0.18), (0.08, 0.03), (0.0, 0.03), (0.1, 0.16)]
    p.add("prism", "charcoal", (tx, YF + 0.1, tz - 0.12), (1, 0.03, 1), profile=bolt)
    for dx in (-0.3, 0.3):
        p.add("box", "charcoal", (tx + dx, YF + 0.1, tz - 0.2), (0.12, 0.01, 0.06), bevel=-1)
    # notices pinned on the facade
    for nx, nz, nw, nh in ((3.05, 2.55, 0.42, 0.55), (-0.32, 2.05, 0.34, 0.48)):
        p.add("box", "paper", (nx, YF + 0.04, nz), (nw, 0.02, nh), bevel=-1)
        for k in range(3):
            p.add("box", "charcoal", (nx, YF + 0.055, nz + nh * 0.28 - k * nh * 0.2), (nw * (0.7 if k else 0.5), 0.01, 0.025), bevel=-1)
    # dressing: crates, mail sacks under the window, bench, parcels seen behind the panes are inside
    _crate(p, 3.95, YF + 0.5, FL, 0.62, 0.05)
    _crate(p, 3.95, YF + 0.55, FL + 0.62, 0.5, -0.12)
    _crate(p, 4.0, YF + 1.25, FL, 0.5, 0.2)
    _sack(p, 0.55, YF + 0.42, FL, 0.95, -0.15)
    _sack(p, 1.3, YF + 0.45, FL, 1.1, 0.2)
    _bench(p, -3.1, YF + 0.42, FL, 1.6)
    _sack(p, -3.95, YF + 1.3, FL, 0.8, 0.5, print_mark=False)
    # back: woodpile of crates and a sack, as on the back view
    _crate(p, -2.6, YB - 0.45, 0.0, 0.6, 0.1)
    _crate(p, -2.0, YB - 0.42, 0.0, 0.5, -0.2)
    _crate(p, -2.45, YB - 0.45, 0.6, 0.45, 0.4)
    _sack(p, HW + 0.4, YB + 1.0, 0.0, 0.9, 1.4, print_mark=False)
    ob = p.build()
    convert_refs.STYLE["town_post_office2"] = {}
    convert_refs.stylize(ob, "town_post_office2")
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
    tx, tz, tw, th = TELEGRAPH
    mx, my = MAILBOX
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": DOOR[0], "x1": DOOR[1], "top": DOOR[2], "z": -YF},
        "porch_z": -YP, "porch_y": FL, "ramp_in": False, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_POST_OFFICE", "center": g((SIGN[0], YF + 0.14, SIGN[1] + 0.02)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
        # small painted words on the facade, lettered by Interiors._post_office (Label3D, facing the street)
        "labels": [{"text": "POST_SIGN_TELEGRAPH", "center": g((tx, YF + 0.12, tz + 0.17)), "size": 34},
                   {"text": "POST_SIGN_MAIL", "center": g((mx, my + 0.28, FL + 0.82)), "size": 30, "color": "efe3c8"}],
    }
    with open(os.path.join(OUT, "town_post_office2.json"), "w") as f:
        json.dump(info, f, indent=1)


# ------------------------------------------------------------------ office props
_kit = lambda f: asset(f, family="building_kit")


@_kit
def post_telegraph():
    """Telegraph set for a desk: key, sounder on its board, two battery jars and wires.
    Origin: bottom centre; the operator sits on the +Y side (front)."""
    p = Part("post_telegraph")
    p.add("box", "wood_dark", (0, 0, 0.02), (0.5, 0.28, 0.04))
    # sounder: two coils, a brass frame and arm
    for dx in (-0.2, -0.1):
        p.add("cyl", "iron", (dx, -0.05, 0.1), (0.06, 0.06, 0.12), seg=8)
        p.add("cyl", "brass", (dx, -0.05, 0.165), (0.07, 0.07, 0.015), seg=8)
    p.add("box", "brass", (-0.15, -0.05, 0.2), (0.22, 0.03, 0.025), bevel=-1)
    p.add("box", "brass", (-0.04, -0.05, 0.13), (0.025, 0.03, 0.2), bevel=-1)
    # key: lever with a black knob
    p.add("box", "brass", (0.12, 0.05, 0.055), (0.05, 0.2, 0.02), bevel=-1)
    p.add("box", "brass", (0.12, -0.02, 0.05), (0.04, 0.04, 0.03), bevel=-1)
    p.add("cyl", "charcoal", (0.12, 0.14, 0.08), (0.06, 0.06, 0.025), seg=8)
    # battery jars beside the board, wires to them
    for dx in (0.33, 0.42):
        p.add("cyl", "glass_clear", (dx, -0.06, 0.08), (0.08, 0.08, 0.16), seg=8)
        p.add("cyl", "metal", (dx, -0.06, 0.165), (0.085, 0.085, 0.015), seg=8)
        p.add("box", "brass", (dx, -0.06, 0.185), (0.015, 0.015, 0.03), bevel=-1)
    p.add("box", "charcoal", (0.28, -0.06, 0.12), (0.1, 0.008, 0.008), rot=(0, -0.6, 0), bevel=-1)
    p.add("box", "charcoal", (0.37, -0.06, 0.19), (0.09, 0.008, 0.008), bevel=-1)
    p.add("box", "paper", (-0.02, 0.1, 0.045), (0.16, 0.1, 0.005), rot=(0, 0, 0.2), bevel=-1)  # message form
    p.build()


@_kit
def post_mail_sack():
    """Canvas mail sack, tied, an envelope printed on its front (+Y). Origin: floor centre."""
    p = Part("post_mail_sack")
    _sack(p, 0, 0, 0, 1.0, 0.0)
    p.build()
