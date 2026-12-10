"""Animals and vegetation.

Animals are split into named parts whose origins are their joints, so Godot animates them without
a skeleton (scripts/npc/animal.gd): Body, Head, Tail, LegFL, LegFR, LegBL, LegBR (or Wing* for
birds). Front = +Y. Recolour slots: fur / fur_dark (coat), beak, comb.
"""
import math, random
from core import Part, asset, empty


def _leg(root, name, x, y, hip, length, r, mat="fur_dark", foot=None):
    p = Part(name)
    p.add("cyl", mat, (x, y, hip - length / 2), (r * 2, r * 2, length), seg=6, taper=0.8)
    if foot:
        p.add("box", foot, (x, y + 0.02, 0.015), (r * 2.4, r * 3, 0.03), bevel=0.006)
    p.build(parent=root, origin=(x, y, hip))


@asset(family="animals", budget=1500)
def dog():
    """Ranch dog, 0.75 m long, shoulder 0.45 m."""
    root = empty("dog")
    b = Part("Body")
    b.add("lathe", "fur", (0, 0, 0.42), rot=(-math.pi / 2, 0, 0), size=(1, 0.9, 1),
          profile=[(0, -0.3), (0.1, -0.28), (0.14, -0.15), (0.15, 0.1), (0.13, 0.25), (0, 0.3)], seg=8)
    b.add("box", "cloth_red", (0, 0.24, 0.5), (0.2, 0.05, 0.05), bevel=0.01)  # bandana
    b.build(parent=root)
    h = Part("Head")
    h.add("sphere", "fur", (0, 0.36, 0.6), (0.2, 0.22, 0.2), sub=1)
    h.add("box", "fur", (0, 0.47, 0.57), (0.1, 0.14, 0.09), bevel=0.02)
    h.add("sphere", "charcoal", (0, 0.545, 0.585), (0.04, 0.03, 0.03), sub=1)
    for s in (-1, 1):
        h.add("cone", "fur_dark", (s * 0.07, 0.33, 0.72), (0.08, 0.04, 0.12), rot=(0.2, s * 0.3, 0), seg=4)
        h.add("sphere", "charcoal", (s * 0.05, 0.45, 0.64), (0.025, 0.02, 0.025), sub=1)
    h.build(parent=root, origin=(0, 0.3, 0.52))
    t = Part("Tail")
    t.add("cone", "fur", (0, -0.4, 0.53), (0.05, 0.05, 0.22), rot=(-0.9, 0, 0), seg=5)
    t.build(parent=root, origin=(0, -0.3, 0.48))
    for n, x, y in (("LegFL", -0.07, 0.18), ("LegFR", 0.07, 0.18), ("LegBL", -0.07, -0.2), ("LegBR", 0.07, -0.2)):
        _leg(root, n, x, y, 0.36, 0.36, 0.035, "fur")


@asset(family="animals", budget=1200)
def cat():
    """Barn cat, 0.45 m long."""
    root = empty("cat")
    b = Part("Body")
    b.add("lathe", "fur", (0, 0, 0.2), rot=(-math.pi / 2, 0, 0), profile=[(0, -0.17), (0.07, -0.15), (0.08, 0.05), (0.06, 0.15), (0, 0.17)], seg=8)
    b.build(parent=root)
    h = Part("Head")
    h.add("sphere", "fur", (0, 0.2, 0.28), (0.12, 0.11, 0.1), sub=1)
    for s in (-1, 1):
        h.add("cone", "fur", (s * 0.035, 0.19, 0.34), (0.04, 0.03, 0.06), seg=3)
        h.add("sphere", "sage", (s * 0.025, 0.25, 0.29), (0.018, 0.012, 0.018), sub=1)
    h.build(parent=root, origin=(0, 0.16, 0.24))
    t = Part("Tail")
    t.add("cyl", "fur_dark", (0, -0.2, 0.3), (0.025, 0.025, 0.26), rot=(-0.4, 0, 0), seg=5, taper=0.6)
    t.build(parent=root, origin=(0, -0.16, 0.2))
    for n, x, y in (("LegFL", -0.035, 0.1), ("LegFR", 0.035, 0.1), ("LegBL", -0.035, -0.1), ("LegBR", 0.035, -0.1)):
        _leg(root, n, x, y, 0.16, 0.16, 0.018, "fur")


@asset(family="animals", budget=900)
def chicken():
    """Hen, 0.35 m tall: Body, Head, WingL/R, LegL/R."""
    root = empty("chicken")
    b = Part("Body")
    b.add("sphere", "cream", (0, 0, 0.2), (0.22, 0.28, 0.2), sub=1)
    b.add("cone", "cream", (0, -0.15, 0.27), (0.12, 0.08, 0.14), rot=(-0.8, 0, 0), seg=4)
    b.build(parent=root)
    h = Part("Head")
    h.add("sphere", "cream", (0, 0.12, 0.33), (0.1, 0.1, 0.11), sub=1)
    h.add("cone", "beak", (0, 0.18, 0.33), (0.035, 0.035, 0.05), rot=(-math.pi / 2, 0, 0), seg=4)
    h.add("box", "comb", (0, 0.12, 0.39), (0.02, 0.06, 0.04), bevel=0.008)
    h.add("box", "comb", (0, 0.165, 0.3), (0.015, 0.015, 0.03))
    h.build(parent=root, origin=(0, 0.1, 0.27))
    for s, n in ((-1, "WingL"), (1, "WingR")):
        w = Part(n)
        w.add("sphere", "white", (s * 0.11, -0.01, 0.2), (0.05, 0.18, 0.1), sub=1)
        w.build(parent=root, origin=(s * 0.1, 0.05, 0.24))
    for s, n in ((-1, "LegL"), (1, "LegR")):
        _leg(root, n, s * 0.05, 0.0, 0.11, 0.11, 0.012, "beak", foot="beak")


@asset(family="animals", budget=1800)
def cow():
    """Longhorn steer for the outskirts, 2 m long."""
    root = empty("cow")
    b = Part("Body")
    b.add("lathe", "fur", (0, 0, 1.0), rot=(-math.pi / 2, 0, 0), size=(1, 0.9, 1),
          profile=[(0, -0.8), (0.3, -0.75), (0.42, -0.4), (0.44, 0.3), (0.35, 0.65), (0, 0.75)], seg=8)
    b.add("sphere", "white", (0.2, 0.1, 1.15), (0.3, 0.4, 0.3), sub=1)
    b.build(parent=root)
    h = Part("Head")
    h.add("box", "fur", (0, 0.95, 1.15), (0.3, 0.45, 0.32), bevel=0.06)
    h.add("box", "ceramic", (0, 1.18, 1.08), (0.24, 0.12, 0.18), bevel=0.04)
    for s in (-1, 1):
        h.add("cone", "cream", (s * 0.4, 0.85, 1.3), (0.07, 0.07, 0.55), rot=(0, s * 1.5, 0.2), seg=5)
    h.build(parent=root, origin=(0, 0.72, 1.2))
    t = Part("Tail")
    t.add("cyl", "fur_dark", (0, -0.78, 0.75), (0.04, 0.04, 0.6), seg=4)
    t.build(parent=root, origin=(0, -0.76, 1.05))
    for n, x, y in (("LegFL", -0.2, 0.45), ("LegFR", 0.2, 0.45), ("LegBL", -0.2, -0.5), ("LegBR", 0.2, -0.5)):
        _leg(root, n, x, y, 0.8, 0.8, 0.07, "fur", foot="charcoal")


# ------------------------------------------------------------------ vegetation
@asset(family="vegetation", budget=600)
def saguaro():
    """Saguaro cactus 3.2 m with two arms, ribbed (8 segments)."""
    p = Part("saguaro")
    p.add("lathe", "cactus", profile=[(0.2, 0), (0.22, 2.8), (0.16, 3.1), (0, 3.2)], seg=8)
    for s, z, h in ((-1, 1.3, 1.1), (1, 1.8, 0.8)):
        p.add("cyl", "cactus", (s * 0.4, 0, z), (0.24, 0.24, 0.5), rot=(0, s * math.pi / 2, 0), seg=6)
        p.add("lathe", "cactus", (s * 0.62, 0, z), profile=[(0.13, 0), (0.13, h), (0, h + 0.15)], seg=6)
    p.build()


@asset(family="vegetation", budget=500)
def prickly_pear():
    """Prickly pear: flat pads with a few yellow flowers, 1 m."""
    p = Part("prickly_pear")
    r = random.Random(5)
    pads = [((0, 0, 0.25), (0, 0, 0)), ((0.15, 0, 0.6), (0, 0.5, 0)), ((-0.18, 0.02, 0.55), (0, -0.6, 0.3)),
            ((0.3, 0.0, 0.9), (0, 0.9, 0.1)), ((-0.05, 0.05, 0.85), (0, -0.2, 0.6))]
    for loc, rot in pads:
        p.add("cyl", "cactus", loc, (0.34, 0.08, 0.42), rot=(math.pi / 2 + rot[0], rot[1], rot[2]), seg=7)
    for loc, _ in pads[2:]:
        p.add("sphere", "gold", (loc[0], loc[1], loc[2] + 0.22), (0.07, 0.07, 0.06), sub=1)
    p.build()


@asset(family="vegetation", budget=300)
def sagebrush():
    p = Part("sagebrush")
    r = random.Random(9)
    for i in range(5):
        a = i * 2 * math.pi / 5 + r.uniform(-0.3, 0.3)
        d = r.uniform(0.1, 0.25)
        p.add("sphere", r.choice(["sage", "dry"]), (math.cos(a) * d, math.sin(a) * d, 0.22), (0.42, 0.38, 0.34), sub=1)
    p.build()


@asset(family="vegetation", budget=500)
def tumbleweed():
    """Rolling tumbleweed 0.7 m: a hollow cage of crossed twigs (origin at its centre)."""
    p = Part("tumbleweed")
    r = random.Random(4)
    for i in range(14):
        p.add("cyl", "dry", (0, 0, 0), (0.025, 0.025, 0.7), rot=(r.uniform(0, math.pi), r.uniform(0, math.pi), 0), seg=3)
    p.add("sphere", "dry", (0, 0, 0), (0.45, 0.45, 0.42), sub=1, deform=lambda v: v * (0.85 + 0.15 * math.sin(v.x * 30)))
    p.build()


@asset(family="vegetation", budget=200)
def dry_grass():
    p = Part("dry_grass")
    r = random.Random(2)
    for i in range(7):
        p.add("cone", r.choice(["dry", "hay"]), (r.uniform(-0.12, 0.12), r.uniform(-0.12, 0.12), 0.15),
              (0.05, 0.05, 0.3 + r.uniform(0, 0.15)), rot=(r.uniform(-0.4, 0.4), r.uniform(-0.4, 0.4), 0), seg=3)
    p.build()
