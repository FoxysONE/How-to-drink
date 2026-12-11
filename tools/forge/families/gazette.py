"""The Dusty Creek Gazette: the town newspaper (owner's concept sheet, 2026-12-11), on the offices lot.

Barn-red plank walls with weathered trims, a stepped false front with a cream sign board (the text
is a Label3D in Godot, key SIGN_GAZETTE), a covered porch on posts with knee braces, a shed roof
falling to the back with a stovepipe, four-pane windows, barrels, crates, lanterns and posters.

Built from palette boxes (Part), then joined and finished like the converted town buildings
(tools/refs/convert_refs.py stylize: muted palette, per-face AO, one vertex-coloured material).
Writes assets/models/town_gazette.json for Building (interior box, door, porch, windows, sign).
Front = Blender +Y (Godot -Z). Origin: ground, centre of the main body's width.
"""
import json, math, os, random, sys
import bpy, bmesh
from mathutils import Vector
from core import PALETTE, Part, asset, OUT

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "refs"))
import convert_refs  # noqa: E402  (stylize)

PALETTE.update({
    "gz_red": "8A3B2A", "gz_red_d": "74301F", "gz_red_l": "9B4733",   # barn-red planks
    "gz_trim": "A9875C", "gz_trim_d": "8C6A45",                       # weathered trims, posts
    "gz_deck": "8A6142", "gz_roof": "6E4A32", "gz_roof_l": "7E573A",  # porch deck, roof boards
    "gz_sign": "D9C49A",                                               # sign board
})

W = 6.6            # body width (x from -3.3 to 3.3)
YF, YB = 1.6, -5.4  # front and back wall outer faces
FL = 0.45          # floor and porch deck height
EAVE_F, EAVE_B = 4.35, 3.85  # roof line at the front and the back walls
YP = 3.4           # porch deck front edge
T = 0.09           # plank thickness
DOOR = (-1.35, -0.25, 2.75)  # x0, x1, top
# windows: (side, along, z centre, width, height); along = x on front/back, y on the sides
WINDOWS = [("front", -2.35, 1.85, 0.85, 1.25), ("front", 1.0, 1.75, 1.6, 1.35), ("front", 2.6, 1.85, 0.6, 1.2),
           ("left", -0.9, 1.85, 0.9, 1.15), ("left", -3.6, 1.85, 0.9, 1.15),
           ("right", -0.9, 1.85, 0.9, 1.15), ("right", -3.6, 1.85, 0.9, 1.15)]
SIGN = (0.0, 5.25, 3.5, 1.45)  # x, z centre, width, height


def _roof_z(y):
    return EAVE_B + (EAVE_F - EAVE_B) * (y - YB) / (YF - YB)


def _holes(side):
    hs = [(a - w / 2, a + w / 2, z - h / 2, z + h / 2) for s, a, z, w, h in WINDOWS if s == side]
    if side == "front":
        hs.append((DOOR[0], DOOR[1], FL - 0.1, DOOR[2]))
    return hs


def _planks(p, rnd, along_x, fixed, s0, s1, z0, z1, holes, out, top=None):
    """Horizontal planks of a wall from s0 to s1 (x when along_x, else y), outer face at `fixed`,
    thickness towards -out. holes = [(a0, a1, z0, z1)]; top(s) clips the rows under a sloped roof."""
    z = z0
    while z < z1 - 0.02:
        h = min(rnd.uniform(0.22, 0.27), z1 - z)
        zc, segs, s = z + h / 2, [], s0
        for a0, a1, hz0, hz1 in sorted(holes):
            if hz0 < z + h and z < hz1:
                if a0 > s:
                    segs.append((s, a0))
                s = max(s, a1)
        segs.append((s, s1))
        for a, b in segs:
            if top is not None and top(a) < z + h:  # side walls: the roof rises towards the front (+y),
                # keep the part of the plank in front of where the roof line crosses its top edge
                a = max(a, YB + (z + h - EAVE_B) * (YF - YB) / (EAVE_F - EAVE_B))
            if b - a < 0.04:
                continue
            d = T + rnd.uniform(-0.015, 0.012)
            mat = rnd.choice(["gz_red", "gz_red", "gz_red_d", "gz_red_l"])
            c = fixed - out * d / 2
            loc = ((a + b) / 2, c, zc) if along_x else (c, (a + b) / 2, zc)
            size = (b - a, d, h - 0.014) if along_x else (d, b - a, h - 0.014)
            p.add("box", mat, loc, size, rot=(rnd.uniform(-0.006, 0.006), 0, 0) if along_x else (0, rnd.uniform(-0.006, 0.006), 0), bevel=-1)
        z += h


def _window_frame(p, side, a, zc, w, h):
    """Trim boards, sill, cross mullions; along/out depend on the wall."""
    if side in ("front", "back"):
        out = 1 if side == "front" else -1
        y = (YF if side == "front" else YB) + out * 0.03
        put = lambda u, z, sx, sz, m="gz_trim", d=0.07: p.add("box", m, (a + u, y, z), (sx, d, sz), bevel=-1)
    else:
        out = 1 if side == "right" else -1
        x = out * (W / 2 + 0.03)
        put = lambda u, z, sx, sz, m="gz_trim", d=0.07: p.add("box", m, (x, a + u, z), (d, sx, sz), bevel=-1)
    put(0, zc + h / 2 + 0.06, w + 0.3, 0.12)            # head
    put(0, zc - h / 2 - 0.05, w + 0.36, 0.1, "gz_trim_d", 0.14)  # sill
    for u in (-w / 2 - 0.06, w / 2 + 0.06):
        put(u, zc, 0.12, h + 0.2)
    put(0, zc, 0.05, h, "gz_trim_d", 0.04)              # mullions: four panes
    put(0, zc, w, 0.05, "gz_trim_d", 0.04)


def _poster(p, rnd, loc, normal_axis, w=0.36, h=0.48):
    """Pinned paper: cream sheet with ink lines (a headline and text rows)."""
    x, y, z = loc
    tilt = rnd.uniform(-0.08, 0.08)
    if normal_axis == "y":
        p.add("box", "paper", (x, y, z), (w, 0.012, h), rot=(0, tilt, 0), bevel=-1)
        p.add("box", "charcoal", (x, y + 0.008, z + h * 0.32), (w * 0.75, 0.006, 0.05), rot=(0, tilt, 0), bevel=-1)
        for i in range(3):
            p.add("box", "wood_pale", (x, y + 0.008, z + h * 0.1 - i * 0.08), (w * 0.7, 0.006, 0.02), rot=(0, tilt, 0), bevel=-1)
    else:
        p.add("box", "paper", (x, y, z), (0.012, w, h), rot=(tilt, 0, 0), bevel=-1)
        p.add("box", "charcoal", (x + math.copysign(0.008, x), y, z + h * 0.32), (0.006, w * 0.75, 0.05), rot=(tilt, 0, 0), bevel=-1)


def _barrel(p, x, y, z):
    p.add("cyl", "wood_light", (x, y, z + 0.45), (0.56, 0.56, 0.9), seg=10, taper=0.92)
    p.add("cyl", "wood", (x, y, z + 0.45), (0.6, 0.6, 0.12), seg=10)
    for dz in (0.12, 0.78):
        p.add("cyl", "iron", (x, y, z + dz), (0.58, 0.58, 0.05), seg=10)


def _crate(p, x, y, z, s, rot):
    p.add("box", "wood_light", (x, y, z + s / 2), (s, s, s), rot=(0, 0, rot))
    p.add("box", "wood", (x, y, z + s / 2), (s * 1.02, s * 0.2, s * 1.02), rot=(0, 0, rot + 0.785), bevel=-1)


def _lantern(p, x, y, z, out_y):
    p.add("box", "iron", (x, y - out_y * 0.1, z + 0.22), (0.05, 0.2, 0.05), bevel=-1)  # arm
    p.add("box", "iron", (x, y, z + 0.2), (0.2, 0.2, 0.04), bevel=-1)
    p.add("box", "lamp_glow", (x, y, z), (0.14, 0.14, 0.22), bevel=-1)
    p.add("cone", "iron", (x, y, z + 0.3), (0.24, 0.24, 0.16), seg=4, rot=(0, 0, 0.785))


def g(v):
    """Blender -> Godot, with the x mirror applied to the built mesh."""
    return [round(-v[0], 3) + 0.0, round(v[2], 3), round(-v[1], 3)]


@asset(family="town", budget=9000)
def town_gazette():
    rnd = random.Random(1887)
    p = Part("town_gazette")
    hw = W / 2
    # foundation and floor (the floor collider of the interior and the porch)
    p.add("box", "wood_dark", (0, (YF + YB) / 2, FL / 2), (W + 0.06, YF - YB, FL), bevel=-1)
    # walls
    _planks(p, rnd, True, YF, -hw, hw, FL, EAVE_F, _holes("front"), 1)
    _planks(p, rnd, True, YB, -hw, hw, FL - 0.25, EAVE_B, [], -1)
    for sgn, side in ((-1, "left"), (1, "right")):
        _planks(p, rnd, False, sgn * hw, YB, YF, FL - 0.25, EAVE_F, _holes(side), sgn, top=_roof_z)
    # false front: shoulders, then the tall centre, both with a cornice and brackets
    _planks(p, rnd, True, YF, -hw - 0.1, hw + 0.1, EAVE_F, 5.35, [], 1)
    _planks(p, rnd, True, YF, -2.15, 2.15, 5.35, 6.35, [], 1)
    for x0, x1, z in ((-hw - 0.2, -2.15, 5.35), (2.15, hw + 0.2, 5.35), (-2.3, 2.3, 6.35)):
        p.add("box", "gz_trim", ((x0 + x1) / 2, YF + 0.02, z + 0.05), (x1 - x0, 0.26, 0.12), bevel=-1)
        p.add("box", "gz_trim_d", ((x0 + x1) / 2, YF + 0.07, z - 0.09), (x1 - x0 - 0.1, 0.16, 0.1), bevel=-1)
        n = max(2, int((x1 - x0) / 0.8))
        for i in range(n):
            bx = x0 + 0.2 + i * (x1 - x0 - 0.4) / max(1, n - 1)
            p.add("box", "gz_trim_d", (bx, YF + 0.06, z - 0.2), (0.08, 0.14, 0.16), bevel=-1)
    # corner boards and false-front edges
    for x in (-hw - 0.03, hw + 0.03):
        for y, top in ((YF + 0.03, EAVE_F), (YB - 0.03, EAVE_B)):
            p.add("box", "gz_trim", (x, y, (FL - 0.25 + top) / 2), (0.16, 0.16, top - FL + 0.25), bevel=-1)
        p.add("box", "gz_trim", (math.copysign(hw + 0.13, x), YF + 0.04, (EAVE_F + 5.35) / 2), (0.14, 0.12, 5.35 - EAVE_F), bevel=-1)
    for x in (-2.18, 2.18):
        p.add("box", "gz_trim", (x, YF + 0.04, 5.85), (0.14, 0.12, 1.0), bevel=-1)
    p.add("box", "gz_trim", (0, YF + 0.04, EAVE_F + 0.02), (W + 0.3, 0.12, 0.14), bevel=-1)  # belt course
    # sign board with a dark frame; newspaper sheets fanned on its top right corner
    sx, sz, sw, sh = SIGN
    p.add("box", "gz_sign", (sx, YF + 0.1, sz), (sw, 0.06, sh), bevel=-1)
    for dz in (-sh / 2, sh / 2):
        p.add("box", "wood_dark", (sx, YF + 0.13, sz + dz), (sw + 0.16, 0.08, 0.1), bevel=-1)
    for dx in (-sw / 2, sw / 2):
        p.add("box", "wood_dark", (sx + dx, YF + 0.13, sz), (0.1, 0.08, sh + 0.16), bevel=-1)
    for i, (dx, dz, r) in enumerate(((0.95, 0.78, -0.12), (1.2, 0.72, 0.18))):
        p.add("box", "paper", (sx + dx, YF + 0.16 + i * 0.01, sz + dz), (0.55, 0.012, 0.42), rot=(0, r, 0), bevel=-1)
        p.add("box", "charcoal", (sx + dx, YF + 0.175 + i * 0.01, sz + dz + 0.1), (0.4, 0.006, 0.07), rot=(0, r, 0), bevel=-1)
        p.add("box", "charcoal", (sx + dx - 0.1, YF + 0.175 + i * 0.01, sz + dz - 0.06), (0.16, 0.006, 0.14), rot=(0, r, 0), bevel=-1)
    # door and window trims
    x0, x1, top = DOOR
    p.add("box", "gz_trim", ((x0 + x1) / 2, YF + 0.03, top + 0.07), (x1 - x0 + 0.32, 0.08, 0.14), bevel=-1)
    for x in (x0 - 0.08, x1 + 0.08):
        p.add("box", "gz_trim", (x, YF + 0.03, (FL + top) / 2), (0.14, 0.08, top - FL), bevel=-1)
    for w in WINDOWS:
        _window_frame(p, *w)
    # back door (decorative) and its step
    p.add("box", "gz_trim", (0.4, YB - 0.02, 1.6), (1.1, 0.05, 2.3), bevel=-1)
    for i in range(4):
        p.add("box", "wood", (0.4 - 0.39 + i * 0.26, YB - 0.05, 1.6), (0.22, 0.04, 2.15), bevel=-1)
    p.add("box", "wood_dark", (0.4, YB - 0.35, 0.12), (1.3, 0.6, 0.24))
    # main roof: boards running down to the back, fascia boards
    run = YF - YB + 0.45
    ang = math.atan2(EAVE_F - EAVE_B, YF - YB)
    x = -hw - 0.3
    while x < hw + 0.3 - 0.05:
        bw = min(rnd.uniform(0.3, 0.4), hw + 0.3 - x)
        ym = (YF - 0.05 + YB - 0.4) / 2
        p.add("box", rnd.choice(["gz_roof", "gz_roof", "gz_roof_l"]), (x + bw / 2, ym, _roof_z(ym) + 0.06 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, run, 0.07), rot=(-ang, 0, 0), bevel=-1)
        x += bw
    for sgn in (-1, 1):
        p.add("box", "gz_trim_d", (sgn * (hw + 0.31), (YF + YB - 0.4) / 2, _roof_z((YF + YB) / 2) - 0.02), (0.06, run, 0.2), rot=(-ang, 0, 0), bevel=-1)
    p.add("box", "gz_trim_d", (0, YB - 0.42, _roof_z(YB - 0.4) - 0.02), (W + 0.66, 0.06, 0.2), bevel=-1)
    # stovepipe with collar and rain cap (right side, above the stove inside)
    cx, cy = 2.25, -4.55
    p.add("cyl", "iron", (cx, cy, _roof_z(cy) + 0.12), (0.42, 0.42, 0.12), seg=8)
    p.add("cyl", "iron", (cx, cy, _roof_z(cy) + 0.9), (0.24, 0.24, 1.6), seg=8)
    p.add("cyl", "iron", (cx, cy, _roof_z(cy) + 1.62), (0.3, 0.3, 0.08), seg=8)
    p.add("cone", "iron", (cx, cy, _roof_z(cy) + 1.88), (0.46, 0.46, 0.22), seg=8)
    # porch: frame, deck boards running to the street, posts with knee braces, beam, roof
    pw = W + 0.5
    p.add("box", "wood_dark", (0, (YF + YP) / 2, (FL - 0.06) / 2), (pw - 0.1, YP - YF - 0.1, FL - 0.06), bevel=-1)
    x = -pw / 2
    while x < pw / 2 - 0.05:
        bw = min(rnd.uniform(0.16, 0.22), pw / 2 - x)
        p.add("box", rnd.choice(["gz_deck", "gz_deck", "wood_light", "wood"]), (x + bw / 2, (YF + YP) / 2 + rnd.uniform(-0.02, 0.02), FL - 0.03),
              (bw - 0.015, YP - YF + rnd.uniform(-0.04, 0.04), 0.06), bevel=-1)
        x += bw
    py, ptop = YP - 0.15, 3.12
    posts = (-pw / 2 + 0.12, -2.05, 0.45, 1.95, pw / 2 - 0.12)
    for px in posts:
        p.add("box", "gz_trim", (px, py, (FL + ptop) / 2), (0.16, 0.16, ptop - FL))
        p.add("box", "gz_trim_d", (px, py, FL + 0.05), (0.22, 0.22, 0.1), bevel=-1)  # base block
        for d in (-1, 1):  # knee braces along the beam
            if -pw / 2 < px + d * 0.35 < pw / 2:
                p.add("box", "gz_trim_d", (px + d * 0.22, py, ptop - 0.22), (0.07, 0.08, 0.55), rot=(0, d * 0.785, 0), bevel=-1)
        p.add("box", "gz_trim_d", (px, py + 0.0 - 0.35 * 0.6, ptop - 0.2), (0.07, 0.07, 0.6), rot=(-0.785, 0, 0), bevel=-1)
    p.add("box", "gz_trim", (0, py, ptop + 0.09), (pw + 0.1, 0.18, 0.2), bevel=-1)  # beam
    p.add("box", "gz_trim_d", (0, YF + 0.06, 3.4), (pw, 0.12, 0.14), bevel=-1)      # ledger on the wall
    pang = math.atan2(3.42 - 3.2, YP + 0.3 - YF)
    x = -pw / 2 - 0.1
    while x < pw / 2 + 0.1 - 0.05:
        bw = min(rnd.uniform(0.24, 0.32), pw / 2 + 0.1 - x)
        p.add("box", rnd.choice(["gz_roof_l", "gz_roof", "wood_light"]), (x + bw / 2, (YF + YP + 0.35) / 2, 3.38 + rnd.uniform(-0.01, 0.01)),
              (bw - 0.02, YP + 0.35 - YF, 0.06), rot=(-pang, 0, 0), bevel=-1)
        x += bw
    p.add("box", "gz_trim_d", (0, YP + 0.33, 3.24), (pw + 0.2, 0.06, 0.16), bevel=-1)  # porch fascia
    # dressing: lanterns by the door, barrels and crates, a bench, posters
    _lantern(p, x0 - 0.38, YF + 0.16, 2.05, 1)
    _lantern(p, x1 + 0.38, YF + 0.16, 2.05, 1)
    _barrel(p, -pw / 2 + 0.45, YF + 0.55, FL)
    _barrel(p, -hw - 0.55, YF - 0.5, 0.0)
    _barrel(p, -hw - 0.55, YF - 1.25, 0.0)
    _crate(p, pw / 2 - 0.45, YF + 0.45, FL, 0.6, 0.1)
    _crate(p, pw / 2 - 0.5, YF + 0.45, FL + 0.6, 0.42, -0.2)
    _crate(p, hw + 0.5, YF - 0.6, 0.0, 0.55, 0.3)
    p.add("box", "wood_light", (1.0, YF + 0.32, FL + 0.42), (1.4, 0.34, 0.06))  # bench under the big window
    for bx in (0.4, 1.6):
        p.add("box", "wood", (bx, YF + 0.32, FL + 0.2), (0.06, 0.3, 0.4), bevel=-1)
    _poster(p, rnd, (-1.85, YF + 0.02, 1.6), "y")
    _poster(p, rnd, (-3.0, YF + 0.02, 2.95), "y", 0.3, 0.4)
    _poster(p, rnd, (posts[2], py - 0.09, 1.7), "y", 0.28, 0.4)
    _poster(p, rnd, (-hw - 0.01, -2.25, 1.9), "x")
    _poster(p, rnd, (hw + 0.01, -2.3, 2.0), "x", 0.3, 0.42)
    ob = p.build()
    # the builder above is laid out as seen from behind (+x = the viewer's right from the back):
    # mirror in x so that, seen from the street, the door is left of the big window as on the sheet
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.scale(bm, vec=(-1, 1, 1), verts=bm.verts)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    convert_refs.STYLE["town_gazette"] = {}
    convert_refs.stylize(ob, "town_gazette")
    _layout()


def _layout():
    """assets/models/town_gazette.json: same keys as convert_refs.hollow writes, plus the sign."""
    wall = 0.15
    lo = (-W / 2 + wall, YB + wall, FL + 0.01)
    hi = (W / 2 - wall, YF - wall, 3.55)
    normals = {"front": (0, 1, 0), "back": (0, -1, 0), "left": (-1, 0, 0), "right": (1, 0, 0)}
    wins = []
    for side, a, z, w, h in WINDOWS:
        c = {"front": (a, YF, z), "back": (a, YB, z), "left": (-W / 2, a, z), "right": (W / 2, a, z)}[side]
        wins.append({"center": g(c), "size": [w, h], "normal": g(normals[side])})
    info = {
        "floor": FL, "floors": 1,
        "interior_min": [lo[0], lo[2], -hi[1]], "interior_max": [hi[0], hi[2], -lo[1]],
        "door": {"x0": -DOOR[1], "x1": -DOOR[0], "top": DOOR[2], "z": -YF},
        "porch_z": -YP, "porch_y": FL, "ramp_in": False, "top_step_z": -YP, "windows": wins,
        "sign": {"text": "SIGN_GAZETTE", "small": "SIGN_GAZETTE_SMALL", "center": g((SIGN[0], YF + 0.14, SIGN[1] - 0.05)), "size": [SIGN[2], SIGN[3]], "normal": [0, 0, -1]},
    }
    with open(os.path.join(OUT, "town_gazette.json"), "w") as f:
        json.dump(info, f, indent=1)
