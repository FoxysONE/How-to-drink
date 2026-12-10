"""Trains: a steam locomotive with tender and two cars. Front = +Y in Blender (-Z in Godot); the model
sits on rails 1.44 m apart (x = +-0.72), wheel tops at z = 0.
"""
import math
from core import Part, asset

PI2 = math.pi / 2
AX_Y = (PI2, 0, 0)   # cylinder axis along Y
AX_X = (0, PI2, 0)   # cylinder axis along X


def _wheel(p, x, y, r, side):
    p.add("cyl", "iron", (x, y, r), (2 * r, 2 * r, 0.1), rot=AX_X, seg=12)
    p.add("cyl", "metal", (x + 0.04 * side, y, r), (1.5 * r, 1.5 * r, 0.12), rot=AX_X, seg=12)
    p.add("cyl", "iron", (x + 0.07 * side, y, r), (1.0 * r, 1.0 * r, 0.06), rot=AX_X, seg=12)
    p.add("cyl", "brass", (x + 0.1 * side, y, r), (0.5 * r, 0.5 * r, 0.06), rot=AX_X, seg=8)
    for a in (0, PI2 / 2 * 1, PI2, PI2 * 1.5):  # spokes
        p.add("box", "iron", (x + 0.08 * side, y, r), (0.04, 0.06, 1.7 * r), rot=(a, 0, 0), bevel=-1)


@asset(family="vehicles")
def train_loco():
    p = Part("train_loco")
    # chassis and running gear
    p.add("box", "iron", (0, 0.9, 0.78), (1.7, 7.4, 0.28))
    p.add("box", "wood_dark", (0, 4.65, 0.78), (2.3, 0.25, 0.3))   # front buffer beam
    p.add("box", "wood_dark", (0, -6.2, 0.9), (2.3, 0.25, 0.3))    # rear beam
    for s in (-1, 1):
        for y in (-0.5, 0.8, 2.1):
            _wheel(p, s * 0.98, y, 0.62, s)
        _wheel(p, s * 0.98, 3.7, 0.36, s)
        p.add("box", "brass", (s * 1.1, 0.8, 0.62), (0.05, 2.9, 0.1), bevel=-1)   # coupling rod
        p.add("cyl", "metal", (s * 0.85, 3.25, 1.05), (0.4, 0.4, 1.1), rot=AX_Y, seg=8)  # steam cylinder
        p.add("box", "brass", (s * 0.95, 2.0, 0.95), (0.06, 0.06, 0.34), bevel=-1)
    # boiler, smokebox, stack, domes
    p.add("cyl", "iron", (0, 2.0, 1.78), (1.3, 1.3, 4.4), rot=AX_Y, seg=14)
    for y in (0.3, 1.5, 2.7):
        p.add("cyl", "brass", (0, y, 1.78), (1.36, 1.36, 0.1), rot=AX_Y, seg=14)    # boiler bands
    p.add("cyl", "metal", (0, 4.4, 1.78), (1.38, 1.38, 0.8), rot=AX_Y, seg=14)      # smokebox
    p.add("cyl", "iron", (0, 4.84, 1.78), (1.2, 1.2, 0.08), rot=AX_Y, seg=14)
    p.add("cyl", "brass", (0, 4.9, 1.78), (0.3, 0.3, 0.08), rot=AX_Y, seg=8)
    p.add("lathe", "iron", (0, 4.15, 2.4), (1, 1, 1), profile=[(0, 0), (0.16, 0), (0.17, 0.5), (0.34, 0.85), (0.34, 0.95), (0, 0.95)], seg=10)
    p.add("sphere", "brass", (0, 1.35, 2.5), (0.7, 0.7, 0.7), sub=1)
    p.add("lathe", "iron", (0, 2.7, 2.42), (1, 1, 1), profile=[(0, 0), (0.22, 0), (0.18, 0.2), (0, 0.24)], seg=8)
    p.add("box", "brass", (0, 4.7, 2.62), (0.34, 0.34, 0.34))                       # headlamp
    p.add("box", "lamp_glow", (0, 4.88, 2.62), (0.24, 0.05, 0.24), bevel=-1)
    for s in (-1, 1):
        p.add("box", "iron", (s * 0.45, 4.95, 0.62), (0.08, 0.95, 0.5), rot=(0, 0, s * 0.25), bevel=-1)  # cowcatcher
    for i, y in enumerate((0.0, 0.18, 0.36, 0.54)):
        p.add("box", "metal", (0, 5.0 + y * 0.5, 0.56 - y * 0.2), (1.2 - y * 0.6, 0.07, 0.07), bevel=-1)
    p.add("box", "iron", (0, 5.05, 0.42), (1.3, 0.8, 0.05), rot=(0.35, 0, 0), bevel=-1)
    # cab
    p.add("box", "wood_dark", (0, -2.1, 1.0), (2.3, 2.6, 0.12))
    for s in (-1, 1):
        p.add("box", "felt", (s * 1.12, -2.1, 1.95), (0.1, 2.6, 1.8))
        p.add("box", "window_light", (s * 1.18, -2.1, 2.15), (0.04, 1.0, 0.7), bevel=-1)
        p.add("box", "wood_dark", (s * 1.2, -2.1, 2.15), (0.03, 1.1, 0.8), bevel=-1)
    p.add("box", "felt", (0, -3.3, 1.95), (2.3, 0.1, 1.8))
    p.add("box", "felt", (0, -0.95, 2.4), (2.3, 0.1, 0.9))
    p.add("box", "wood_dark", (0, -2.1, 2.98), (2.7, 3.0, 0.12))
    p.add("prism", "wood_dark", (0, -2.1, 3.04), (1, 3.0, 1), profile=[(-1.3, 0), (1.3, 0), (0.9, 0.18), (-0.9, 0.18)])
    # tender: wooden body, coal heap, water hatch
    p.add("box", "wood_dark", (0, -4.9, 1.15), (2.2, 3.2, 0.3))
    p.add("box", "iron", (0, -4.9, 1.75), (2.2, 3.2, 0.9))
    p.add("box", "wood", (0, -4.9, 2.25), (2.3, 3.3, 0.1))
    p.add("sphere", "charcoal", (0, -4.9, 2.4), (1.9, 2.4, 0.9), sub=1)
    for s in (-1, 1):
        for y in (-4.1, -5.7):
            _wheel(p, s * 0.98, y, 0.4, s)
    p.add("box", "brass", (0, -3.25, 1.1), (0.2, 0.5, 0.1), bevel=-1)    # coupler
    p.add("box", "brass", (0, -6.45, 1.1), (0.2, 0.5, 0.1), bevel=-1)
    p.build()


def _car(name, body, roof, door, windows):
    p = Part(name)
    p.add("box", "iron", (0, 0, 0.82), (1.9, 6.4, 0.22))
    for yb in (-2.1, 2.1):
        for s in (-1, 1):
            for dy in (-0.45, 0.45):
                _wheel(p, s * 0.92, yb + dy, 0.36, s)
        p.add("box", "iron", (0, yb, 0.72), (1.7, 1.4, 0.14))
    p.add("box", "wood_dark", (0, 0, 1.0), (2.4, 6.8, 0.14))
    p.add("box", body, (0, 0, 1.95), (2.3, 6.2, 1.8))
    p.add("box", "wood_dark", (0, 0, 2.9), (2.45, 6.4, 0.1))   # belt
    p.add("box", "wood_dark", (0, 0, 1.15), (2.42, 6.4, 0.1))
    for s in (-1, 1):
        for i in range(-3, 4):
            p.add("box", "wood_dark", (s * 1.16, i * 0.8 - 0.4 * 0 , 1.95), (0.04, 0.06, 1.7), bevel=-1)  # board seams
        if windows:
            for y in (-2.4, -1.2, 0.0, 1.2, 2.4):
                p.add("box", "wood_light", (s * 1.18, y, 2.15), (0.05, 0.78, 0.86), bevel=-1)
                p.add("box", "window_light", (s * 1.2, y, 2.15), (0.04, 0.6, 0.68), bevel=-1)
        else:
            p.add("box", door, (s * 1.18, 0, 1.95), (0.08, 2.4, 1.6))
            p.add("box", "wood_dark", (s * 1.23, 0, 1.95), (0.04, 2.5, 0.08), bevel=-1)
            p.add("box", "wood_dark", (s * 1.23, 0, 1.95), (0.04, 0.08, 1.7), bevel=-1)
            p.add("box", "wood_dark", (s * 1.23, 0, 1.95), (0.05, 2.6, 0.06), rot=(0.6, 0, 0), bevel=-1)
    for y in (-3.5, 3.5):  # end platforms with rails and a door
        p.add("box", "wood_dark", (0, y, 1.0), (2.2, 0.8, 0.1))
        for s in (-1, 1):
            p.add("box", "iron", (s * 1.05, y, 1.5), (0.05, 0.7, 0.05), bevel=-1)
            p.add("box", "iron", (s * 1.05, y + 0.3, 1.25), (0.05, 0.05, 0.5), bevel=-1)
    p.add("prism", roof, (0, 0, 3.0), (1, 6.5, 1), profile=[(-1.3, 0), (1.3, 0), (1.05, 0.22), (0.55, 0.38), (-0.55, 0.38), (-1.05, 0.22)])
    p.add("box", "brass", (0, -3.95, 1.1), (0.2, 0.4, 0.1), bevel=-1)
    p.add("box", "brass", (0, 3.95, 1.1), (0.2, 0.4, 0.1), bevel=-1)
    p.build()


@asset(family="vehicles")
def train_car():
    _car("train_car", "wood_light", "wood_dark", "wood", True)


@asset(family="vehicles")
def train_goods():
    _car("train_goods", "brick", "wood_dark", "wood_light", False)


@asset(family="props")
def street_lamp():
    """Iron post with a glowing glass lantern on a bracket (lamp_glow is emissive; Godot dims it by day)."""
    p = Part("street_lamp")
    p.add("cyl", "iron", (0, 0, 0.12), (0.34, 0.34, 0.24), seg=8)
    p.add("lathe", "iron", (0, 0, 0), (1, 1, 1), profile=[(0.1, 0.2), (0.07, 0.5), (0.055, 2.6), (0.08, 2.75), (0.0, 2.75)], seg=8)
    p.add("box", "iron", (0.2, 0, 2.72), (0.5, 0.05, 0.05), bevel=-1)
    p.add("box", "iron", (0.33, 0, 2.6), (0.04, 0.04, 0.3), rot=(0, 0.6, 0), bevel=-1)
    p.add("cone", "iron", (0.45, 0, 3.12), (0.36, 0.36, 0.14), seg=4)
    p.add("box", "lamp_glow", (0.45, 0, 2.9), (0.2, 0.2, 0.3), bevel=-1)
    for dx in (-1, 1):
        for dy in (-1, 1):
            p.add("box", "iron", (0.45 + dx * 0.11, dy * 0.11, 2.9), (0.025, 0.025, 0.34), bevel=-1)
    p.add("box", "iron", (0.45, 0, 2.72), (0.26, 0.26, 0.04), bevel=-1)
    p.build()
