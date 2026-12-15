"""Trains: a steam locomotive with tender and two cars. Front = +Y in Blender (-Z in Godot); the model
sits on rails 1.44 m apart (x = +-0.72), wheel tops at z = 0.
"""
import math
from core import Part, asset

PI2 = math.pi / 2
AX_Y = (PI2, 0, 0)   # cylinder axis along Y
AX_X = (0, PI2, 0)   # cylinder axis along X


def _bar(p, mat, a, b, w, h=None):
    """A box of section w x h stretched from point a to point b."""
    d = [b[i] - a[i] for i in range(3)]
    ln = math.sqrt(sum(c * c for c in d))
    rx = math.asin(d[2] / ln)
    rz = math.atan2(-d[0], d[1])
    mid = tuple((a[i] + b[i]) / 2 for i in range(3))
    p.add("box", mat, mid, (w, ln, h or w), rot=(rx, 0, rz), bevel=-1)


def _wheel(p, x, y, r, side):
    p.add("cyl", "iron", (x, y, r), (2 * r, 2 * r, 0.1), rot=AX_X, seg=16)                 # tyre
    p.add("cyl", "cloth_red", (x + 0.03 * side, y, r), (1.78 * r, 1.78 * r, 0.1), rot=AX_X, seg=16)  # painted rim
    p.add("cyl", "iron", (x + 0.05 * side, y, r), (1.6 * r, 1.6 * r, 0.1), rot=AX_X, seg=16)
    p.add("cyl", "cloth_red", (x + 0.08 * side, y, r), (0.42 * r, 0.42 * r, 0.1), rot=AX_X, seg=10)  # hub
    p.add("cyl", "brass", (x + 0.12 * side, y, r), (0.2 * r, 0.2 * r, 0.06), rot=AX_X, seg=8)
    for i in range(5):  # spokes
        p.add("box", "cloth_red", (x + 0.07 * side, y, r), (0.04, 0.07 * r, 1.6 * r), rot=(i * math.pi / 5, 0, 0), bevel=-1)
    # crank pin and counterweight (reads as the wheel turning)
    p.add("box", "iron", (x + 0.07 * side, y, r - 0.5 * r), (0.06, 0.55 * r, 0.25 * r), bevel=-1)
    p.add("cyl", "brass", (x + 0.13 * side, y, r + 0.45 * r), (0.14 * r, 0.14 * r, 0.06), rot=AX_X, seg=6)


@asset(family="vehicles")
def train_wheel():
    """Unit wheel (radius 1, axle on X at z = 1, hub toward +X): spun by scripts/world/train.gd."""
    p = Part("train_wheel")
    _wheel(p, 0.0, 0.0, 1.0, 1)
    p.build()


@asset(family="vehicles")
def train_loco():
    """1870s American locomotive: green boiler with brass bands, balloon stack, big box headlamp, bell, red cab,
    slatted cowcatcher, tender with a coal heap. Wheels are separate (train_wheel, placed by Train.WHEELS):
    drivers at y -0.5 / 0.8 / 2.1 (r 0.62), leading axle 3.7 (r 0.36), tender axles -4.1 / -5.7 (r 0.4)."""
    p = Part("train_loco")
    # frame, running boards, buffer beams
    p.add("box", "iron", (0, 0.3, 0.92), (1.4, 9.6, 0.26))
    for s in (-1, 1):
        p.add("box", "wood_dark", (s * 1.02, 2.0, 1.22), (0.55, 4.6, 0.06))           # running board
        p.add("box", "cloth_red", (s * 1.3, 2.0, 1.17), (0.04, 4.6, 0.14), bevel=-1)  # its red edge
        p.add("box", "iron", (s * 0.98, 0.8, 0.66), (0.06, 3.6, 0.1), bevel=-1)       # driver splasher bar
        p.add("box", "brass", (s * 1.12, 0.8, 0.55), (0.05, 2.75, 0.09), bevel=-1)    # coupling rod
        p.add("box", "metal", (s * 1.12, 2.9, 0.78), (0.05, 1.9, 0.08), rot=(0.12, 0, 0), bevel=-1)  # main rod
        p.add("cyl", "metal", (s * 0.95, 3.75, 1.0), (0.52, 0.52, 1.05), rot=AX_Y, seg=10)          # cylinder
        for y in (3.22, 4.28):
            p.add("cyl", "brass", (s * 0.95, y, 1.0), (0.56, 0.56, 0.06), rot=AX_Y, seg=10)
        for y in (0.9, 2.6):  # handrail posts
            p.add("box", "brass", (s * 0.72, y, 2.35), (0.03, 0.03, 0.22), bevel=-1)
        p.add("box", "brass", (s * 0.72, 1.75, 2.46), (0.03, 2.6, 0.03), bevel=-1)
    p.add("box", "cloth_red", (0, 5.05, 0.95), (2.4, 0.22, 0.34))                      # front buffer beam
    p.add("box", "wood_dark", (0, -6.35, 1.0), (2.3, 0.2, 0.3))
    # boiler, smokebox
    p.add("cyl", "felt", (0, 1.9, 1.9), (1.26, 1.26, 4.0), rot=AX_Y, seg=18)
    for y in (0.15, 1.15, 2.15, 3.15):
        p.add("cyl", "brass", (0, y, 1.9), (1.32, 1.32, 0.08), rot=AX_Y, seg=18)
    p.add("cyl", "iron", (0, 4.3, 1.9), (1.36, 1.36, 0.82), rot=AX_Y, seg=18)
    p.add("cyl", "charcoal", (0, 4.74, 1.9), (1.2, 1.2, 0.08), rot=AX_Y, seg=18)       # smokebox door
    p.add("cyl", "brass", (0, 4.8, 1.9), (0.5, 0.5, 0.06), rot=AX_Y, seg=12)          # number plate
    p.add("cyl", "cloth_red", (0, 4.83, 1.9), (0.38, 0.38, 0.03), rot=AX_Y, seg=12)
    p.add("box", "iron", (0, 4.3, 1.1), (1.0, 0.8, 0.4))                               # saddle
    # balloon stack (top at z 3.95, smoke out at (0, 4.3, 3.95))
    p.add("lathe", "iron", (0, 4.3, 2.45), (1, 1, 1),
          profile=[(0.0, 0.0), (0.2, 0.0), (0.17, 0.45), (0.2, 0.62), (0.5, 1.05), (0.56, 1.28), (0.42, 1.42),
                   (0.36, 1.5), (0.0, 1.5)], seg=14)
    p.add("lathe", "brass", (0, 4.3, 2.45), (1, 1, 1), profile=[(0.58, 1.2), (0.6, 1.3), (0.0, 1.3)], seg=14, cap=False)
    p.add("cyl", "brass", (0, 4.3, 2.92), (0.42, 0.42, 0.06), seg=12)
    # domes, bell, whistle
    p.add("lathe", "brass", (0, 2.3, 2.42), (1, 1, 1),
          profile=[(0.4, 0.0), (0.34, 0.3), (0.3, 0.5), (0.22, 0.62), (0.0, 0.66)], seg=14)   # steam dome
    p.add("lathe", "felt", (0, 0.8, 2.42), (1, 1, 1), profile=[(0.32, 0.0), (0.27, 0.3), (0.2, 0.4), (0.0, 0.44)], seg=12)
    p.add("cyl", "brass", (0, 0.8, 2.82), (0.26, 0.26, 0.05), seg=12)
    for s in (-1, 1):
        p.add("box", "iron", (s * 0.22, 3.3, 2.72), (0.04, 0.06, 0.5), bevel=-1)           # bell yoke
    p.add("lathe", "brass", (0, 3.3, 2.62), (1, 1, 1),
          profile=[(0.24, 0.0), (0.2, 0.06), (0.14, 0.22), (0.12, 0.34), (0.0, 0.38)], seg=12)  # bell
    p.add("lathe", "brass", (0, -0.15, 2.45), (1, 1, 1), profile=[(0.05, 0.0), (0.05, 0.4), (0.09, 0.42), (0.09, 0.62), (0.0, 0.64)], seg=8)
    # box headlamp on the smokebox
    p.add("box", "iron", (0, 4.55, 2.62), (0.3, 0.3, 0.12))
    p.add("box", "cloth_red", (0, 4.6, 3.0), (0.66, 0.6, 0.62))
    p.add("box", "brass", (0, 4.6, 3.34), (0.74, 0.68, 0.06), bevel=-1)
    p.add("prism", "cloth_red", (0, 4.6, 3.37), (0.7, 0.62, 1), profile=[(-0.5, 0), (0.5, 0), (0, 0.2)])
    p.add("cyl", "brass", (0, 4.92, 3.0), (0.48, 0.48, 0.06), rot=AX_Y, seg=14)
    p.add("cyl", "lamp_glow", (0, 4.94, 3.0), (0.4, 0.4, 0.04), rot=AX_Y, seg=14)
    # slatted cowcatcher: bars from the buffer beam down to the nose
    nose = (0, 6.0, 0.16)
    for s in (-1, 1):
        for i in range(5):
            x = s * (0.15 + i * 0.24)
            _bar(p, "cloth_red", (x, 5.12, 0.85), (x * 0.25, 5.95 - abs(x) * 0.55, 0.16), 0.06)
        _bar(p, "iron", (s * 1.15, 5.12, 0.55), nose, 0.07)
    _bar(p, "iron", (0, 5.12, 0.85), nose, 0.08)
    p.add("box", "iron", (0, 5.15, 0.55), (2.3, 0.08, 0.08), bevel=-1)
    # cab: red walls, open windows, curved roof
    cy, cl = -1.35, 2.1  # centre and length (y -2.4 .. -0.3)
    p.add("box", "wood_dark", (0, cy, 1.3), (2.4, cl + 0.1, 0.1))
    for s in (-1, 1):
        p.add("box", "cloth_red", (s * 1.15, cy, 1.75), (0.08, cl, 0.8))             # below the window
        p.add("box", "cloth_red", (s * 1.15, cy, 3.0), (0.08, cl, 0.3))              # above
        for y in (cy - cl / 2 + 0.12, cy + cl / 2 - 0.12, cy):
            p.add("box", "cloth_red", (s * 1.15, y, 2.5), (0.08, 0.24, 0.8))         # window posts
        p.add("box", "wood_dark", (s * 1.2, cy, 2.12), (0.04, cl + 0.04, 0.06), bevel=-1)  # sill
        p.add("box", "brass", (s * 1.2, cy, 1.55), (0.03, cl * 0.8, 0.04), bevel=-1)
    p.add("box", "cloth_red", (0, -0.32, 2.5), (2.38, 0.08, 1.8))                      # front wall over the boiler
    for s in (-1, 1):
        p.add("box", "window_light", (s * 0.6, -0.27, 2.7), (0.5, 0.04, 0.45), bevel=-1)
    p.add("box", "wood_dark", (0, -2.38, 1.75), (2.38, 0.06, 0.9))                     # back half wall
    p.add("prism", "wood_dark", (0, cy, 3.15), (1, cl + 0.6, 1), profile=[(-1.45, 0), (1.45, 0), (1.1, 0.2), (0.5, 0.3), (-0.5, 0.3), (-1.1, 0.2)])
    p.add("box", "charcoal", (0, cy, 3.12), (2.5, cl + 0.5, 0.05), bevel=-1)
    # tender: green tank, brass top rim, coal heap, tool box
    p.add("box", "iron", (0, -4.9, 1.05), (2.2, 3.1, 0.22))
    p.add("box", "felt", (0, -4.9, 1.75), (2.25, 3.0, 1.2))
    p.add("box", "brass", (0, -4.9, 2.38), (2.32, 3.06, 0.06), bevel=-1)
    for s in (-1, 1):
        p.add("box", "cloth_red", (s * 1.13, -4.9, 1.75), (0.03, 2.6, 0.9), bevel=-1)
        p.add("box", "felt", (s * 1.13, -4.9, 1.75), (0.04, 2.4, 0.74), bevel=-1)
    p.add("sphere", "charcoal", (0, -4.4, 2.45), (2.0, 1.9, 0.7), sub=2)
    p.add("box", "wood", (0, -6.0, 2.55), (1.2, 0.5, 0.35))
    p.add("cyl", "iron", (0.6, -5.8, 2.45), (0.4, 0.4, 0.12), seg=10)                  # water hatch
    p.add("box", "brass", (0, -6.55, 1.05), (0.2, 0.45, 0.12), bevel=-1)               # coupler
    p.build()


def _underframe(p, half):
    p.add("box", "iron", (0, 0, 0.84), (1.7, 2 * half - 0.4, 0.2))
    for yb in (-2.1, 2.1):  # bogie frames over the separate wheels
        p.add("box", "iron", (0, yb, 0.6), (2.0, 1.4, 0.14))
        for s in (-1, 1):
            p.add("box", "iron", (s * 1.0, yb, 0.5), (0.06, 1.45, 0.26), bevel=-1)
    for s in (-1, 1):  # truss rods
        _bar(p, "iron", (s * 0.7, -2.6, 0.78), (s * 0.7, -1.0, 0.45), 0.04)
        _bar(p, "iron", (s * 0.7, 1.0, 0.45), (s * 0.7, 2.6, 0.78), 0.04)
        p.add("box", "iron", (s * 0.7, 0, 0.45), (0.04, 2.0, 0.04), bevel=-1)
    p.add("box", "brass", (0, -half - 0.12, 1.0), (0.2, 0.4, 0.12), bevel=-1)        # couplers
    p.add("box", "brass", (0, half + 0.12, 1.0), (0.2, 0.4, 0.12), bevel=-1)


# Passenger car: open windows (the thirsty passengers lean in them, Train.WINDOW_Y), benches inside, clerestory
# roof, open end platforms with railings and side steps (players ride there). Collision: Train._car_body.
WINDOW_Y = (-2.4, -1.2, 0.0, 1.2, 2.4)
WIN_W, WIN_LO, WIN_HI = 0.72, 1.85, 2.55
BODY, DECK = 3.0, 3.78      # half lengths: body walls, platform floor
FLOOR = 1.06                # floor top


@asset(family="vehicles")
def train_car():
    p = Part("train_car")
    _underframe(p, DECK)
    p.add("box", "wood_dark", (0, 0, FLOOR - 0.06), (2.4, 2 * DECK, 0.12))
    p.add("box", "wood_pale", (0, 0, FLOOR + 0.01), (2.2, 2 * BODY - 0.1, 0.02), bevel=-1)  # inside floor
    # side walls built around the window holes
    edges = [-BODY]
    for y in WINDOW_Y:
        edges += [y - WIN_W / 2, y + WIN_W / 2]
    edges.append(BODY)
    for s in (-1, 1):
        x = s * 1.15
        p.add("box", "ochre", (x, 0, (FLOOR + WIN_LO) / 2), (0.08, 2 * BODY, WIN_LO - FLOOR))
        p.add("box", "ochre", (x, 0, (WIN_HI + 2.88) / 2), (0.08, 2 * BODY, 2.88 - WIN_HI))
        for a, b in zip(edges[0::2], edges[1::2]):
            p.add("box", "ochre", (x, (a + b) / 2, (WIN_LO + WIN_HI) / 2), (0.08, b - a, WIN_HI - WIN_LO))
        for z in (1.3, WIN_LO - 0.04, WIN_HI + 0.04, 2.84):  # dark trim lines
            p.add("box", "wood_dark", (s * 1.2, 0, z), (0.03, 2 * BODY, 0.06), bevel=-1)
        for y in WINDOW_Y:
            for dy in (-1, 1):
                p.add("box", "wood_dark", (s * 1.2, y + dy * (WIN_W / 2 + 0.02), (WIN_LO + WIN_HI) / 2), (0.03, 0.05, WIN_HI - WIN_LO), bevel=-1)
            p.add("box", "wood", (s * 0.85, y, FLOOR + 0.25), (0.5, 0.6, 0.08))       # bench seat
            p.add("box", "wood", (s * 0.62, y, FLOOR + 0.55), (0.06, 0.6, 0.6))       # its back
        p.add("box", "wood_dark", (s * 1.2, 0, 1.68), (0.03, 2 * BODY - 0.2, 0.3), bevel=-1)  # lower panel
        p.add("box", "ochre", (s * 1.215, 0, 1.68), (0.02, 2 * BODY - 0.3, 0.2), bevel=-1)
    for e in (-1, 1):  # end walls with a door
        y = e * BODY
        for s in (-1, 1):
            p.add("box", "ochre", (s * 0.78, y, (FLOOR + 2.88) / 2), (0.74, 0.08, 2.88 - FLOOR))
        p.add("box", "ochre", (0, y, 2.66), (0.82, 0.08, 0.44))
        p.add("box", "wood", (0, y + e * 0.02, 1.75), (0.8, 0.06, 1.38))               # closed door
        p.add("box", "window_light", (0, y + e * 0.05, 2.1), (0.42, 0.02, 0.44), bevel=-1)
        p.add("sphere", "brass", (0.28, y + e * 0.07, 1.7), (0.07, 0.07, 0.07))
        # platform railings, gap in the middle (walk across to the next car), opening at the steps
        ye = e * (DECK - 0.05)
        for s in (-1, 1):
            p.add("box", "iron", (s * 0.75, ye, FLOOR + 0.95), (0.75, 0.04, 0.04), bevel=-1)
            p.add("box", "iron", (s * 0.75, ye, FLOOR + 0.5), (0.75, 0.03, 0.03), bevel=-1)
            for x in (0.38, 0.75, 1.12):
                p.add("box", "iron", (s * x, ye, FLOOR + 0.48), (0.035, 0.035, 0.95), bevel=-1)
            p.add("box", "iron", (s * 1.14, e * (BODY + 0.12), FLOOR + 0.48), (0.035, 0.035, 0.95), bevel=-1)
            p.add("box", "brass", (s * 1.14, e * (BODY + 0.12), FLOOR + 0.97), (0.06, 0.06, 0.06), bevel=-1)
            for i, z in enumerate((0.27, 0.53, 0.8)):  # side steps up from the ground
                p.add("box", "iron", (s * (1.15 + 0.12 * (2 - i)), e * (DECK - 0.38), z - 0.03), (0.42, 0.6, 0.06))
            p.add("box", "iron", (s * 1.4, e * (DECK - 0.1), 0.55), (0.04, 0.04, 0.55), bevel=-1)
            p.add("box", "iron", (s * 1.4, e * (DECK - 0.66), 0.55), (0.04, 0.04, 0.55), bevel=-1)
        p.add("box", "brass", (0.9 * e, e * (BODY + 0.08), 2.5), (0.14, 0.14, 0.22))    # platform lantern
        p.add("box", "lamp_glow", (0.9 * e, e * (BODY + 0.16), 2.5), (0.1, 0.02, 0.14), bevel=-1)
    # clerestory roof over the platforms
    p.add("box", "charcoal", (0, 0, 2.86), (2.3, 2 * BODY, 0.04), bevel=-1)            # ceiling
    p.add("prism", "wood_dark", (0, 0, 2.9), (1, 2 * DECK + 0.1, 1), profile=[(-1.38, 0), (1.38, 0), (1.15, 0.16), (-1.15, 0.16)])
    p.add("box", "ochre", (0, 0, 3.17), (1.3, 2 * BODY, 0.24))
    for s in (-1, 1):
        for i in range(-5, 6):
            p.add("box", "window_light", (s * 0.66, i * 0.5, 3.17), (0.02, 0.3, 0.12), bevel=-1)
    p.add("prism", "wood_dark", (0, 0, 3.28), (1, 2 * BODY + 0.3, 1), profile=[(-0.78, 0), (0.78, 0), (0.5, 0.12), (-0.5, 0.12)])
    p.add("cyl", "iron", (0.3, 1.5, 3.45), (0.14, 0.14, 0.2), seg=8)                  # stove pipe
    p.build()


@asset(family="vehicles")
def train_goods():
    """Red boxcar: plank body, sliding door with an X brace, roof walkway, a ladder at one corner."""
    p = Part("train_goods")
    half = 3.6
    _underframe(p, half)
    p.add("box", "wood_dark", (0, 0, FLOOR - 0.06), (2.4, 2 * half, 0.12))
    p.add("box", "brick", (0, 0, 2.0), (2.36, 2 * half - 0.1, 1.9))
    for s in (-1, 1):
        for i in range(-8, 9):
            p.add("box", "wood_dark", (s * 1.19, i * 0.42, 2.0), (0.02, 0.03, 1.86), bevel=-1)  # plank seams
        for dy in (-1, 1):  # corner irons
            p.add("box", "iron", (s * 1.19, dy * (half - 0.1), 2.0), (0.04, 0.14, 1.92), bevel=-1)
        p.add("box", "wood_light", (s * 1.22, 0.2, 1.95), (0.06, 1.6, 1.6))              # sliding door
        p.add("box", "wood_dark", (s * 1.26, 0.2, 1.95), (0.03, 1.6, 0.07), bevel=-1)
        for a, b in (((-0.6, 1.2), (1.0, 2.7)), ((-0.6, 2.7), (1.0, 1.2))):
            _bar(p, "wood_dark", (s * 1.26, a[0], a[1]), (s * 1.26, b[0], b[1]), 0.07, 0.03)
        p.add("box", "iron", (s * 1.25, 0.2, 2.82), (0.05, 3.2, 0.06), bevel=-1)          # door rail
        p.add("box", "paper", (s * 1.21, -2.4, 2.4), (0.02, 0.7, 0.4), bevel=-1)         # waybill
    p.add("prism", "wood_dark", (0, 0, 2.95), (1, 2 * half + 0.1, 1), profile=[(-1.32, 0), (1.32, 0), (0.9, 0.22), (-0.9, 0.22)])
    p.add("box", "wood", (0, 0, 3.2), (0.5, 2 * half, 0.05))                              # roof walkway
    for i in range(6):  # ladder
        p.add("box", "iron", (-1.27, half - 0.25, 1.2 + i * 0.32), (0.04, 0.42, 0.03), bevel=-1)
    for dy in (-0.45, -0.05):
        p.add("box", "iron", (-1.27, half + dy, 2.0), (0.04, 0.04, 1.9), bevel=-1)
    p.add("cyl", "iron", (0, half + 0.02, 3.25), (0.35, 0.35, 0.06), rot=AX_Y, seg=10)   # brake wheel
    p.build()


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
