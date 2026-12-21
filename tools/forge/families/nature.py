"""Animals and vegetation.

Animals are split into named parts whose origins are their joints, so Godot animates them without
a skeleton (scripts/npc/animal.gd): Body, Head, Tail, LegFL, LegFR, LegBL, LegBR (or Wing* for
birds). Front = +Y. Recolour slots: fur / fur_dark (coat), beak, comb.
"""
import math, random
from core import Part, asset, empty


def _leg(root, name, x, y, hip, thick, paw, mat="fur", hoof=None, hock=0.0, mats=None):
    """Lofted leg from the hip joint (the part origin, used by animal.gd) to the paw/hoof:
    thigh, knee, slim cannon and a paw that points forward. hock > 0 bends a hind leg backwards."""
    p = Part(name)
    secs = [((x, y, hip), thick * 1.25, thick * 1.5), ((x, y - hock * 0.3, hip * 0.62), thick * 0.85, thick),
            ((x, y + hock, hip * 0.38), thick * 0.6, thick * 0.65), ((x, y, hip * 0.12), thick * 0.55, thick * 0.6),
            ((x, y + paw * 0.35, 0.02), paw * 0.55, paw * 0.4), ((x, y + paw * 0.6, 0.0), 0, 0)]
    p.loft(mat, secs, seg=6, side=(1, 0, 0), materials=mats or [mat, mat, mat, hoof or mat, hoof or mat])
    p.build(parent=root, origin=(x, y, hip))


def _eyes(h, x, y, z, r, iris="charcoal"):
    for s in (-1, 1):
        h.add("sphere", iris, (s * x, y, z), (r, r * 0.8, r * 1.1), sub=1)
        h.add("box", "white", (s * x + s * r * 0.15, y + r * 0.35, z + r * 0.25), (r * 0.3, r * 0.2, r * 0.3), bevel=-1)


@asset(family="animals", budget=1500)
def dog():
    """Ranch dog, 0.8 m long, shoulder 0.45 m: deep chest, tucked belly, upright ears, curled tail."""
    root = empty("dog")
    b = Part("Body")
    b.loft("fur", [((0, -0.3, 0.44), 0, 0), ((0, -0.28, 0.44), 0.07, 0.08), ((0, -0.2, 0.45), 0.115, 0.12),
                   ((0, -0.04, 0.47), 0.11, 0.1), ((0, 0.1, 0.45), 0.125, 0.15), ((0, 0.2, 0.48), 0.12, 0.14),
                   ((0, 0.27, 0.56), 0.085, 0.09), ((0, 0.31, 0.62), 0.07, 0.075)], seg=8,
           materials=["fur", "fur", "fur", "fur", "fur", "fur", "fur"])
    b.add("sphere", "cream", (0, 0.2, 0.42), (0.13, 0.12, 0.15), sub=1)  # pale chest
    b.loft("cloth_red", [((0, 0.24, 0.58), 0.09, 0.095), ((0, 0.28, 0.6), 0.09, 0.095)], seg=8)
    b.build(parent=root)
    h = Part("Head")
    h.loft("fur", [((0, 0.28, 0.64), 0, 0), ((0, 0.3, 0.65), 0.08, 0.075), ((0, 0.37, 0.67), 0.1, 0.085),
                   ((0, 0.44, 0.645), 0.075, 0.065), ((0, 0.52, 0.62), 0.05, 0.045), ((0, 0.56, 0.615), 0, 0)],
           seg=8, materials=["fur", "fur", "fur", "fur_dark", "fur_dark"])
    h.add("sphere", "charcoal", (0, 0.555, 0.63), (0.04, 0.03, 0.03), sub=1)
    _eyes(h, 0.05, 0.43, 0.69, 0.022)
    for s in (-1, 1):
        h.loft("fur_dark", [((s * 0.06, 0.35, 0.72), 0.035, 0.02), ((s * 0.08, 0.34, 0.8), 0.02, 0.012), ((s * 0.085, 0.34, 0.84), 0, 0)], seg=4)
    h.build(parent=root, origin=(0, 0.3, 0.58))
    t = Part("Tail")
    t.loft("fur", [((0, -0.27, 0.48), 0.03, 0.03), ((0, -0.36, 0.56), 0.025, 0.025), ((0, -0.38, 0.66), 0.018, 0.018), ((0, -0.35, 0.71), 0, 0)], seg=5)
    t.build(parent=root, origin=(0, -0.26, 0.46))
    for n, x, y, hk in (("LegFL", -0.07, 0.16, 0.0), ("LegFR", 0.07, 0.16, 0.0), ("LegBL", -0.075, -0.2, -0.05), ("LegBR", 0.075, -0.2, -0.05)):
        _leg(root, n, x, y, 0.38, 0.03, 0.07, "fur", hoof="fur_dark", hock=hk)


@asset(family="animals", budget=1200)
def cat():
    """Barn cat, 0.45 m long: slim body, big ears, long tail held up."""
    root = empty("cat")
    b = Part("Body")
    b.loft("fur", [((0, -0.17, 0.2), 0, 0), ((0, -0.15, 0.2), 0.06, 0.065), ((0, -0.05, 0.21), 0.07, 0.07),
                   ((0, 0.06, 0.21), 0.065, 0.075), ((0, 0.13, 0.24), 0.05, 0.055), ((0, 0.16, 0.27), 0.04, 0.04)], seg=8)
    b.build(parent=root)
    h = Part("Head")
    h.loft("fur", [((0, 0.15, 0.3), 0, 0), ((0, 0.16, 0.3), 0.055, 0.05), ((0, 0.2, 0.305), 0.065, 0.055),
                   ((0, 0.24, 0.295), 0.04, 0.035), ((0, 0.26, 0.29), 0, 0)], seg=8, materials=["fur", "fur", "fur", "cream"])
    h.add("sphere", "brick", (0, 0.258, 0.292), (0.015, 0.01, 0.01), sub=1)
    _eyes(h, 0.03, 0.238, 0.315, 0.014, iris="sage")
    for s in (-1, 1):
        h.loft("fur", [((s * 0.035, 0.19, 0.34), 0.025, 0.012), ((s * 0.042, 0.19, 0.39), 0, 0)], seg=4)
    h.build(parent=root, origin=(0, 0.16, 0.26))
    t = Part("Tail")
    t.loft("fur_dark", [((0, -0.16, 0.21), 0.014, 0.014), ((0, -0.24, 0.28), 0.012, 0.012), ((0, -0.26, 0.38), 0.011, 0.011),
                        ((0, -0.22, 0.45), 0.008, 0.008), ((0, -0.19, 0.46), 0, 0)], seg=5)
    t.build(parent=root, origin=(0, -0.16, 0.2))
    for n, x, y, hk in (("LegFL", -0.035, 0.1, 0.0), ("LegFR", 0.035, 0.1, 0.0), ("LegBL", -0.04, -0.11, -0.025), ("LegBR", 0.04, -0.11, -0.025)):
        _leg(root, n, x, y, 0.18, 0.016, 0.035, "fur", hock=hk)


@asset(family="animals", budget=900)
def chicken():
    """Hen, 0.35 m tall: egg body with a raised tail fan, Body, Head, WingL/R, LegL/R."""
    root = empty("chicken")
    b = Part("Body")
    b.loft("cream", [((0, 0.12, 0.25), 0, 0), ((0, 0.1, 0.22), 0.07, 0.07), ((0, 0.03, 0.19), 0.11, 0.1),
                     ((0, -0.07, 0.21), 0.1, 0.09), ((0, -0.13, 0.27), 0.06, 0.06), ((0, -0.15, 0.33), 0.025, 0.05), ((0, -0.15, 0.36), 0, 0)], seg=8)
    b.build(parent=root)
    h = Part("Head")
    h.loft("cream", [((0, 0.09, 0.27), 0.045, 0.045), ((0, 0.12, 0.33), 0.045, 0.045), ((0, 0.13, 0.37), 0.035, 0.04), ((0, 0.125, 0.39), 0, 0)], seg=8)
    h.loft("beak", [((0, 0.165, 0.345), 0.016, 0.014), ((0, 0.195, 0.335), 0, 0)], seg=4)
    h.add("box", "comb", (0, 0.13, 0.4), (0.015, 0.06, 0.04), bevel=0.006)
    h.add("sphere", "comb", (0, 0.162, 0.31), (0.018, 0.012, 0.03), sub=1)
    _eyes(h, 0.04, 0.14, 0.355, 0.012)
    h.build(parent=root, origin=(0, 0.1, 0.27))
    for s, n in ((-1, "WingL"), (1, "WingR")):
        w = Part(n)
        w.loft("white", [((s * 0.1, 0.07, 0.23), 0.012, 0.05), ((s * 0.11, -0.02, 0.22), 0.015, 0.06), ((s * 0.1, -0.1, 0.25), 0, 0)], seg=6, side=(0, 0, 1))
        w.build(parent=root, origin=(s * 0.1, 0.05, 0.24))
    for s, n in ((-1, "LegL"), (1, "LegR")):
        _leg(root, n, s * 0.045, 0.0, 0.12, 0.011, 0.05, "beak")


@asset(family="animals", budget=1800)
def cow():
    """Longhorn steer for the outskirts, 2 m long: heavy shoulders, sloping back, wide horns."""
    root = empty("cow")
    b = Part("Body")
    b.loft("fur", [((0, -0.8, 1.05), 0, 0), ((0, -0.76, 1.05), 0.26, 0.28), ((0, -0.5, 1.07), 0.38, 0.38),
                   ((0, -0.05, 1.05), 0.41, 0.4), ((0, 0.35, 1.08), 0.42, 0.45), ((0, 0.6, 1.14), 0.34, 0.38),
                   ((0, 0.74, 1.2), 0.22, 0.25)], seg=8)
    b.add("sphere", "white", (0.22, -0.2, 1.2), (0.32, 0.5, 0.36), sub=2)  # coat patch
    b.loft("fur", [((0, 0.45, 0.72), 0.06, 0.05), ((0, 0.62, 0.84), 0.12, 0.1), ((0, 0.72, 1.0), 0.1, 0.1)], seg=6)  # dewlap
    b.build(parent=root)
    h = Part("Head")
    h.loft("fur", [((0, 0.72, 1.28), 0.17, 0.17), ((0, 0.86, 1.25), 0.19, 0.18), ((0, 1.02, 1.14), 0.15, 0.14),
                   ((0, 1.14, 1.06), 0.14, 0.11), ((0, 1.19, 1.04), 0, 0)], seg=8, materials=["fur", "fur", "fur", "ceramic"])
    _eyes(h, 0.15, 0.92, 1.27, 0.03)
    for s in (-1, 1):
        h.loft("cream", [((s * 0.14, 0.82, 1.36), 0.045, 0.045), ((s * 0.38, 0.84, 1.4), 0.035, 0.035),
                         ((s * 0.6, 0.86, 1.5), 0.02, 0.02), ((s * 0.66, 0.86, 1.58), 0, 0)], seg=5, side=(0, 1, 0))
        h.loft("fur_dark", [((s * 0.17, 0.8, 1.3), 0.03, 0.05), ((s * 0.3, 0.78, 1.26), 0.02, 0.035), ((s * 0.33, 0.78, 1.25), 0, 0)], seg=4, side=(0, 0, 1))
    h.build(parent=root, origin=(0, 0.72, 1.2))
    t = Part("Tail")
    t.loft("fur_dark", [((0, -0.78, 1.1), 0.03, 0.03), ((0, -0.82, 0.8), 0.022, 0.022), ((0, -0.8, 0.55), 0.04, 0.04), ((0, -0.8, 0.45), 0, 0)], seg=5)
    t.build(parent=root, origin=(0, -0.78, 1.1))
    for n, x, y, hk in (("LegFL", -0.22, 0.42, 0.0), ("LegFR", 0.22, 0.42, 0.0), ("LegBL", -0.24, -0.52, -0.08), ("LegBR", 0.24, -0.52, -0.08)):
        _leg(root, n, x, y, 0.82, 0.07, 0.15, "fur", hoof="charcoal", hock=hk)


@asset(family="animals", budget=2500)
def riding_horse():
    """The player's mount, 2.3 m long, withers 1.5 m: deep barrel, arched neck, big goofy head, saddle and
    bridle. Jointed like the other animals (Body, Head, Tail, Leg*) so animal.gd and horse.gd animate it."""
    root = empty("riding_horse")
    b = Part("Body")
    b.loft("fur", [((0, -0.95, 1.18), 0, 0), ((0, -0.9, 1.2), 0.24, 0.26), ((0, -0.62, 1.24), 0.34, 0.36),
                   ((0, -0.15, 1.2), 0.36, 0.38), ((0, 0.3, 1.24), 0.35, 0.4), ((0, 0.62, 1.32), 0.28, 0.34),
                   ((0, 0.78, 1.42), 0.18, 0.22)], seg=8)
    # neck rises to the poll; mane along its crest
    b.loft("fur", [((0, 0.55, 1.35), 0.2, 0.24), ((0, 0.8, 1.6), 0.16, 0.2), ((0, 0.98, 1.86), 0.13, 0.15),
                   ((0, 1.06, 1.98), 0.11, 0.12)], seg=7)
    b.loft("fur_dark", [((0, 0.5, 1.6), 0.03, 0.05), ((0, 0.74, 1.8), 0.05, 0.08), ((0, 0.95, 2.04), 0.04, 0.07),
                        ((0, 1.02, 2.12), 0, 0)], seg=4, side=(1, 0, 0))
    # saddle: blanket draped over the back, seat, cantle, horn, stirrups
    b.add("box", "cloth_red", (0, -0.1, 1.47), (0.8, 0.6, 0.06), bevel=0.02)
    for sx in (-1, 1):
        b.add("box", "cloth_red", (sx * 0.38, -0.1, 1.3), (0.05, 0.6, 0.34))
    b.add("box", "leather", (0, -0.12, 1.53), (0.5, 0.5, 0.1), bevel=0.04)
    b.add("box", "leather", (0, -0.34, 1.62), (0.42, 0.08, 0.16), bevel=0.03)
    b.add("cyl", "leather", (0, 0.12, 1.63), (0.08, 0.08, 0.14))
    for sx in (-1, 1):
        b.add("box", "leather", (sx * 0.42, -0.1, 1.2), (0.03, 0.06, 0.4))
        b.add("box", "iron", (sx * 0.44, -0.1, 0.98), (0.05, 0.14, 0.04), bevel=-1)
    b.build(parent=root)
    h = Part("Head")
    h.loft("fur", [((0, 1.02, 2.0), 0.13, 0.13), ((0, 1.18, 1.98), 0.15, 0.15), ((0, 1.38, 1.84), 0.13, 0.13),
                   ((0, 1.5, 1.74), 0.13, 0.11), ((0, 1.55, 1.71), 0.08, 0.07), ((0, 1.57, 1.7), 0, 0)], seg=8,
           materials=["fur", "fur", "cream", "cream", "cream"])
    _eyes(h, 0.12, 1.14, 2.04, 0.045)  # big googly eyes: caricature
    for sx in (-1, 1):
        h.add("cone", "fur", (sx * 0.07, 1.04, 2.17), (0.08, 0.06, 0.14))
        h.add("box", "leather", (sx * 0.13, 1.3, 1.9), (0.02, 0.32, 0.03))  # bridle cheek strap
    h.add("box", "leather", (0, 1.3, 2.01), (0.28, 0.03, 0.03))
    h.loft("leather", [((0, 1.4, 1.9), 0.012, 0.012), ((0, 0.95, 1.7), 0.012, 0.012), ((0, 0.3, 1.74), 0.012, 0.012)], seg=4)  # reins
    h.build(parent=root, origin=(0, 1.0, 1.95))
    t = Part("Tail")
    t.loft("fur_dark", [((0, -0.92, 1.28), 0.05, 0.05), ((0, -1.06, 1.1), 0.09, 0.07), ((0, -1.1, 0.8), 0.08, 0.06),
                        ((0, -1.08, 0.6), 0.04, 0.03), ((0, -1.07, 0.55), 0, 0)], seg=5)
    t.build(parent=root, origin=(0, -0.92, 1.28))
    for n, x, y, hk in (("LegFL", -0.2, 0.5, 0.0), ("LegFR", 0.2, 0.5, 0.0), ("LegBL", -0.21, -0.62, -0.1), ("LegBR", 0.21, -0.62, -0.1)):
        _leg(root, n, x, y, 1.02, 0.075, 0.16, "fur", hoof="charcoal", hock=hk)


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
    pads = [(0, 0.21, 0), (0.13, 0.49, 0.40), (-0.17, 0.47, -0.52),
            (0.25, 0.76, 0.42), (-0.16, 0.75, 0.18)]
    for x, z, tilt in pads:
        p.add("cyl", "cactus", (x, 0, z), (0.30, 0.42, 0.075), rot=(math.pi / 2, tilt, 0), seg=7)
    for x, z, tilt in pads[3:]:
        tip = (x + 0.195 * math.sin(tilt), 0, z + 0.195 * math.cos(tilt))
        p.add("sphere", "gold", tip, (0.075, 0.075, 0.08), sub=1)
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


@asset(family="vegetation", budget=1600)
def tumbleweed():
    """Rolling tumbleweed, a 0.68 m airy ball of dry twigs (origin at its centre, TumbleRoll.RADIUS 0.34):
    curved branches wound around the ball on random great circles, a few kinked inner stems and short
    spiky tips. No solid core: daylight shows through, and its shadow is a lace of twigs."""
    from mathutils import Vector
    p = Part("tumbleweed")
    r = random.Random(4)

    def basis(n):
        n = n.normalized()
        u = n.cross(Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((1, 0, 0))).normalized()
        return u, n.cross(u)

    for i in range(34):  # outer shell: twigs wound around the ball
        n = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1)))
        if n.length < 0.1:
            continue
        u, v = basis(n)
        a0, span = r.uniform(0, 2 * math.pi), r.uniform(1.4, 3.0)
        rad = r.uniform(0.24, 0.33)
        k = 5
        secs = []
        for j in range(k):
            t = j / (k - 1)
            a = a0 + span * t
            rr = rad * (1.0 + 0.1 * math.sin(7 * t + i))
            c = (u * math.cos(a) + v * math.sin(a)) * rr + n.normalized() * r.uniform(-0.03, 0.03)
            w = 0.011 * (1.0 - 0.6 * abs(2 * t - 1)) + 0.003
            secs.append((tuple(c), w, w))
        p.loft(r.choice(["dry", "dry", "hay"]), secs, seg=3, side=tuple(n.normalized()))
    for i in range(8):  # kinked stems through the middle hold the ball together
        a = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized() * 0.3
        m = Vector((r.uniform(-0.08, 0.08), r.uniform(-0.08, 0.08), r.uniform(-0.08, 0.08)))
        side = a.cross(Vector((0.3, 0.5, 0.8))).normalized()
        p.loft("dry", [(tuple(a), 0.008, 0.008), (tuple(m), 0.014, 0.014), (tuple(-a * 0.9), 0.006, 0.006)], seg=3, side=tuple(side))
    for i in range(22):  # short spiky tips poking out of the shell
        d = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-1, 1))).normalized()
        base = d * r.uniform(0.27, 0.32)
        tip = base + (d + Vector((r.uniform(-0.6, 0.6), r.uniform(-0.6, 0.6), r.uniform(-0.6, 0.6)))).normalized() * r.uniform(0.05, 0.1)
        p.loft("hay", [(tuple(base), 0.006, 0.006), (tuple(tip), 0, 0)], seg=3, side=tuple(d.cross(Vector((0, 0.6, 0.8))).normalized()))
    p.build()


@asset(family="vegetation", budget=200)
def dry_grass():
    p = Part("dry_grass")
    r = random.Random(2)
    for i in range(7):
        p.add("cone", r.choice(["dry", "hay"]), (r.uniform(-0.12, 0.12), r.uniform(-0.12, 0.12), 0.15),
              (0.05, 0.05, 0.3 + r.uniform(0, 0.15)), rot=(r.uniform(-0.4, 0.4), r.uniform(-0.4, 0.4), 0), seg=3)
    p.build()
