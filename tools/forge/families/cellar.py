"""Saloon cellar and clandestine game room (owner's concept sheet "SALOON - LA CAVE", 2026-12-13).

Props for scripts/world/saloon_cellar.gd: the trapdoor leaf, the cellar stair, the open liquor shelf
(its bottles are added in Godot from the stock), the diamond wine rack, a cask on its cradle, the stone
arch between the cellar and the game room, a red curtain, the green-felt card table with cards, chips
and a bottle, and the pendant lamp over it. The stone walls, floor and ceiling are built in Godot
(stone_bricks / stone_tiles textures).
Front = Blender +Y (Godot -Z). Origins in each docstring.
"""
import math, random
from core import PALETTE, Part, asset

PALETTE.update({
    "cl_stone": "8C7B6A", "cl_stone_d": "6E5F52", "cl_stone_l": "A08E7A",
    "cl_felt": "2F6B45", "cl_curtain": "8E2A24", "cl_curtain_d": "6E1E1A", "cl_shade": "3A4A3A",
    "cl_chip_b": "3E5C8A",
})


def _kit(f):
    return asset(f, family="props", budget=1500)


@_kit
def cellar_hatch():
    """One trapdoor leaf, 0.8 x 1.65 m, 5 cm thick: planks along its length, two battens under it, iron
    strap hinges and a ring pull. Origin: the middle of the hinge edge, at the leaf's top face; the leaf
    lies along +x (0 .. 0.8) and spans y -0.825 .. 0.825, below z = 0."""
    p = Part("cellar_hatch")
    rnd = random.Random(4)
    W, L, T = 0.8, 1.65, 0.05
    n = 5
    for i in range(n):
        x = (i + 0.5) * W / n
        p.add("box", rnd.choice(["wood", "wood", "wood_light"]), (x, 0, -T / 2), (W / n - 0.008, L, T), bevel=-1)
    for y in (-L / 2 + 0.25, L / 2 - 0.25):
        p.add("box", "wood_dark", (W / 2, y, -T - 0.025), (W - 0.06, 0.1, 0.05), bevel=-1)  # battens under
        p.add("box", "iron", (0.24, y, 0.004), (0.46, 0.05, 0.008), bevel=-1)             # strap hinge
        p.add("cyl", "iron", (0.0, y, -0.01), (0.04, 0.04, 0.12), rot=(math.pi / 2, 0, 0), seg=6)
        for k in range(3):
            p.add("cyl", "charcoal", (0.06 + k * 0.15, y, 0.01), (0.018, 0.018, 0.008), seg=5)
    p.add("lathe", "iron", (W - 0.14, 0, 0.012), profile=[(0.05, -0.008), (0.058, 0.0), (0.05, 0.008)], seg=8, cap=False)
    p.add("box", "iron", (W - 0.14, -0.06, 0.006), (0.05, 0.04, 0.012), bevel=-1)
    p.build()


@_kit
def cellar_stair():
    """Plank cellar stair: 10 steps, 2.7 m rise over a 3.6 m run, 1.0 m wide, closed stringers and a
    handrail on posts along +x. Origin: floor at the foot of the stair, middle of the bottom step's
    front edge; it climbs towards -Y (Godot +Z)."""
    p = Part("cellar_stair")
    rnd = random.Random(8)
    N, RISE, RUN, W = 10, 2.7, 3.6, 1.0
    r, t = RISE / N, RUN / N
    for i in range(N):
        top = r * (i + 1)
        yc = -t * (i + 0.5)
        p.add("box", rnd.choice(["wood", "wood_light"]), (0, yc, top - 0.025), (W - 0.1, t + 0.03, 0.05))
        p.add("box", "wood_dark", (0, yc + t / 2 - 0.015, top - r / 2 - 0.02), (W - 0.12, 0.03, r - 0.04), bevel=-1)
    ang = math.atan2(RISE, RUN)
    ln = math.hypot(RISE, RUN)
    for x in (-W / 2 + 0.04, W / 2 - 0.04):  # stringers
        p.add("box", "wood_dark", (x, -RUN / 2, RISE / 2 - 0.12), (0.08, ln + 0.2, 0.32), rot=(-ang, 0, 0))
    hx = W / 2 - 0.04  # handrail along +x on posts, over the lower half only (the upper half runs under the hall floor)
    RAIL = 0.55
    for f in (0.12, 0.3, 0.48):
        yy, zz = -RUN * f, RISE * f
        p.add("box", "wood_dark", (hx, yy, zz + 0.45), (0.06, 0.06, 0.9))
    p.add("box", "wood", (hx, -RUN * RAIL / 2, RISE * RAIL / 2 + 0.92), (0.08, ln * RAIL, 0.07), rot=(-ang, 0, 0))
    p.add("box", "wood_dark", (hx, 0.02, 0.5), (0.12, 0.12, 1.0))  # newel post at the foot
    p.add("box", "wood", (hx, 0.02, 1.03), (0.16, 0.16, 0.06))
    p.build()


@_kit
def cellar_liquor_shelf():
    """Open liquor shelf 1.6 x 0.42 x 2.1 m: plank back, side posts, four shelves at 0.1 / 0.6 / 1.1 /
    1.6 m (the stocked bottles are added in Godot), a cornice and a stencilled board. Front +Y.
    Origin: floor centre."""
    p = Part("cellar_liquor_shelf")
    W, D, H = 1.6, 0.42, 2.1
    for sx in (-1, 1):
        p.add("box", "wood_dark", (sx * (W / 2 - 0.04), 0, H / 2), (0.08, D, H))
    rnd = random.Random(2)
    x = -W / 2 + 0.08
    while x < W / 2 - 0.09:
        b = min(x + rnd.uniform(0.18, 0.24), W / 2 - 0.08)
        p.add("box", rnd.choice(["wood", "wood_dark"]), ((x + b) / 2, -D / 2 + 0.02, H / 2), (b - x - 0.006, 0.03, H - 0.04), bevel=-1)
        x = b
    for z in (0.1, 0.6, 1.1, 1.6):
        p.add("box", "wood_light", (0, 0.01, z - 0.02), (W - 0.12, D - 0.04, 0.04))
        p.add("box", "wood_dark", (0, D / 2 - 0.03, z - 0.05), (W - 0.12, 0.03, 0.05), bevel=-1)
    p.add("box", "wood_dark", (0, 0.02, H - 0.03), (W + 0.08, D + 0.06, 0.06))
    p.add("box", "wood_light", (0, D / 2 - 0.01, H - 0.16), (W - 0.2, 0.02, 0.16), bevel=-1)
    p.build()


@_kit
def cellar_wine_rack():
    """Diamond-lattice wine rack 1.2 x 0.4 x 1.8 m with bottle ends in the cells; front +Y.
    Origin: floor centre."""
    p = Part("cellar_wine_rack")
    rnd = random.Random(6)
    W, D, H = 1.2, 0.4, 1.8
    for sx in (-1, 1):
        p.add("box", "wood_dark", (sx * (W / 2 - 0.04), 0, H / 2), (0.08, D, H))
    p.add("box", "wood_dark", (0, 0, H - 0.03), (W, D, 0.06))
    p.add("box", "wood_dark", (0, 0, 0.05), (W, D, 0.1))
    p.add("box", "wood", (0, -D / 2 + 0.015, H / 2), (W - 0.1, 0.03, H - 0.1), bevel=-1)
    inner_w, z0, z1 = W - 0.16, 0.1, H - 0.06
    step = 0.27
    for k in range(-4, 5):
        c = k * step
        for sgn in (-1, 1):  # two crossing slats per offset, clipped to the frame by length
            ln = (z1 - z0) / math.cos(math.pi / 4)
            p.add("box", "wood_light", (c, D / 2 - 0.05, (z0 + z1) / 2), (0.03, 0.06, ln), rot=(0, sgn * math.pi / 4, 0), bevel=-1,
                  deform=lambda v, s=inner_w: v.__class__((max(-s / 2, min(s / 2, v.x)), v.y, max(z0, min(z1, v.z)))))
    # bottle ends: necks and bases peeking out of the cells
    for row in range(6):
        for col in range(5):
            x = -inner_w / 2 + 0.1 + col * step + (step / 2 if row % 2 else 0)
            z = z0 + 0.15 + row * step / 1.0 * 0.95
            if abs(x) > inner_w / 2 - 0.07 or z > z1 - 0.1 or rnd.random() < 0.18:
                continue
            m = rnd.choice(["glass", "glass", "glass_amber", "liquid"])
            p.add("cyl", m, (x, 0.02, z), (0.075, 0.075, 0.3), rot=(math.pi / 2, 0, 0), seg=6)
            p.add("cyl", "cap", (x, 0.185, z), (0.03, 0.03, 0.04), rot=(math.pi / 2, 0, 0), seg=5)
    p.build()


@_kit
def cellar_cask():
    """Big cask lying on a timber cradle, its head with a brass spigot facing +Y; 0.9 m across, 1.1 m long.
    Origin: floor centre."""
    p = Part("cellar_cask")
    R, L = 0.45, 1.1
    zc = R + 0.12
    for y in (-0.35, 0.35):  # cradle
        p.add("box", "wood_dark", (0, y, 0.08), (0.9, 0.12, 0.16))
        for sx in (-1, 1):
            p.add("box", "wood_dark", (sx * 0.3, y, 0.2), (0.16, 0.12, 0.2), rot=(0, sx * 0.5, 0))
    prof = [(R * 0.86, -L / 2), (R * 0.96, -L / 4), (R, 0.0), (R * 0.96, L / 4), (R * 0.86, L / 2)]
    p.add("lathe", "wood", (0, 0, zc), rot=(math.pi / 2, 0, 0), profile=prof, seg=12)
    for f in (-0.42, -0.22, 0.22, 0.42):
        rr = R * (0.88 + 0.12 * (1 - abs(f) / 0.5))
        p.add("lathe", "iron", (0, f, zc), rot=(math.pi / 2, 0, 0), profile=[(rr - 0.005, -0.02), (rr + 0.012, 0.0), (rr - 0.005, 0.02)], seg=12, cap=False)
    p.add("cyl", "wood_dark", (0, L / 2 + 0.005, zc), (R * 1.6, R * 1.6, 0.02), rot=(math.pi / 2, 0, 0), seg=12)
    p.add("cyl", "brass", (0, L / 2 + 0.06, zc - 0.18), (0.05, 0.05, 0.12), rot=(math.pi / 2, 0, 0), seg=6)
    p.add("box", "brass", (0, L / 2 + 0.1, zc - 0.23), (0.03, 0.03, 0.1), bevel=-1)
    p.build()


@_kit
def cellar_arch():
    """Stone arch for a 1.6 m wide, 2.2 m high passage through a 0.5 m wall: jambs of dressed blocks, a
    round head of voussoirs with a lighter keystone, and stone filling its top corners up to 2.48 m. The
    passage runs along Y. Origin: floor centre of the passage."""
    p = Part("cellar_arch")
    rnd = random.Random(11)
    HW, D, SPRING, TOP = 0.8, 0.52, 1.4, 2.48
    J = 0.36  # jamb block width
    RING = 0.28
    z = 0.0
    k = 0
    while z < SPRING - 0.02:
        h = min(rnd.uniform(0.26, 0.34), SPRING - z)
        for sx in (-1, 1):
            w = J + (0.06 if (k + (sx > 0)) % 2 else 0.0)
            p.add("box", rnd.choice(["cl_stone", "cl_stone_l", "cl_stone_d"]), (sx * (HW + w / 2), 0, z + h / 2), (w - 0.012, D, h - 0.012), bevel=0.02)
        z += h
        k += 1
    n = 9
    for i in range(n):  # voussoirs between the inner and outer circle, 1 cm mortar gaps
        a0 = math.pi * i / n + 0.006
        a1 = math.pi * (i + 1) / n - 0.006
        ro = HW + RING
        prof = [(HW * math.cos(a0), SPRING + HW * math.sin(a0)), (HW * math.cos(a1), SPRING + HW * math.sin(a1)),
                (ro * math.cos(a1), SPRING + ro * math.sin(a1)), (ro * math.cos(a0), SPRING + ro * math.sin(a0))]
        m = "cl_stone_l" if i == n // 2 else rnd.choice(["cl_stone", "cl_stone_d"])
        p.add("prism", m, (0, 0, 0), (1, D + (0.04 if i == n // 2 else 0.0), 1), profile=prof)
    outer = HW + RING
    edge = HW + J + 0.06
    for sx in (-1, 1):  # spandrels: from the outer ring up to the flat top, out to the jambs
        prof = [(sx * edge, SPRING), (sx * edge, TOP), (0.0, TOP)]
        steps = 6
        for i in range(steps + 1):
            a = math.pi / 2 * i / steps
            prof.append((sx * outer * math.sin(a), SPRING + outer * math.cos(a)))
        prof = prof[:3] + prof[4:] if abs(SPRING + outer - TOP) < 0.03 else prof
        p.add("prism", "cl_stone_d", (0, 0, 0), (1, D - 0.04, 1), profile=prof)
    p.build()


@_kit
def cellar_curtain():
    """Heavy red curtain drawn to one side and tied back, on a brass rod: 0.75 m wide gathered, 2.2 m
    high. Hangs in the XZ plane; origin: floor, centre of the rod's span (the cloth bunches towards -x)."""
    p = Part("cellar_curtain")
    H = 2.2
    p.add("cyl", "brass", (0, 0, H + 0.02), (0.03, 0.03, 0.9), rot=(0, math.pi / 2, 0), seg=6)
    for sx in (-1, 1):
        p.add("sphere", "brass", (sx * 0.45, 0, H + 0.02), (0.06, 0.06, 0.06), sub=1)
    folds = 6
    for i in range(folds):
        x = -0.38 + i * 0.09
        d = 0.06 if i % 2 else -0.06
        tie = 0.95  # the tie-back pinches the folds together at this height
        sections = [((x, d, H), 0.05, 0.035), ((x * 0.6 - 0.15, d * 0.6, tie + 0.25), 0.04, 0.03),
                    ((x * 0.25 - 0.3, d * 0.3, tie), 0.025, 0.02), ((x * 0.7 - 0.2, d, 0.4), 0.05, 0.035),
                    ((x * 0.9 - 0.15, d * 1.2, 0.02), 0.06, 0.04)]
        p.loft("cl_curtain" if i % 2 else "cl_curtain_d", sections, seg=5)
    p.add("cyl", "gold", (-0.3, 0, 0.95), (0.13, 0.13, 0.05), seg=8)
    p.add("box", "gold", (-0.3, 0.05, 0.82), (0.03, 0.02, 0.22), bevel=-1)
    p.build()


@_kit
def cellar_card_table():
    """Round card table 1.3 m with a green felt top and a padded rim, cards dealt to five places, chip
    stacks, a bottle and two glasses. Origin: floor centre."""
    p = Part("cellar_card_table")
    rnd = random.Random(21)
    p.add("lathe", "wood_dark", profile=[(0, 0.03), (0.42, 0.03), (0.38, 0.09), (0.1, 0.16), (0.08, 0.68), (0.16, 0.72), (0, 0.72)], seg=10)
    p.add("cyl", "wood", (0, 0, 0.74), (1.3, 1.3, 0.06), seg=16)
    p.add("lathe", "leather", (0, 0, 0.77), profile=[(0.58, -0.02), (0.66, 0.0), (0.66, 0.02), (0.58, 0.03)], seg=16, cap=False)
    p.add("cyl", "cl_felt", (0, 0, 0.775), (1.16, 1.16, 0.012), seg=16)
    for i in range(5):
        a = i * math.tau / 5 + 0.3
        cx, cy = math.cos(a) * 0.4, math.sin(a) * 0.4
        for c in range(2):
            p.add("box", "white", (cx + c * 0.035, cy, 0.784 + c * 0.002), (0.07, 0.1, 0.003), rot=(0, 0, a + 0.2 * c), bevel=-1)
        for s in range(rnd.randint(1, 3)):
            ox, oy = math.cos(a + 0.5) * 0.25, math.sin(a + 0.5) * 0.25
            m = rnd.choice(["cloth_red", "cream", "cl_chip_b", "charcoal"])
            for k in range(rnd.randint(2, 4)):
                p.add("cyl", m, (ox + s * 0.05, oy, 0.787 + k * 0.011), (0.045, 0.045, 0.01), seg=5)
    for k in range(5):  # the pot and the flop
        p.add("box", "white", (-0.15 + k * 0.075, -0.05, 0.785), (0.06, 0.09, 0.003), bevel=-1)
        p.add("box", "cloth_red" if k % 2 else "charcoal", (-0.15 + k * 0.075, -0.05, 0.7875), (0.02, 0.025, 0.001), bevel=-1)
    for m, x, y in (("cloth_red", 0.08, 0.1), ("cl_chip_b", 0.13, 0.08), ("cream", 0.1, 0.15)):
        for k in range(rnd.randint(3, 5)):
            p.add("cyl", m, (x, y, 0.787 + k * 0.011), (0.045, 0.045, 0.01), seg=5)
    p.add("cyl", "glass_amber", (-0.12, 0.16, 0.78 + 0.1), (0.08, 0.08, 0.2), seg=6)
    p.add("cyl", "glass_amber", (-0.12, 0.16, 0.78 + 0.25), (0.03, 0.03, 0.1), seg=5)
    for x in (-0.24, 0.0):
        p.add("cyl", "glass_clear", (x, 0.24, 0.81), (0.05, 0.05, 0.06), seg=6)
    p.build()


@_kit
def cellar_pendant_lamp():
    """Pendant lamp over the card table: dark green enamel shade, glowing bulb, chain up 0.7 m.
    Origin: the ceiling hook (top); the shade's rim hangs 0.95 m below it."""
    p = Part("cellar_pendant_lamp")
    p.add("cyl", "iron", (0, 0, -0.35), (0.015, 0.015, 0.7), seg=4)
    p.add("cyl", "iron", (0, 0, -0.02), (0.1, 0.1, 0.04), seg=8)
    p.add("lathe", "cl_shade", (0, 0, -0.95), profile=[(0.3, 0.0), (0.26, 0.04), (0.14, 0.16), (0.05, 0.25), (0.0, 0.27)], seg=12)
    p.add("lathe", "brass", (0, 0, -0.95), profile=[(0.3, -0.01), (0.31, 0.0), (0.3, 0.01)], seg=12, cap=False)
    p.add("sphere", "lamp_glow", (0, 0, -0.9), (0.14, 0.14, 0.14), sub=1)
    p.build()
