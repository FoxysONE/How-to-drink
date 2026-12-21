"""The weed garden behind the saloon (owner request 2026-12-15): beuh / weed grown in raised beds, dried, rolled.

weed_sprout / weed_young / weed_mature / weed_wilted: one plant per growth stage (0.18 / 0.55 / 1.05 m), origin at
  the stem foot. Serrated fan leaves (7 thin leaflets from one point), sticky pale buds with orange hairs when mature.
garden_bed: a raised plank bed 1.2 x 1.2 m, 0.22 m high, filled with "soil" (Godot darkens it when watered).
drying_rack: a plank A-frame 1.6 m wide with a line; the part "Bundles" (plants hung upside down) is shown
  while a harvest dries. Front +Y.
seed_sack: an open burlap sack 0.5 m with seeds on top and a painted "label" patch (tinted per strain).
seed_packet: the paper packet held in the hand, 0.07 m.
"""
import math, random
from core import PALETTE, Part, asset, empty

PALETTE.update({"weed": "4F8A3A", "weed_d": "3C6E2E", "bud": "A3C463", "bud_hair": "D9853A", "soil": "5A3B26",
                "burlap": "B8955E", "wilt": "8C7A45", "label": "C9A64A", "seed": "6B5236", "rope": "A68A5B"})


def _fan(p, base, yaw, tilt, length, mat="weed", n=7):
    """A cannabis fan leaf: n thin leaflets spread from `base`, the middle one along (yaw, tilt from vertical)."""
    for k in range(-(n // 2), n // 2 + 1):
        y = yaw + k * 0.34
        t = min(tilt + abs(k) * 0.12, 2.1)
        L = length * (1.0 - 0.17 * abs(k))
        d = (math.sin(t) * math.cos(y), math.sin(t) * math.sin(y), math.cos(t))
        c = (base[0] + d[0] * L / 2, base[1] + d[1] * L / 2, base[2] + d[2] * L / 2)
        p.add("box", mat, c, (0.003, L * 0.27, L), rot=(0, t, y), bevel=-1)


def _plant(name, height, nodes, leaf, buds, mat="weed", droop=0.0, seed=3):
    r = random.Random(seed)
    p = Part(name)
    p.add("cyl", mat if mat != "weed" else "weed_d", (0, 0, height / 2), (0.02 + height * 0.02, 0.02 + height * 0.02, height), seg=6)
    for i in range(nodes):
        z = height * (0.25 + 0.7 * i / max(1, nodes - 1))
        s = 1.0 - 0.45 * i / max(1, nodes - 1)  # smaller fans towards the top
        for side in (0, math.pi / 2, math.pi, 1.5 * math.pi):  # four fans a node: a bushy plant, not a pine
            yaw = side + i * math.pi / 4 + r.uniform(-0.2, 0.2)
            _fan(p, (0, 0, z), yaw, 1.15 + droop + r.uniform(-0.1, 0.1), leaf * s, mat)
            if buds:  # a small bud at each node tip
                if side in (0, math.pi):
                    tip = (math.cos(yaw) * leaf * 0.18, math.sin(yaw) * leaf * 0.18, z + 0.05)
                    p.add("sphere", "bud", tip, (0.07, 0.07, 0.11), sub=1)
    _fan(p, (0, 0, height), 0.0, 0.25 + droop, leaf * 0.45, mat, n=5)  # the crown
    if buds:  # the main cola: a stack of buds on top, orange hairs sticking out
        for j in range(4):
            p.add("sphere", "bud", (0, 0, height - 0.08 + j * 0.08), (0.14 - j * 0.025, 0.14 - j * 0.025, 0.13), sub=1)
        for j in range(12):
            a = j * math.tau / 8
            z = height + r.uniform(-0.04, 0.12)
            p.add("box", "bud_hair", (math.cos(a) * 0.05, math.sin(a) * 0.05, z), (0.006, 0.006, 0.03),
                  rot=(math.cos(a) * 0.9, math.sin(a) * 0.9, 0), bevel=-1)
    p.build()


@asset(family="garden", budget=500)
def weed_sprout():
    """A seedling: two leaf fans on a short stem."""
    _plant("weed_sprout", 0.18, 1, 0.13, False, seed=1)


@asset(family="garden", budget=1500)
def weed_young():
    """A young plant 0.55 m, three nodes of fan leaves."""
    _plant("weed_young", 0.55, 3, 0.32, False, seed=2)


@asset(family="garden", budget=3000)
def weed_mature():
    """A mature plant 1.05 m: five nodes, buds at each node and a sticky cola on top."""
    _plant("weed_mature", 1.05, 5, 0.46, True, seed=3)


@asset(family="garden", budget=1500)
def weed_wilted():
    """A dead plant: brown, drooping, leaning."""
    _plant("weed_wilted", 0.45, 3, 0.28, False, mat="wilt", droop=0.8, seed=4)


@asset(family="garden", budget=500)
def garden_bed():
    """Raised plank bed 1.2 x 1.2 m, 0.22 m high, filled with soil heaped a little in the middle."""
    p = Part("garden_bed")
    W, H, T = 1.2, 0.22, 0.05
    for s in (-1, 1):
        p.add("box", "wood_pale", (s * (W / 2 - T / 2), 0, H / 2), (T, W, H))
        p.add("box", "wood_pale", (0, s * (W / 2 - T / 2), H / 2), (W - 2 * T, T, H))
    p.add("box", "soil", (0, 0, H - 0.05), (W - 2 * T, W - 2 * T, 0.08), bevel=-1)
    p.add("sphere", "soil", (0, 0, H - 0.02), (0.9, 0.9, 0.08), sub=1)
    p.build()


@asset(family="garden", budget=1500)
def drying_rack():
    """Plank A-frame with a line; part Bundles = plants hung upside down to dry."""
    root = empty("drying_rack")
    p = Part("Frame")
    W, H = 1.6, 1.7
    for s in (-1, 1):
        for d in (-1, 1):
            p.add("box", "wood_pale", (s * W / 2, d * 0.25, H / 2), (0.06, 0.06, H + 0.05), rot=(d * 0.28, 0, 0))
    p.add("box", "wood_pale", (0, 0, H), (W + 0.15, 0.07, 0.07))
    p.add("cyl", "rope", (0, 0, H - 0.08), (0.012, 0.012, W), rot=(0, math.pi / 2, 0), seg=4)
    p.build(parent=root)
    b = Part("Bundles")
    for i in range(5):
        x = -0.6 + i * 0.3
        b.add("cyl", "rope", (x, 0, H - 0.14), (0.01, 0.01, 0.12), seg=4)
        b.add("cone", "weed_d", (x, 0, H - 0.42), (0.22, 0.22, 0.46), rot=(math.pi, 0, 0), seg=6)
        b.add("sphere", "bud", (x, 0, H - 0.24), (0.1, 0.1, 0.1), sub=1)
    b.build(parent=root)


@asset(family="garden", budget=700)
def seed_sack():
    """Open burlap sack of seeds, rolled rim, a painted label patch on the front (+Y)."""
    p = Part("seed_sack")
    p.add("lathe", "burlap", profile=[(0.0, 0), (0.2, 0.02), (0.23, 0.2), (0.2, 0.4), (0.22, 0.46)], seg=8)
    p.add("cyl", "burlap", (0, 0, 0.46), (0.47, 0.47, 0.05), seg=8)
    p.add("cyl", "seed", (0, 0, 0.43), (0.38, 0.38, 0.03), seg=8)
    p.add("box", "label", (0, 0.215, 0.24), (0.22, 0.01, 0.16), rot=(-0.08, 0, 0), bevel=-1)
    p.build()


@asset(family="garden", budget=150)
def seed_packet():
    """A folded paper seed packet 0.07 x 0.1 m with a green band."""
    p = Part("seed_packet")
    p.add("box", "paper", (0, 0, 0), (0.07, 0.012, 0.1), bevel=-1)
    p.add("box", "weed", (0, 0.007, 0.015), (0.06, 0.002, 0.03), bevel=-1)
    p.add("box", "paper", (0, -0.004, 0.056), (0.07, 0.006, 0.02), rot=(0.4, 0, 0), bevel=-1)
    p.build()


@asset(family="garden", budget=900)
def palisade():
    """Tall stake palisade panel 2.12 m wide, 2.4 m high (the garden_hide upgrade, level 1): sharpened stakes
    bound by two rails on the inside (-Y). Origin: bottom centre, panel in the XZ plane like the fence."""
    p = Part("palisade")
    r = random.Random(12)
    n = 9
    for i in range(n):
        x = -1.06 + (i + 0.5) * 2.12 / n
        h = 2.25 + r.uniform(-0.08, 0.1)
        p.add("cyl", "wood_dark" if i % 3 == 1 else "wood_pale", (x, 0, h / 2), (0.23, 0.2, h), seg=6)
        p.add("cone", "wood_pale", (x, 0, h + 0.1), (0.23, 0.2, 0.22), seg=6)
    for z in (0.5, 1.8):
        p.add("box", "wood_dark", (0, -0.14, z), (2.12, 0.06, 0.12))
    p.build()


@asset(family="garden", budget=700)
def corn_stalk():
    """A corn stalk 2.1 m: a segmented stem, long arching leaves, a cob in its husk, a tassel on top."""
    p = Part("corn_stalk")
    r = random.Random(21)
    p.add("cyl", "cactus", (0, 0, 1.0), (0.05, 0.05, 2.0), seg=5, taper=0.6)
    for k in range(7):
        z = 0.3 + k * 0.24
        yaw = k * 2.4 + r.uniform(-0.3, 0.3)
        L = 0.75 - k * 0.05
        t = 1.0 + r.uniform(-0.15, 0.2)
        d = (math.sin(t) * math.cos(yaw), math.sin(t) * math.sin(yaw), math.cos(t))
        p.add("box", "leaf", (d[0] * L / 2, d[1] * L / 2, z + d[2] * L / 2), (0.004, 0.07, L), rot=(0, t, yaw), bevel=-1)
    p.add("sphere", "hay", (0.08, 0, 1.15), (0.08, 0.08, 0.26), rot=(0, 0.35, 0), sub=1)
    p.add("cone", "leaf", (0.08, 0, 1.0), (0.1, 0.1, 0.2), rot=(0, 0.35, 0), seg=5)
    for k in range(5):
        a = k * math.tau / 5
        p.add("box", "dry", (math.cos(a) * 0.05, math.sin(a) * 0.05, 2.08), (0.008, 0.008, 0.22), rot=(math.cos(a) * 0.5, math.sin(a) * 0.5, 0), bevel=-1)
    p.build()
