"""Throwing games (owner playtest B13 / D2): a regulation 20-segment dartboard, the dart, the oche mark.

dartboard_20: wall item, back face at y = 0, the scoring face toward +Y (Godot -Z), bull at the origin.
  Regulation radii (m): bull 0.00635, outer bull 0.0159, treble 0.099-0.107, double 0.162-0.170,
  board 0.2255. Segment k (0 = 20 at the top) is centred k * 18 degrees clockwise as the player sees it;
  the viewer's right is Blender -X. scripts/world/darts.gd scores with the same numbers (Darts.score).
  Numbers are Label3D in Godot (Darts.ORDER).
dart: the tip at the origin, pointing +Y (Godot -Z); steel point, brass barrel, dark shaft, cross flights
  in "cloth_red" (Godot recolours the rival's darts).
oche: the throw line on the floor (brass strip on a dark board), centred, 0.9 m long along X.
"""
import math
import bmesh, bpy
from core import Part, asset

ORDER = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
R_BULL, R_OUTER_BULL = 0.00635, 0.0159
R_T0, R_T1, R_D0, R_D1, R_BOARD = 0.099, 0.107, 0.162, 0.170, 0.2255
FACE = 0.075  # y of the sisal face


def _faces(p, material, polys):
    """Adds flat polygons [[(x, y, z), ...], ...] to the Part with one palette material."""
    t = bmesh.new()
    for poly in polys:
        t.faces.new([t.verts.new(v) for v in poly])
    if material not in p.mats:
        p.mats.append(material)
    mi = p.mats.index(material)
    for f in t.faces:
        f.material_index = mi
    tmp = bpy.data.meshes.new("tmp")
    t.to_mesh(tmp)
    t.free()
    p.bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)


def _pt(r, a, y):
    """Board point at radius r and clockwise angle a from the top (seen from the front)."""
    return (-r * math.sin(a), y, r * math.cos(a))


def _band(r0, r1, a0, a1, y, steps=3):
    """Annular sector as quads facing +Y (counter-clockwise seen from +Y)."""
    out = []
    for i in range(steps):
        b0 = a0 + (a1 - a0) * i / steps
        b1 = a0 + (a1 - a0) * (i + 1) / steps
        out.append([_pt(r0, b0, y), _pt(r0, b1, y), _pt(r1, b1, y), _pt(r1, b0, y)])
    return out


def _disc(r, y, seg=20):
    return [[_pt(r, -2 * math.pi * i / seg, y) for i in range(seg)]]  # counter-clockwise: faces +Y


@asset(family="decor", budget=2200)
def dartboard_20():
    """Regulation dartboard on a square wooden cabinet back: 20 segments, trebles, doubles, bulls."""
    p = Part("dartboard_20")
    p.add("box", "wood_dark", (0, 0.015, 0), (0.62, 0.03, 0.62), bevel=0.012)
    p.add("cyl", "charcoal", (0, 0.03 + (FACE - 0.03) / 2, 0), (R_BOARD * 2, R_BOARD * 2, FACE - 0.03), rot=(math.pi / 2, 0, 0), seg=24)
    p.add("cyl", "iron", (0, 0.05, 0), (R_BOARD * 2 + 0.012, R_BOARD * 2 + 0.012, 0.04), rot=(math.pi / 2, 0, 0), seg=24)
    y = FACE + 0.0006
    singles = {"charcoal": [], "cream": []}
    rings = {"cloth_red": [], "cloth_green": []}
    step = 2 * math.pi / 20
    for k in range(20):
        a0, a1 = (k - 0.5) * step, (k + 0.5) * step
        dark = k % 2 == 0  # 20 is a dark segment with red rings
        s, rcol = ("charcoal", "cloth_red") if dark else ("cream", "cloth_green")
        singles[s] += _band(R_OUTER_BULL, R_T0, a0, a1, y, 2) + _band(R_T1, R_D0, a0, a1, y, 2)
        rings[rcol] += _band(R_T0, R_T1, a0, a1, y, 2) + _band(R_D0, R_D1, a0, a1, y, 2)
    for m, polys in list(singles.items()) + list(rings.items()):
        _faces(p, m, polys)
    _faces(p, "cloth_green", _disc(R_OUTER_BULL, y + 0.0004))
    _faces(p, "cloth_red", _disc(R_BULL, y + 0.0008, 12))
    # the wire spider: thin raised radial wires and the ring wires
    wires = []
    for k in range(20):
        a = (k + 0.5) * step
        n = (math.cos(a) * 0.0012, 0, math.sin(a) * 0.0012)
        p0, p1 = _pt(R_OUTER_BULL, a, y + 0.0012), _pt(R_D1, a, y + 0.0012)
        wires.append([(p0[0] - n[0], p0[1], p0[2] - n[2]), (p1[0] - n[0], p1[1], p1[2] - n[2]),
                      (p1[0] + n[0], p1[1], p1[2] + n[2]), (p0[0] + n[0], p0[1], p0[2] + n[2])])
    for r in (R_T0, R_T1, R_D0, R_D1):
        wires += _band(r - 0.0011, r + 0.0011, 0, 2 * math.pi, y + 0.0012, 40)
    _faces(p, "metal", wires)
    p.build()


@asset(family="props", budget=300)
def dart():
    """A brass dart, 16 cm, tip at the origin pointing +Y, body along -Y; red cross flights at the back."""
    p = Part("dart")
    p.add("cone", "iron", (0, -0.016, 0), (0.004, 0.004, 0.032), rot=(-math.pi / 2, 0, 0), seg=6)
    p.add("lathe", "brass", profile=[(0.0022, 0.0), (0.0042, 0.006), (0.0048, 0.03), (0.0038, 0.048), (0.0022, 0.052)],
          loc=(0, -0.03, 0), rot=(math.pi / 2, 0, 0), seg=8)
    p.add("cyl", "charcoal", (0, -0.105, 0), (0.0036, 0.0036, 0.05), rot=(math.pi / 2, 0, 0), seg=6)
    for ry in (0.0, math.pi / 2):  # profile z runs back along the dart (Rx maps z to -Y), thin across
        p.add("prism", "cloth_red", (0, -0.135, 0), (1.0, 0.0012, 1.0), rot=(math.pi / 2, ry, 0),
              profile=[(0.0, -0.03), (0.02, 0.0), (0.02, 0.028), (0.0, 0.016), (-0.02, 0.028), (-0.02, 0.0)])
    p.build()


@asset(family="props", budget=200)
def oche():
    """The throw line: a dark board let into the floor with a brass strip on its front edge, 0.9 m along X."""
    p = Part("oche")
    p.add("box", "wood_dark", (0, -0.03, 0.006), (0.9, 0.08, 0.012), bevel=0.004)
    p.add("box", "brass", (0, 0.012, 0.008), (0.9, 0.022, 0.016), bevel=0.003)
    p.build()
